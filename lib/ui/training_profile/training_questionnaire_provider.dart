import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/training_profile.dart';
import '../../domain/models/user_profile.dart';
import '../../utils/result.dart';
import '../core/state/session_provider.dart';
import '../core/state/training_profile_provider.dart';

/// The steps of the questionnaire, in order. Extension point: the goals
/// onboarding adds its own step here.
enum TrainingStep { lifestyle, availability, health, strength }

/// Why the current step cannot move on yet (shown under the step).
enum StepProblem { missingChoice, noDays, noLifts, incompleteLift }

/// One lift as typed: either field may still be empty or invalid.
typedef LiftInput = ({double? weightKg, int? reps, bool touched});

/// Every answer of the questionnaire and where the user is. Immutable: each
/// change creates a new value with [copyWith], so Riverpod knows exactly
/// when to rebuild.
@immutable
class QuestionnaireState {
  const QuestionnaireState({
    required this.schedule,
    required this.occupation,
    required this.workHours,
    required this.sleepHours,
    required this.dailySteps,
    required this.days,
    required this.minutes,
    required this.level,
    required this.injuries,
    required this.activities,
    required this.planCalibration,
    this.index = 0,
    this.problem,
    this.saving = false,
  });

  // ---- answers ----
  final WorkSchedule? schedule;
  final OccupationActivity? occupation;
  final int workHours;
  final double sleepHours;
  final int dailySteps;
  final Set<int> days;
  final int minutes;
  final ExperienceLevel level;
  final Map<BodyArea, Injury> injuries;
  final Set<ActivityType> activities;
  final bool planCalibration;

  // ---- navigation ----
  final int index;
  final StepProblem? problem;
  final bool saving;

  TrainingStep get step => TrainingStep.values[index];
  int get stepNumber => index + 1;
  int get stepCount => TrainingStep.values.length;
  bool get isFirst => index == 0;
  bool get isLast => index == stepCount - 1;

  /// A copy with some fields changed. `problem` is cleared unless given,
  /// because any new answer may fix it.
  QuestionnaireState copyWith({
    WorkSchedule? schedule,
    OccupationActivity? occupation,
    int? workHours,
    double? sleepHours,
    int? dailySteps,
    Set<int>? days,
    int? minutes,
    ExperienceLevel? level,
    Map<BodyArea, Injury>? injuries,
    Set<ActivityType>? activities,
    bool? planCalibration,
    int? index,
    StepProblem? Function()? problem,
    bool? saving,
  }) => QuestionnaireState(
    schedule: schedule ?? this.schedule,
    occupation: occupation ?? this.occupation,
    workHours: workHours ?? this.workHours,
    sleepHours: sleepHours ?? this.sleepHours,
    dailySteps: dailySteps ?? this.dailySteps,
    days: days ?? this.days,
    minutes: minutes ?? this.minutes,
    level: level ?? this.level,
    injuries: injuries ?? this.injuries,
    activities: activities ?? this.activities,
    planCalibration: planCalibration ?? this.planCalibration,
    index: index ?? this.index,
    problem: problem == null ? null : problem(),
    saving: saving ?? this.saving,
  );

  StepProblem? validate(Map<Movement, LiftInput> lifts) => switch (step) {
    TrainingStep.lifestyle when schedule == null || occupation == null =>
      StepProblem.missingChoice,
    TrainingStep.availability when days.isEmpty => StepProblem.noDays,
    TrainingStep.strength when level != ExperienceLevel.beginner =>
      _liftProblem(lifts),
    _ => null,
  };

  static StepProblem? _liftProblem(Map<Movement, LiftInput> lifts) {
    final touched = lifts.values.where((l) => l.touched);
    if (touched.any((l) => l.weightKg == null || l.reps == null)) {
      return StepProblem.incompleteLift;
    }
    return touched.isEmpty ? StepProblem.noLifts : null;
  }
}

/// The training-profile questionnaire. Each answer starts from what is
/// saved (or a sensible default) and everything is saved in one go at the
/// end, so leaving halfway changes nothing. autoDispose: closing the screen
/// throws the unsaved answers away.
final trainingQuestionnaireProvider =
    NotifierProvider.autoDispose<
      TrainingQuestionnaireNotifier,
      QuestionnaireState
    >(TrainingQuestionnaireNotifier.new);

class TrainingQuestionnaireNotifier extends Notifier<QuestionnaireState> {
  @override
  QuestionnaireState build() {
    // `read`, not `watch`: the answers start from the saved data once and
    // must not be reset if the database changes while the user types.
    final saved = ref.read(trainingProfileProvider).value;
    final lifestyle = saved?.lifestyle;
    return QuestionnaireState(
      schedule: lifestyle?.workSchedule,
      occupation: lifestyle?.occupationActivity,
      workHours: lifestyle?.workHoursPerWeek ?? 40,
      sleepHours: lifestyle?.sleepHours ?? 7,
      dailySteps: lifestyle?.dailySteps ?? 6000,
      days: {...?saved?.availability.map((d) => d.weekday)},
      minutes: saved == null || saved.availability.isEmpty
          ? 60
          : (saved.minutesPerWeek / saved.daysPerWeek / 5).round() * 5,
      level:
          ref.read(profileProvider)?.experienceLevel ??
          ExperienceLevel.beginner,
      injuries: {
        for (final i in saved?.injuries ?? const <Injury>[]) i.bodyArea: i,
      },
      activities: {...?saved?.activities},
      // On unless the user already finished a calibration.
      planCalibration:
          saved?.calibration?.status != CalibrationStatus.completed,
    );
  }

  // ---- answers (each one replaces the state) ----
  void setSchedule(WorkSchedule v) => state = state.copyWith(schedule: v);
  void setOccupation(OccupationActivity v) =>
      state = state.copyWith(occupation: v);
  void setWorkHours(int v) => state = state.copyWith(workHours: v);
  void setSleepHours(double v) => state = state.copyWith(sleepHours: v);
  void setDailySteps(int v) => state = state.copyWith(dailySteps: v);
  void setMinutes(int v) => state = state.copyWith(minutes: v);
  void setLevel(ExperienceLevel v) => state = state.copyWith(level: v);
  void setPlanCalibration(bool v) => state = state.copyWith(planCalibration: v);

  void toggleDay(int weekday) => state = state.copyWith(
    days: state.days.contains(weekday)
        ? ({...state.days}..remove(weekday))
        : {...state.days, weekday},
  );

  void toggleInjury(BodyArea area) {
    final injuries = {...state.injuries};
    injuries.containsKey(area)
        ? injuries.remove(area)
        : injuries[area] = Injury(
            bodyArea: area,
            severity: InjurySeverity.mild,
          );
    state = state.copyWith(injuries: injuries);
  }

  void setInjury(Injury injury) => state = state.copyWith(
    injuries: {...state.injuries, injury.bodyArea: injury},
  );

  void toggleActivity(ActivityType a) => state = state.copyWith(
    activities: state.activities.contains(a)
        ? ({...state.activities}..remove(a))
        : {...state.activities, a},
  );

  // ---- navigation ----
  void back() {
    if (state.isFirst) return;
    state = state.copyWith(index: state.index - 1);
  }

  /// Moves to the next step if this one is valid. [lifts] are the typed
  /// lifts (strength step only).
  bool next(Map<Movement, LiftInput> lifts) {
    final problem = state.validate(lifts);
    state = state.copyWith(
      index: problem == null && !state.isLast ? state.index + 1 : null,
      problem: () => problem,
    );
    return problem == null;
  }

  /// Saves every answer in one transaction. Returns null on success.
  Future<Exception?> save(Map<Movement, LiftInput> lifts) async {
    if (!next(lifts)) return null;
    final s = state;
    final beginner = s.level == ExperienceLevel.beginner;
    state = s.copyWith(saving: true);
    // Read before the await: after it this notifier may be disposed (the
    // screen can close), and a disposed ref throws.
    final session = ref.read(sessionProvider.notifier);
    final profile = ref.read(profileProvider);
    final result = await ref
        .read(trainingProfileRepositoryProvider)
        .saveTrainingProfile(
          TrainingProfileDraft(
            experienceLevel: s.level,
            lifestyle: Lifestyle(
              workSchedule: s.schedule!,
              occupationActivity: s.occupation!,
              workHoursPerWeek: s.workHours,
              sleepHours: s.sleepHours,
              dailySteps: s.dailySteps,
            ),
            availability: [
              for (final d in s.days.toList()..sort())
                AvailableDay(d, s.minutes),
            ],
            injuries: s.injuries.values.toList(),
            activities: s.activities,
            reportedLifts: beginner
                ? const []
                : [
                    for (final MapEntry(key: m, value: l) in lifts.entries)
                      if (l.touched)
                        StrengthBaseline(
                          movement: m,
                          weightKg: l.weightKg!,
                          reps: l.reps!,
                          source: BaselineSource.reported,
                        ),
                  ],
            planCalibration: beginner && s.planCalibration,
          ),
        );
    if (ref.mounted) state = state.copyWith(saving: false);
    switch (result) {
      case Ok():
        // The level is also a column of `profile`: keep the session in step.
        // (trainingProfileProvider re-reads by itself: the save bumped the
        // database revision.)
        if (profile != null && profile.experienceLevel != s.level) {
          session.profileChanged(_withLevel(profile, s.level));
        }
        return null;
      case Error(:final error):
        return error;
    }
  }

  static UserProfile _withLevel(UserProfile p, ExperienceLevel level) =>
      UserProfile(
        displayName: p.displayName,
        birthDate: p.birthDate,
        sex: p.sex,
        heightCm: p.heightCm,
        bodyWeightKg: p.bodyWeightKg,
        experienceLevel: level,
        goal: p.goal,
        weightUnit: p.weightUnit,
      );
}
