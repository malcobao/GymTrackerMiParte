import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../data/local/database_changes.dart';
import '../../data/repositories/coach_repository.dart';
import '../../domain/ai/user_features.dart';
import '../../domain/coach/contracts.dart';
import '../../domain/coach/energy_model.dart';
import '../../domain/coach/exercise_catalog.dart';
import '../../domain/coach/plan.dart';
import '../../domain/coach/plan_generator.dart';
import '../../domain/coach/predictions.dart';
import '../../domain/coach/stored_plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/training_profile.dart';
import '../../domain/models/user_profile.dart';
import '../../utils/result.dart';
import '../core/view_models/session_controller.dart';
import '../core/view_models/training_profile_controller.dart';

/// Returns "now"; injected so tests can fix the date.
typedef Clock = DateTime Function();

enum CoachStatus { loading, needsTrainingProfile, needsPlan, ready, error }

/// The goal, how far it is, and when the user gets there at this pace.
class GoalForecast {
  const GoalForecast({
    required this.goal,
    this.current,
    this.target,
    this.weeksAtPlan,
    this.weeksAtRealPace,
    this.realPacePerWeek,
    this.liftName,
  });

  final Goal goal;

  /// Body weight (fat loss / muscle gain), 1RM (strength) or weeks meeting
  /// the WHO minimum (general fitness).
  final double? current;
  final double? target;

  /// Weeks to the target following the plan with the user's adherence.
  final int? weeksAtPlan;

  /// Weeks to the target at the trend of the user's own data, when there is
  /// enough of it and it goes the right way.
  final int? weeksAtRealPace;

  /// kg per week from the weigh-ins (or the lift history).
  final double? realPacePerWeek;

  /// Strength goal: the lift being tracked.
  final String? liftName;

  bool get reached => weeksAtPlan == 0;
}

/// A lift's estimated 1RM now and in 4, 8 and 12 weeks.
class LiftForecast {
  const LiftForecast({
    required this.name,
    required this.now,
    required this.weeks,
    required this.fromHistory,
  });

  final String name;
  final double now;
  final Map<int, Estimate> weeks;

  /// True when predicted from the user's own logged sets.
  final bool fromHistory;
}

/// State and actions of the Coach tab: the plan, today's checklist, the
/// calendar and the progress predictions. It reloads after every write to
/// the database (observer), like the other tabs.
class CoachViewModel extends ChangeNotifier {
  CoachViewModel({
    required this._coach,
    required this._session,
    required TrainingProfileController trainingProfile,
    required this._classifier,
    required this._goals,
    required this._changes,
    this._weeklyStatus,
    this._clock = DateTime.now,
    math.Random? random,
  }) : _training = trainingProfile,
       quoteIndex = (random ?? math.Random()).nextInt(quoteCount) {
    _changes.addListener(load);
    _training.addListener(load);
    _month = DateTime(today.year, today.month);
  }

  static const quoteCount = 20;

  final CoachRepository _coach;
  final SessionController _session;
  final TrainingProfileController _training;
  final UserClassifier _classifier;
  final GoalSource _goals;
  final DatabaseChanges _changes;
  final WeeklyStatusClassifier? _weeklyStatus;
  final Clock _clock;

  /// The motivational phrase of this visit (a new one each time the app
  /// opens).
  final int quoteIndex;

  DateTime get today => dayOf(_clock());

  CoachStatus _status = CoachStatus.loading;
  CoachStatus get status => _status;

  StoredPlan? _plan;
  StoredPlan? get plan => _plan;
  List<StoredPlan> _plans = const [];

  UserProfile? get profile => _session.profile;
  TrainingProfile? get training => _training.profile;

  final Map<DateTime, DayLog> _logs = {};
  DayLog logOf(DateTime day) => _logs[dayOf(day)] ?? DayLog(day: dayOf(day));
  DayLog get todayLog => logOf(today);

  List<(DateTime, double)> _weights = const [];
  List<(DateTime, double)> get weights => _weights;

  GoalForecast? _forecast;
  GoalForecast? get forecast => _forecast;

  LiftForecast? _lift;
  LiftForecast? get lift => _lift;

  WeeklyStatus? _weekStatus;
  WeeklyStatus? get weekStatus => _weekStatus;

  /// Weight projection (12 weeks, with the user's adherence).
  List<ProjectionPoint> _projection = const [];
  List<ProjectionPoint> get projection => _projection;

  late DateTime _month;
  DateTime get month => _month;

  bool _busy = false;
  bool get busy => _busy;

  bool _disposed = false;

  // ------------------------------------------------------------------ load

  Future<void> load() async {
    final training = _training.profile;
    final profile = _session.profile;
    if (training == null || profile == null) return; // still loading
    if (!training.isAnswered || training.availability.isEmpty) {
      _status = CoachStatus.needsTrainingProfile;
      _notify();
      return;
    }
    final plans = await _coach.allPlans();
    if (_disposed) return;
    switch (plans) {
      case Error():
        _status = CoachStatus.error;
        _notify();
        return;
      case Ok(:final value):
        _plans = value;
        _plan = value.where((p) => p.isActive).firstOrNull;
    }
    if (_plan == null) {
      _status = CoachStatus.needsPlan;
      _notify();
      return;
    }
    // Logs: the shown month plus the last 8 weeks (progress).
    final from = _earliest(
      DateTime(_month.year, _month.month),
      today.subtract(const Duration(days: 56)),
    );
    final to = _latest(DateTime(_month.year, _month.month + 1, 0), today);
    final logs = await _coach.logsBetween(from, to);
    final weights = await _coach.bodyWeights();
    if (_disposed) return;
    _logs
      ..clear()
      ..addEntries([
        if (logs case Ok(:final value))
          for (final l in value) MapEntry(dayOf(l.day), l),
      ]);
    _weights = weights is Ok<List<(DateTime, double)>> ? weights.value : [];
    await _computeProgress(profile, training);
    if (_disposed) return;
    _status = CoachStatus.ready;
    _notify();
  }

  void showMonth(int delta) {
    _month = DateTime(_month.year, _month.month + delta);
    load();
    _notify();
  }

  // ------------------------------------------------------------------- plan

  ClassifierInput? get _classifierInput {
    final p = profile;
    final t = training;
    if (p == null || t == null) return null;
    return ClassifierInput(
      profile: p,
      training: t,
      features: UserFeatures.of(p, t, today),
    );
  }

  /// Step 3 → step 4: classify, then generate. Not saved yet.
  Future<GeneratedPlan?> preview() async {
    final input = _classifierInput;
    if (input == null || input.training.availability.isEmpty) return null;
    final goals = await _goals.goalsFor(input.profile);
    return PlanGenerator.generate(
      PlanInput(
        profile: input.profile,
        training: input.training,
        classification: _classifier.classify(input),
        goal: goals.isEmpty ? UserGoal(kind: input.profile.goal) : goals.first,
        today: today,
      ),
    );
  }

  Future<Exception?> accept(GeneratedPlan plan, {required bool spanish}) async {
    final p = profile!;
    final goals = await _goals.goalsFor(p);
    final goal = goals.isEmpty ? null : goals.first;
    final result = await _run(
      () => _coach.savePlan(
        plan,
        spanish: spanish,
        today: today,
        targetWeightKg:
            goal?.targetBodyWeightKg ??
            GoalTargets.bodyWeight(plan.goal, p.bodyWeightKg, p.heightCm),
      ),
    );
    return result;
  }

  // ------------------------------------------------------------- checklist

  StoredDay? strengthOn(DateTime day) => _planOn(day)?.strengthOn(day.weekday);
  StoredDay? cardioOn(DateTime day) => _planOn(day)?.cardioOn(day.weekday);

  StoredPlan? _planOn(DateTime day) {
    for (final p in _plans) {
      if (p.appliesOn(day)) return p;
    }
    return null;
  }

  Future<Exception?> complete(
    StoredPrescription p, {
    required double weightKg,
    required int reps,
    required int sets,
    LoadFeedback? feedback,
  }) => _run(
    () => _coach.completeExercise(
      today,
      p,
      weightKg: weightKg,
      reps: reps,
      sets: sets,
      feedback: feedback,
    ),
  );

  Future<Exception?> undo(StoredPrescription p) =>
      _run(() => _coach.undoExercise(today, p.id));

  Future<Exception?> setCardio(StoredDay day, bool done) =>
      _run(() => _coach.setCardioDone(today, day.id, done));

  Future<Exception?> setSteps(bool done) =>
      _run(() => _coach.setStepsDone(today, done));

  Future<Exception?> setSkipped(bool skipped) =>
      _run(() => _coach.setSkipped(today, skipped));

  Future<Exception?> logWeight(double kg) async {
    final error = await _run(() => _coach.logBodyWeight(today, kg));
    if (error == null) await _session.load(); // profile weight changed
    return error;
  }

  Future<Exception?> _run<T>(Future<Result<T>> Function() action) async {
    _busy = true;
    _notify();
    final result = await action();
    _busy = false;
    _notify();
    return switch (result) {
      Ok() => null,
      Error(:final error) => error,
    };
  }

  // -------------------------------------------------------------- calendar

  /// The face of [day] (see `DayOutcome`). Days before the first plan and
  /// future days have none.
  DayOutcome outcomeOn(DateTime day) {
    final d = dayOf(day);
    if (d.isAfter(today) || _planOn(d) == null) {
      return const DayOutcome(DayMood.none);
    }
    final strength = strengthOn(d);
    final cardio = cardioOn(d);
    final log = logOf(d);
    final planned = strength?.exercises ?? const [];
    final done = planned.where((p) => log.exerciseItem(p.id) != null).length;
    return DayOutcome.of(
      plannedExercises: planned.length,
      doneExercises: done,
      cardioPlanned: cardio != null,
      cardioDone: cardio != null && log.cardioDone(cardio.id),
      skipped: log.skipped,
      weightUp: log.anyWeightUp,
      dayOver: d.isBefore(today),
    );
  }

  bool plannedOn(DateTime day) =>
      strengthOn(day) != null || cardioOn(day) != null;

  /// The last [days] days, newest first, for adherence and streaks.
  Iterable<(bool, DayOutcome)> _history(int days) sync* {
    for (var i = 0; i < days; i++) {
      final d = today.subtract(Duration(days: i));
      if (_planOn(d) == null) continue;
      yield (strengthOn(d) != null, outcomeOn(d));
    }
  }

  /// Share of the strength sessions done in the last 4 weeks (today counts
  /// only once something is ticked).
  double? get adherence =>
      Adherence.rate(_history(28).where((e) => !(e.$2.mood == DayMood.none)));

  int get streak => Adherence.streak(_history(90));

  ({int done, int planned}) get thisWeek {
    final monday = today.subtract(Duration(days: today.weekday - 1));
    var planned = 0;
    var done = 0;
    for (var i = 0; i < 7; i++) {
      final d = monday.add(Duration(days: i));
      if (strengthOn(d) == null) continue;
      planned++;
      if (outcomeOn(d).mood == DayMood.happy) done++;
    }
    return (done: done, planned: planned);
  }

  /// The next strength session after today.
  (DateTime, StoredDay)? get nextSession {
    for (var i = 1; i <= 7; i++) {
      final d = today.add(Duration(days: i));
      final s = strengthOn(d);
      if (s != null) return (d, s);
    }
    return null;
  }

  // -------------------------------------------------------------- progress

  Future<void> _computeProgress(UserProfile p, TrainingProfile t) async {
    final plan = _plan!;
    final goals = await _goals.goalsFor(p);
    final goal = goals.isEmpty ? UserGoal(kind: plan.goal) : goals.first;
    final a = math.max(0.3, adherence ?? 1);
    final age = p.ageOn(today);
    final avgMinutes = t.daysPerWeek == 0
        ? 60
        : (t.minutesPerWeek / t.daysPerWeek).round();
    final inputs = PlanGenerator.energyInputs(
      profile: p,
      lifestyle: t.lifestyle,
      goal: plan.goal,
      age: age,
      dailySteps: plan.dailyStepsTarget,
      strengthSessions: plan.strengthDaysPerWeek,
      sessionMinutes: avgMinutes,
      cardio: [
        for (final c in plan.cardioDays)
          PlannedCardio(
            weekday: c.weekday,
            activity: c.activity!,
            minutes: c.minutes!,
          ),
      ],
    );
    _projection = WeightProjection.project(
      inputs: inputs,
      intakeKcal: plan.targetKcal,
      adherence: a,
    );

    // Real pace from the weigh-ins of the last 6 weeks.
    final recent = _weights
        .where((w) => !w.$1.isBefore(today.subtract(const Duration(days: 42))))
        .toList();
    double? pace;
    if (recent.length >= 3 &&
        recent.last.$1.difference(recent.first.$1).inDays >= 14) {
      final first = recent.first.$1;
      pace =
          LinearTrend.slope([
            for (final (d, w) in recent)
              (d.difference(first).inDays.toDouble(), w),
          ]) *
          7;
    }

    _lift = await _liftForecast(plan, t, p.experienceLevel, a);

    _forecast = switch (goal.kind) {
      Goal.fatLoss || Goal.muscleGain => () {
        final target =
            goal.targetBodyWeightKg ??
            plan.targetWeightKg ??
            GoalTargets.bodyWeight(goal.kind, p.bodyWeightKg, p.heightCm)!;
        final current = p.bodyWeightKg;
        final down = target < current;
        int? real;
        if (pace != null && (down ? pace < -0.02 : pace > 0.02)) {
          real = ((target - current) / pace).ceil();
          if (real > 156) real = null;
        }
        final reached = down ? current <= target : current >= target;
        return GoalForecast(
          goal: goal.kind,
          current: current,
          target: target,
          weeksAtPlan: reached
              ? 0
              : WeightProjection.weeksTo(
                  inputs: inputs,
                  intakeKcal: plan.targetKcal,
                  target: target,
                  adherence: a,
                ),
          weeksAtRealPace: reached ? 0 : real,
          realPacePerWeek: pace,
        );
      }(),
      Goal.strength => () {
        final l = _lift;
        if (l == null) return GoalForecast(goal: goal.kind);
        final start = _liftStart ?? l.now;
        final target = goal.targetLiftKg ?? GoalTargets.strength(start);
        return GoalForecast(
          goal: goal.kind,
          current: l.now,
          target: target,
          liftName: l.name,
          weeksAtPlan: StrengthProjection.weeksTo(
            oneRepMaxKg: l.now,
            target: target,
            level: p.experienceLevel,
            slopePerWeek: _liftSlope,
            adherence: a,
          ),
        );
      }(),
      Goal.generalFitness => () {
        final met = _weeksMeetingWho(plan);
        final left = math.max(0, GoalTargets.fitnessWeeks - met);
        return GoalForecast(
          goal: goal.kind,
          current: met.toDouble(),
          target: GoalTargets.fitnessWeeks.toDouble(),
          weeksAtPlan: (left / a).ceil(),
        );
      }(),
    };

    final ws = _weeklyStatus;
    _weekStatus = ws?.classify(_weekSummaries(plan, 4));
  }

  double? _liftSlope;
  double? _liftStart;

  /// The plan's first barbell/dumbbell compound with a baseline or history.
  Future<LiftForecast?> _liftForecast(
    StoredPlan plan,
    TrainingProfile t,
    ExperienceLevel level,
    double adherence,
  ) async {
    _liftSlope = null;
    _liftStart = null;
    final baselines = {for (final b in t.baselines) b.movement: b};
    for (final day in plan.days.where((d) => d.isStrength)) {
      for (final p in day.exercises) {
        if (p.exercise.kind != ExerciseKind.compound) continue;
        final ref = p.exercise.loadReferences.firstOrNull;
        final baseline = ref == null ? null : baselines[ref.movement];
        final history = await _coach.oneRepMaxHistory(p.exerciseId);
        final points = history is Ok<List<(DateTime, double)>>
            ? history.value
            : const <(DateTime, double)>[];
        final base = baseline == null || ref == null
            ? null
            : baseline.estimatedOneRepMaxKg * ref.ratio;
        if (points.isEmpty && base == null) continue;
        final now = points.isNotEmpty ? points.last.$2 : base!;
        _liftStart = base ?? points.first.$2;
        _liftSlope = StrengthProjection.historySlopePerWeek(points);
        return LiftForecast(
          name: p.exerciseName,
          now: now,
          fromHistory: _liftSlope != null,
          weeks: {
            for (final w in const [4, 8, 12])
              w: StrengthProjection.at(
                oneRepMaxKg: now,
                weeks: w,
                level: level,
                slopePerWeek: _liftSlope,
                adherence: adherence,
              ),
          },
        );
      }
    }
    return null;
  }

  /// Full weeks since the plan started with 2+ strength sessions (happy or
  /// neutral) and some cardio or the steps goal on 3+ days.
  int _weeksMeetingWho(StoredPlan plan) {
    var weeks = 0;
    var monday = plan.startsOn.subtract(
      Duration(days: plan.startsOn.weekday - 1),
    );
    while (!monday.add(const Duration(days: 6)).isAfter(today)) {
      var strength = 0;
      var active = 0;
      for (var i = 0; i < 7; i++) {
        final d = monday.add(Duration(days: i));
        final o = outcomeOn(d);
        if (strengthOn(d) != null && o.credit > 0) strength++;
        if (o.bonus || logOf(d).stepsDone) active++;
      }
      if (strength >= 2 && active >= 3) weeks++;
      monday = monday.add(const Duration(days: 7));
    }
    return weeks;
  }

  List<WeekSummary> _weekSummaries(StoredPlan plan, int count) {
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var w = count - 1; w >= 0; w--)
        () {
          final start = monday.subtract(Duration(days: 7 * w));
          var planned = 0, completed = 0, skipped = 0, heavy = 0, up = 0;
          var volume = 0.0;
          for (var i = 0; i < 7; i++) {
            final d = start.add(Duration(days: i));
            if (d.isAfter(today)) break;
            final log = logOf(d);
            if (strengthOn(d) != null) {
              planned++;
              if (outcomeOn(d).mood == DayMood.happy) completed++;
            }
            if (log.skipped) skipped++;
            for (final item in log.items) {
              if (item.feedback == LoadFeedback.tooHeavy) heavy++;
              if (item.weightUp) up++;
              volume +=
                  (item.weightKg ?? 0) *
                  (item.reps ?? 0) *
                  (item.setsDone ?? 0);
            }
          }
          return WeekSummary(
            weekStart: start,
            plannedSessions: planned,
            completedSessions: completed,
            skippedSessions: skipped,
            volumeKg: volume,
            tooHeavyCount: heavy,
            weightIncreases: up,
          );
        }(),
    ];
  }

  /// Energy numbers of the active plan, recomputed for today's weight.
  EnergyEstimate? get energyToday {
    final p = profile;
    final t = training;
    final plan = _plan;
    if (p == null || t == null || plan == null) return null;
    return EnergyModel.estimate(
      PlanGenerator.energyInputs(
        profile: p,
        lifestyle: t.lifestyle,
        goal: plan.goal,
        age: p.ageOn(today),
        dailySteps: plan.dailyStepsTarget,
        strengthSessions: plan.strengthDaysPerWeek,
        sessionMinutes: t.daysPerWeek == 0
            ? 60
            : (t.minutesPerWeek / t.daysPerWeek).round(),
        cardio: [
          for (final c in plan.cardioDays)
            PlannedCardio(
              weekday: c.weekday,
              activity: c.activity!,
              minutes: c.minutes!,
            ),
        ],
      ),
    );
  }

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
  static DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.removeListener(load);
    _training.removeListener(load);
    super.dispose();
  }
}
