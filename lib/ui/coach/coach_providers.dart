import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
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
import '../core/state/session_provider.dart';
import '../core/state/training_profile_provider.dart';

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

// The coach tab with Riverpod:
//
//   sessionProvider ─────────┐
//   trainingProfileProvider ─┤
//   databaseRevisionProvider ┤
//   coachMonthProvider ──────┼──► coachProvider (AsyncNotifier<CoachState>)
//   clockProvider ───────────┤         │  build(): reads plans, logs and
//   userClassifierProvider ──┤         │  weigh-ins and computes the
//   goalSourceProvider ──────┤         │  predictions → an immutable
//   weeklyStatusClassifier ──┘         ▼  CoachState
//                                   TodayView, CalendarView, ProgressView…
//
// When any input changes (a tick in the checklist bumps the database
// revision, the user moves the calendar to another month…) Riverpod runs
// build() again by itself. The actions (complete, undo, log weight…) only
// write; they never reload by hand.

const quoteCount = 20;

/// The motivational phrase of this visit: chosen once per app start (the
/// provider is never disposed). Tests override it to get a fixed phrase.
final quoteIndexProvider = Provider<int>(
  (ref) => math.Random().nextInt(quoteCount),
);

/// The month shown in the calendar.
final coachMonthProvider = NotifierProvider<CoachMonthNotifier, DateTime>(
  CoachMonthNotifier.new,
);

class CoachMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final today = ref.watch(clockProvider)();
    return DateTime(today.year, today.month);
  }

  void showMonth(int delta) =>
      state = DateTime(state.year, state.month + delta);
}

/// Everything the coach screens show, computed once per build. Immutable;
/// the getters below are pure calculations on it (calendar faces,
/// adherence, streak…).
class CoachState {
  const CoachState({
    required this.status,
    required this.today,
    required this.month,
    required this.quoteIndex,
    this.profile,
    this.training,
    this.plan,
    this.plans = const [],
    this.logs = const {},
    this.weights = const [],
    this.forecast,
    this.lift,
    this.weekStatus,
    this.projection = const [],
  });

  final CoachStatus status;
  final DateTime today;
  final DateTime month;

  /// The motivational phrase of this visit.
  final int quoteIndex;

  final UserProfile? profile;
  final TrainingProfile? training;

  /// The active plan (null before the first one).
  final StoredPlan? plan;

  /// All plans, newest first: past days are judged by the plan of that day.
  final List<StoredPlan> plans;

  final Map<DateTime, DayLog> logs;
  final List<(DateTime, double)> weights;
  final GoalForecast? forecast;
  final LiftForecast? lift;
  final WeeklyStatus? weekStatus;

  /// Weight projection (12 weeks, with the user's adherence).
  final List<ProjectionPoint> projection;

  CoachState copyWith({
    GoalForecast? forecast,
    LiftForecast? lift,
    WeeklyStatus? weekStatus,
    List<ProjectionPoint>? projection,
  }) => CoachState(
    status: status,
    today: today,
    month: month,
    quoteIndex: quoteIndex,
    profile: profile,
    training: training,
    plan: plan,
    plans: plans,
    logs: logs,
    weights: weights,
    forecast: forecast ?? this.forecast,
    lift: lift ?? this.lift,
    weekStatus: weekStatus ?? this.weekStatus,
    projection: projection ?? this.projection,
  );

  DayLog logOf(DateTime day) => logs[dayOf(day)] ?? DayLog(day: dayOf(day));
  DayLog get todayLog => logOf(today);

  // ------------------------------------------------------------- checklist

  StoredDay? strengthOn(DateTime day) => _planOn(day)?.strengthOn(day.weekday);
  StoredDay? cardioOn(DateTime day) => _planOn(day)?.cardioOn(day.weekday);

  StoredPlan? _planOn(DateTime day) {
    for (final p in plans) {
      if (p.appliesOn(day)) return p;
    }
    return null;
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

  /// Energy numbers of the active plan, recomputed for today's weight.
  EnergyEstimate? get energyToday {
    final p = profile;
    final t = training;
    final active = plan;
    if (p == null || t == null || active == null) return null;
    return EnergyModel.estimate(_energyInputs(p, t, active, today));
  }

  /// Full weeks since the plan started with 2+ strength sessions (happy or
  /// neutral) and some cardio or the steps goal on 3+ days.
  int weeksMeetingWho(StoredPlan plan) {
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

  List<WeekSummary> weekSummaries(int count) {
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
}

/// The energy model's inputs for the active plan.
EnergyInputs _energyInputs(
  UserProfile p,
  TrainingProfile t,
  StoredPlan plan,
  DateTime today,
) => PlanGenerator.energyInputs(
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
);

/// True while a coach action writes (the buttons wait for it).
final coachBusyProvider = NotifierProvider<BusyNotifier, bool>(
  BusyNotifier.new,
);

/// The coach: an [AsyncNotifier] whose state is the [CoachState] above.
final coachProvider = AsyncNotifierProvider<CoachNotifier, CoachState>(
  CoachNotifier.new,
);

class CoachNotifier extends AsyncNotifier<CoachState> {
  @override
  Future<CoachState> build() async {
    // Every `watch` below is a dependency: when it changes, build() runs
    // again. They are all read before the first `await`.
    ref.watch(databaseRevisionProvider);
    final month = ref.watch(coachMonthProvider);
    final today = dayOf(ref.watch(clockProvider)());
    final quote = ref.watch(quoteIndexProvider);
    final coach = ref.watch(coachRepositoryProvider);
    final goals = ref.watch(goalSourceProvider);
    final weeklyStatus = ref.watch(weeklyStatusClassifierProvider);
    final profileFuture = ref.watch(sessionProvider.future);
    final trainingFuture = ref.watch(trainingProfileProvider.future);

    CoachState only(CoachStatus status) => CoachState(
      status: status,
      today: today,
      month: month,
      quoteIndex: quote,
    );

    final profile = await profileFuture;
    final training = await trainingFuture;
    if (profile == null) return only(CoachStatus.loading); // onboarding
    if (!training.isAnswered || training.availability.isEmpty) {
      return only(CoachStatus.needsTrainingProfile);
    }
    final plans = await coach.allPlans();
    if (plans case Error()) return only(CoachStatus.error);
    final all = (plans as Ok<List<StoredPlan>>).value;
    final active = all.where((p) => p.isActive).firstOrNull;
    if (active == null) return only(CoachStatus.needsPlan);

    // Logs: the shown month plus the last 8 weeks (progress).
    final from = _earliest(
      DateTime(month.year, month.month),
      today.subtract(const Duration(days: 56)),
    );
    final to = _latest(DateTime(month.year, month.month + 1, 0), today);
    final logs = await coach.logsBetween(from, to);
    final weights = await coach.bodyWeights();

    final base = CoachState(
      status: CoachStatus.ready,
      today: today,
      month: month,
      quoteIndex: quote,
      profile: profile,
      training: training,
      plan: active,
      plans: all,
      logs: {
        if (logs case Ok(:final value))
          for (final l in value) dayOf(l.day): l,
      },
      weights: weights is Ok<List<(DateTime, double)>> ? weights.value : [],
    );
    return _withProgress(base, coach, goals, weeklyStatus);
  }

  // ------------------------------------------------------------------- plan

  /// Step 3 → step 4: classify, then generate. Not saved yet.
  Future<GeneratedPlan?> preview() async {
    final p = ref.read(profileProvider);
    final t = ref.read(trainingProfileProvider).value;
    if (p == null || t == null || t.availability.isEmpty) return null;
    final today = dayOf(ref.read(clockProvider)());
    final input = ClassifierInput(
      profile: p,
      training: t,
      features: UserFeatures.of(p, t, today),
    );
    final goals = await ref.read(goalSourceProvider).goalsFor(p);
    return PlanGenerator.generate(
      PlanInput(
        profile: p,
        training: t,
        classification: ref.read(userClassifierProvider).classify(input),
        goal: goals.isEmpty ? UserGoal(kind: p.goal) : goals.first,
        today: today,
      ),
    );
  }

  Future<Exception?> accept(GeneratedPlan plan, {required bool spanish}) async {
    final p = ref.read(profileProvider)!;
    final goals = await ref.read(goalSourceProvider).goalsFor(p);
    final goal = goals.isEmpty ? null : goals.first;
    return _write(
      () => _coach.savePlan(
        plan,
        spanish: spanish,
        today: _today,
        targetWeightKg:
            goal?.targetBodyWeightKg ??
            GoalTargets.bodyWeight(plan.goal, p.bodyWeightKg, p.heightCm),
      ),
    );
  }

  /// Runs a write with [coachBusyProvider] on; null or the error.
  Future<Exception?> _write(Future<Result<Object?>> Function() action) async =>
      errorOf(await ref.read(coachBusyProvider.notifier).run(action));

  // ------------------------------------------------------------- checklist
  // Each action only writes. The write bumps the database revision, so
  // build() runs again and every coach screen shows the new state.

  Future<Exception?> complete(
    StoredPrescription p, {
    required double weightKg,
    required int reps,
    required int sets,
    LoadFeedback? feedback,
  }) => _write(
    () => _coach.completeExercise(
      _today,
      p,
      weightKg: weightKg,
      reps: reps,
      sets: sets,
      feedback: feedback,
    ),
  );

  Future<Exception?> undo(StoredPrescription p) =>
      _write(() => _coach.undoExercise(_today, p.id));

  Future<Exception?> setCardio(StoredDay day, bool done) =>
      _write(() => _coach.setCardioDone(_today, day.id, done));

  Future<Exception?> setSteps(bool done) =>
      _write(() => _coach.setStepsDone(_today, done));

  Future<Exception?> setSkipped(bool skipped) =>
      _write(() => _coach.setSkipped(_today, skipped));

  Future<Exception?> logWeight(double kg) async {
    final session = ref.read(sessionProvider.notifier);
    final error = await _write(() => _coach.logBodyWeight(_today, kg));
    if (error == null) await session.reload(); // profile weight changed
    return error;
  }

  CoachRepository get _coach => ref.read(coachRepositoryProvider);
  DateTime get _today => dayOf(ref.read(clockProvider)());

  // -------------------------------------------------------------- progress

  Future<CoachState> _withProgress(
    CoachState s,
    CoachRepository coach,
    GoalSource goals,
    WeeklyStatusClassifier? weeklyStatus,
  ) async {
    final p = s.profile!;
    final t = s.training!;
    final plan = s.plan!;
    final today = s.today;
    final goalList = await goals.goalsFor(p);
    final goal = goalList.isEmpty ? UserGoal(kind: plan.goal) : goalList.first;
    final a = math.max(0.3, s.adherence ?? 1);
    final inputs = _energyInputs(p, t, plan, today);
    final projection = WeightProjection.project(
      inputs: inputs,
      intakeKcal: plan.targetKcal,
      adherence: a,
    );

    // Real pace from the weigh-ins of the last 6 weeks.
    final recent = s.weights
        .where((w) => !w.$1.isBefore(today.subtract(const Duration(days: 42))))
        .toList();
    double? pace;
    if (recent.length >= 3 &&
        recent.last.$1.difference(recent.first.$1).inDays >= 14) {
      final first = recent.first.$1;
      // Robust (Theil–Sen) slope: one odd weigh-in does not bend it.
      pace =
          RobustTrend.slope([
            for (final (d, w) in recent)
              (d.difference(first).inDays.toDouble(), w),
          ]) *
          7;
    }

    final lift = await _liftForecast(coach, plan, t, p.experienceLevel, a);

    final forecast = switch (goal.kind) {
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
        final l = lift?.forecast;
        if (l == null) return GoalForecast(goal: goal.kind);
        final start = lift!.start ?? l.now;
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
            slopePerWeek: lift.slope,
            adherence: a,
          ),
        );
      }(),
      Goal.generalFitness => () {
        final met = s.weeksMeetingWho(plan);
        final left = math.max(0, GoalTargets.fitnessWeeks - met);
        return GoalForecast(
          goal: goal.kind,
          current: met.toDouble(),
          target: GoalTargets.fitnessWeeks.toDouble(),
          weeksAtPlan: (left / a).ceil(),
        );
      }(),
    };

    return s.copyWith(
      projection: projection,
      forecast: forecast,
      lift: lift?.forecast,
      weekStatus: weeklyStatus?.classify(s.weekSummaries(4)),
    );
  }

  /// The plan's first barbell/dumbbell compound with a baseline or history.
  Future<({LiftForecast forecast, double? slope, double? start})?>
  _liftForecast(
    CoachRepository coach,
    StoredPlan plan,
    TrainingProfile t,
    ExperienceLevel level,
    double adherence,
  ) async {
    final baselines = {for (final b in t.baselines) b.movement: b};
    for (final day in plan.days.where((d) => d.isStrength)) {
      for (final p in day.exercises) {
        if (p.exercise.kind != ExerciseKind.compound) continue;
        final load = p.exercise.loadReferences.firstOrNull;
        final baseline = load == null ? null : baselines[load.movement];
        final history = await coach.oneRepMaxHistory(p.exerciseId);
        final points = history is Ok<List<(DateTime, double)>>
            ? history.value
            : const <(DateTime, double)>[];
        final base = baseline == null || load == null
            ? null
            : baseline.estimatedOneRepMaxKg * load.ratio;
        if (points.isEmpty && base == null) continue;
        final now = points.isNotEmpty ? points.last.$2 : base!;
        final trend = StrengthProjection.historyTrend(points);
        final slope = trend?.slopePerWeek;
        return (
          slope: slope,
          start: base ?? points.first.$2,
          forecast: LiftForecast(
            name: p.exerciseName,
            now: now,
            fromHistory: slope != null,
            weeks: {
              for (final w in const [4, 8, 12])
                w: StrengthProjection.at(
                  oneRepMaxKg: now,
                  weeks: w,
                  level: level,
                  slopePerWeek: slope,
                  adherence: adherence,
                  history: trend,
                ),
            },
          ),
        );
      }
    }
    return null;
  }

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
  static DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;
}

/// The last computed [CoachState] (kept while build() runs again), or null
/// before the first one. The coach widgets watch this one.
final coachStateProvider = Provider<CoachState?>(
  (ref) => ref.watch(coachProvider).value,
);
