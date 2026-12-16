import 'dart:math' as math;

import '../models/enums.dart';
import '../models/training_enums.dart';
import '../models/training_profile.dart';
import '../models/user_profile.dart';
import 'contracts.dart';
import 'energy_model.dart';
import 'exercise_catalog.dart';
import '../models/plan.dart';

/// Everything the generator reads.
class PlanInput {
  const PlanInput({
    required this.profile,
    required this.training,
    required this.classification,
    required this.goal,
    required this.today,
  });

  final UserProfile profile;
  final TrainingProfile training;
  final UserClassification classification;
  final UserGoal goal;
  final DateTime today;
}

/// Step 4: turns the user's data, class and goal into a weekly plan. Pure
/// and deterministic (same input → same plan), so every rule is tested.
///
/// Evidence behind the rules (shown to the user as "why this plan"):
/// * Each muscle about twice a week grows more than once a week
///   (Schoenfeld, Ogborn & Krieger, 2016).
/// * Adults: strength training 2+ days and 150–300 min of moderate activity
///   per week (WHO guidelines, 2020).
/// * Steps: benefits level off around 8,000–10,000/day under 60 years and
///   6,000–8,000 at 60+ (Paluch et al., 2022).
/// * Load progression: add 2–10 % when the top of the rep range is reached
///   (ACSM position stand on progression models, 2009).
/// * Starting weights from the estimated 1RM (Epley) leaving 2–3 reps in
///   reserve (Helms et al., 2016).
abstract final class PlanGenerator {
  static GeneratedPlan generate(PlanInput input) {
    final training = input.training;
    if (training.availability.isEmpty) {
      throw ArgumentError('No training days available');
    }
    final c = input.classification;
    final goal = input.goal.kind;
    final beginner = c.experience == ExperienceLevel.beginner;
    final reasons = <PlanReason>[];

    // 1. How many strength days.
    final levelCap = switch (c.experience) {
      ExperienceLevel.beginner => 3,
      ExperienceLevel.intermediate => 4,
      ExperienceLevel.advanced =>
        c.fatigue == Level3.low && c.timeAvailability == Level3.high ? 6 : 5,
    };
    var cap = goal == Goal.generalFitness ? math.min(levelCap, 3) : levelCap;
    final fatigueCut = c.fatigue == Level3.high;
    if (fatigueCut) cap = math.max(2, cap - 1);
    final available = {
      for (final d in training.availability) d.weekday: d.minutes,
    };
    final n = math.min(available.length, cap);
    if (fatigueCut && available.length > n) {
      reasons.add(const PlanReason(ReasonCode.fatigueReduced));
    } else if (available.length > n) {
      reasons.add(PlanReason(ReasonCode.levelCap, {'days': n}));
    }

    // 2. Which weekdays: as evenly spread as possible.
    final weekdays = _spread(available, n);

    // 3. TrainingSplit and session types.
    final (split, types) = switch (n) {
      1 => (TrainingSplit.fullBody, [DayType.fullBodyA]),
      2 => (TrainingSplit.fullBody, [DayType.fullBodyA, DayType.fullBodyB]),
      3 => (
        TrainingSplit.fullBody,
        [DayType.fullBodyA, DayType.fullBodyB, DayType.fullBodyA],
      ),
      4 => (
        TrainingSplit.upperLower,
        [DayType.upper, DayType.lower, DayType.upper, DayType.lower],
      ),
      5 => (
        TrainingSplit.pplUpperLower,
        [
          DayType.push,
          DayType.pull,
          DayType.legs,
          DayType.upper,
          DayType.lower,
        ],
      ),
      _ => (
        TrainingSplit.pushPullLegs,
        [
          DayType.push,
          DayType.pull,
          DayType.legs,
          DayType.push,
          DayType.pull,
          DayType.legs,
        ],
      ),
    };
    reasons.add(
      PlanReason(ReasonCode.frequency, {'days': n, 'split': split.dbValue}),
    );

    // 4. Sessions.
    final baselines = {for (final b in training.baselines) b.movement: b};
    final injuries = {for (final i in training.injuries) i.bodyArea: i};
    final avoided = <BodyArea>{};
    final cautioned = <BodyArea>{};
    final usedThisWeek = <CatalogExercise>{};
    final seen = <DayType, int>{};
    final days = <PlannedDay>[];
    var shortSessions = false;
    for (final (i, weekday) in weekdays.indexed) {
      final type = types[i];
      final variant = seen[type] = (seen[type] ?? -1) + 1;
      final minutes = available[weekday]!;
      final exercises = <Prescription>[];
      var used = 0.0;
      for (final slot in _slots(type)) {
        final exercise = _pick(
          slot,
          beginner: beginner,
          variant: variant,
          injuries: injuries,
          avoided: avoided,
          today: exercises.map((p) => p.exercise).toSet(),
          week: usedThisWeek,
        );
        if (exercise == null) continue;
        final p = _prescribe(
          exercise,
          c,
          goal,
          baselines,
          injuries[exercise.contraindications.firstWhereOrNull(
            injuries.containsKey,
          )],
        );
        // Warm-up ≈ 8 min; keep at least three exercises.
        if (exercises.length >= 3 && used + p.minutes > minutes - 8) {
          shortSessions = true;
          break;
        }
        exercises.add(p);
        used += p.minutes;
        if (p.caution != null) cautioned.add(p.caution!);
      }
      usedThisWeek.addAll(exercises.map((p) => p.exercise));
      days.add(
        PlannedDay(
          weekday: weekday,
          type: type,
          variant: variant,
          exercises: exercises,
        ),
      );
    }
    if (shortSessions || c.timeAvailability == Level3.low) {
      reasons.add(const PlanReason(ReasonCode.timeShortSessions));
    }
    reasons.add(PlanReason(ReasonCode.repsForGoal, {'goal': goal.dbValue}));
    final calibrating =
        beginner &&
        !training.baselines.any((b) => b.source == BaselineSource.calibration);
    reasons.add(
      PlanReason(
        calibrating
            ? ReasonCode.calibrationPending
            : ReasonCode.startingWeights,
      ),
    );
    reasons.add(const PlanReason(ReasonCode.progression));
    for (final area in avoided) {
      reasons.add(PlanReason(ReasonCode.injuryAvoided, {'area': area.dbValue}));
    }
    for (final area in cautioned.difference(avoided)) {
      reasons.add(PlanReason(ReasonCode.injuryCaution, {'area': area.dbValue}));
    }

    // 5. Cardio and steps.
    final age = input.profile.ageOn(input.today);
    final cardio = _cardio(
      goal: goal,
      fatigue: c.fatigue,
      available: available,
      strengthDays: weekdays.toSet(),
      liked: training.activities,
      injuries: injuries,
    );
    final currentSteps = training.lifestyle?.dailySteps ?? 5000;
    final steps = stepsTarget(currentSteps: currentSteps, age: age, goal: goal);
    reasons.add(
      PlanReason(ReasonCode.steps, {
        'current': currentSteps,
        'target': steps,
        'older': age >= 60 ? 1 : 0,
      }),
    );
    final cardioMinutes = cardio.fold(0, (s, x) => s + x.minutes);
    reasons.add(PlanReason(ReasonCode.cardio, {'minutes': cardioMinutes}));

    // 6. Energy.
    final energy = EnergyModel.estimate(
      energyInputs(
        profile: input.profile,
        lifestyle: training.lifestyle,
        goal: goal,
        age: age,
        dailySteps: steps,
        strengthSessions: days.length,
        sessionMinutes: days.isEmpty
            ? 0
            : (days.map((d) => available[d.weekday]!).reduce((a, b) => a + b) /
                      days.length)
                  .round(),
        cardio: cardio,
      ),
    );
    reasons.add(PlanReason(ReasonCode.energy, {'goal': goal.dbValue}));
    reasons.add(const PlanReason(ReasonCode.protein));

    return GeneratedPlan(
      goal: goal,
      classification: c,
      split: split,
      days: days,
      cardio: cardio,
      dailyStepsTarget: steps,
      currentSteps: currentSteps,
      energy: energy,
      reasons: reasons,
    );
  }

  static EnergyInputs energyInputs({
    required UserProfile profile,
    required Lifestyle? lifestyle,
    required Goal goal,
    required int age,
    required int dailySteps,
    required int strengthSessions,
    required int sessionMinutes,
    required List<PlannedCardio> cardio,
    double? weightKg,
  }) => EnergyInputs(
    weightKg: weightKg ?? profile.bodyWeightKg,
    heightCm: profile.heightCm,
    age: age,
    sex: profile.sex,
    goal: goal,
    dailySteps: dailySteps,
    occupation: lifestyle?.occupationActivity ?? OccupationActivity.sedentary,
    workHoursPerWeek: lifestyle?.workHoursPerWeek ?? 0,
    strengthSessionsPerWeek: strengthSessions,
    sessionMinutes: sessionMinutes,
    cardioMetMinutesPerWeek: cardio.fold(
      0,
      (s, c) => s + (c.activity.met - 1) * c.minutes,
    ),
  );

  /// Raise the daily steps by 2,000 at a time (rounded to 500) towards the
  /// range where the benefit levels off (Paluch et al., 2022).
  static int stepsTarget({
    required int currentSteps,
    required int age,
    required Goal goal,
  }) {
    final ceiling = age >= 60
        ? (goal == Goal.fatLoss ? 8000 : 7000)
        : (goal == Goal.fatLoss || goal == Goal.generalFitness ? 10000 : 8000);
    if (currentSteps >= ceiling) return (currentSteps / 500).round() * 500;
    return math.min(ceiling, ((currentSteps + 2000) / 500).round() * 500);
  }

  // ------------------------------------------------------------ internals

  /// Picks [n] of the available weekdays maximising the smallest gap between
  /// sessions (rest days), then the minutes available.
  static List<int> _spread(Map<int, int> available, int n) {
    final days = available.keys.toList()..sort();
    if (n >= days.length) return days;
    List<int>? best;
    var bestGap = -1;
    var bestMinutes = -1;
    void visit(int start, List<int> chosen) {
      if (chosen.length == n) {
        var gap = 7;
        for (var i = 0; i < n; i++) {
          final next = i + 1 < n ? chosen[i + 1] : chosen[0] + 7;
          gap = math.min(gap, next - chosen[i]);
        }
        final minutes = chosen.fold(0, (s, d) => s + available[d]!);
        if (gap > bestGap || (gap == bestGap && minutes > bestMinutes)) {
          best = [...chosen];
          bestGap = gap;
          bestMinutes = minutes;
        }
        return;
      }
      for (var i = start; i < days.length; i++) {
        visit(i + 1, [...chosen, days[i]]);
      }
    }

    visit(0, []);
    return best!;
  }

  /// The slots of each session type, most important first; the session is
  /// cut when time runs out.
  static List<Slot> _slots(DayType type) => switch (type) {
    DayType.fullBodyA => [
      Slot.squat,
      Slot.horizontalPush,
      Slot.horizontalPull,
      Slot.kneeFlexion,
      Slot.lateralRaise,
      Slot.core,
      Slot.triceps,
      Slot.calves,
    ],
    DayType.fullBodyB => [
      Slot.hinge,
      Slot.verticalPush,
      Slot.verticalPull,
      Slot.lunge,
      Slot.inclinePush,
      Slot.biceps,
      Slot.core,
      Slot.rearDelt,
    ],
    DayType.upper => [
      Slot.horizontalPush,
      Slot.horizontalPull,
      Slot.verticalPush,
      Slot.verticalPull,
      Slot.lateralRaise,
      Slot.biceps,
      Slot.triceps,
      Slot.rearDelt,
    ],
    DayType.lower => [
      Slot.squat,
      Slot.hinge,
      Slot.lunge,
      Slot.kneeFlexion,
      Slot.calves,
      Slot.core,
      Slot.kneeExtension,
    ],
    DayType.push => [
      Slot.horizontalPush,
      Slot.verticalPush,
      Slot.inclinePush,
      Slot.lateralRaise,
      Slot.triceps,
      Slot.core,
    ],
    DayType.pull => [
      Slot.horizontalPull,
      Slot.verticalPull,
      Slot.rearDelt,
      Slot.biceps,
      Slot.core,
    ],
    DayType.legs => [
      Slot.squat,
      Slot.hinge,
      Slot.lunge,
      Slot.kneeFlexion,
      Slot.kneeExtension,
      Slot.calves,
      Slot.core,
    ],
  };

  /// The first candidate that the injuries allow. Severe: avoid anything
  /// loading the area. Moderate: avoid barbell variants loading it. Mild:
  /// allowed, with a caution. The second session of a type starts from the
  /// second candidate (variety); the deadlift is done once a week.
  static CatalogExercise? _pick(
    Slot slot, {
    required bool beginner,
    required int variant,
    required Map<BodyArea, Injury> injuries,
    required Set<BodyArea> avoided,
    required Set<CatalogExercise> today,
    required Set<CatalogExercise> week,
  }) {
    final all = CatalogExercise.candidates(slot, beginner: beginner);
    final rotated = [
      ...all.skip(variant % all.length),
      ...all.take(variant % all.length),
    ];
    for (final e in rotated) {
      if (today.contains(e)) continue;
      if (e == CatalogExercise.deadlift && week.contains(e)) continue;
      BodyArea? blockedBy;
      for (final area in e.contraindications) {
        final injury = injuries[area];
        if (injury == null) continue;
        if (injury.severity == InjurySeverity.severe ||
            (injury.severity == InjurySeverity.moderate &&
                e.equipment == Equipment.barbell)) {
          blockedBy = area;
          break;
        }
      }
      if (blockedBy != null) {
        avoided.add(blockedBy);
        continue;
      }
      return e;
    }
    return null;
  }

  static Prescription _prescribe(
    CatalogExercise e,
    UserClassification c,
    Goal goal,
    Map<Movement, StrengthBaseline> baselines,
    Injury? mildInjury,
  ) {
    final compound = e.kind == ExerciseKind.compound;
    final beginner = c.experience == ExperienceLevel.beginner;
    var (repsMin, repsMax, rest) = switch ((goal, compound)) {
      (Goal.strength, true) => (4, 6, 180),
      (Goal.strength, false) => (8, 10, 90),
      (Goal.muscleGain, true) => (6, 10, 120),
      (Goal.muscleGain, false) => (10, 15, 75),
      (Goal.fatLoss, true) => (8, 12, 90),
      (Goal.fatLoss, false) => (12, 15, 60),
      (Goal.generalFitness, true) => (8, 12, 90),
      (Goal.generalFitness, false) => (10, 15, 60),
    };
    if (beginner && compound && repsMin < 6) {
      (repsMin, repsMax) = (6, 8); // technique first
    }
    if (e.isBodyweight) (repsMin, repsMax) = (8, 15);
    var sets = switch ((c.experience, compound)) {
      (ExperienceLevel.advanced, true) => 4,
      (ExperienceLevel.beginner, false) => 2,
      _ => 3,
    };
    if (c.fatigue == Level3.high) sets -= 1;
    if (c.timeAvailability == Level3.low && !compound) sets -= 1;
    sets = sets.clamp(2, 5);
    // Reps in reserve: 2 on compounds, 3 on accessories (medium-low start);
    // beginners 3 on everything.
    final rir = compound && !beginner ? 2 : 3;
    return Prescription(
      exercise: e,
      sets: sets,
      repsMin: repsMin,
      repsMax: repsMax,
      restSeconds: rest,
      weightKg: startingWeight(e, baselines, reps: repsMin, rir: rir),
      caution: mildInjury?.bodyArea,
    );
  }

  /// Working weight for [reps] reps leaving [rir] in reserve, from the
  /// first reference the user has a baseline for:
  /// 1RM(exercise) ≈ ratio × 1RM(reference); weight = 1RM / (1 + (reps +
  /// rir) / 30) (Epley), rounded down to the exercise's increment.
  static double? startingWeight(
    CatalogExercise e,
    Map<Movement, StrengthBaseline> baselines, {
    required int reps,
    required int rir,
  }) {
    if (e.isBodyweight) return 0;
    for (final ref in e.loadReferences) {
      final b = baselines[ref.movement];
      if (b == null) continue;
      final oneRepMax = b.estimatedOneRepMaxKg * ref.ratio;
      final raw = oneRepMax / (1 + (reps + rir) / 30);
      return roundDown(raw, e.incrementKg);
    }
    return null;
  }

  static double roundDown(double kg, double increment) {
    if (increment <= 0) return kg;
    final steps = (kg / increment).floor();
    return math.max(1, steps) * increment;
  }

  /// Cardio sessions by goal (fat loss 3, general fitness 2, otherwise 1;
  /// one less with high fatigue), on available days without strength first,
  /// sports on the weekend, avoiding impact with knee/ankle/hip injuries.
  static List<PlannedCardio> _cardio({
    required Goal goal,
    required Level3 fatigue,
    required Map<int, int> available,
    required Set<int> strengthDays,
    required Set<ActivityType> liked,
    required Map<BodyArea, Injury> injuries,
  }) {
    var sessions = switch (goal) {
      Goal.fatLoss => 3,
      Goal.generalFitness => 2,
      _ => 1,
    };
    if (fatigue == Level3.high) sessions = math.max(1, sessions - 1);
    const impact = {
      ActivityType.running,
      ActivityType.jumpRope,
      ActivityType.football,
      ActivityType.basketball,
      ActivityType.volleyball,
      ActivityType.tennis,
      ActivityType.hiking,
    };
    final lowerLimbInjured = injuries.values.any(
      (i) =>
          i.severity != InjurySeverity.mild &&
          const {
            BodyArea.knee,
            BodyArea.ankle,
            BodyArea.hip,
          }.contains(i.bodyArea),
    );
    bool allowed(ActivityType a) => !(lowerLimbInjured && impact.contains(a));
    final sports = [
      for (final a in ActivityType.values)
        if (liked.contains(a) && a.kind == ActivityKind.sport && allowed(a)) a,
    ];
    final cardio = [
      for (final a in ActivityType.values)
        if (liked.contains(a) && a.kind == ActivityKind.cardio && allowed(a)) a,
    ];
    if (cardio.isEmpty) cardio.add(ActivityType.walking);

    final free = available.keys.where((d) => !strengthDays.contains(d)).toList()
      // Weekend first (sports with friends), then the rest.
      ..sort((a, b) => (b >= 6 ? 1 : 0) - (a >= 6 ? 1 : 0));
    final result = <PlannedCardio>[];
    var sportIndex = 0;
    var cardioIndex = 0;
    for (final day in free) {
      if (result.length == sessions) break;
      final weekend = day >= 6;
      final sport = weekend && sportIndex < sports.length;
      final activity = sport
          ? sports[sportIndex++]
          : cardio[cardioIndex++ % cardio.length];
      final minutes = sport
          ? 60
          : math.min(
              available[day]!,
              fatigue == Level3.high ? 30 : (goal == Goal.fatLoss ? 45 : 40),
            );
      result.add(
        PlannedCardio(weekday: day, activity: activity, minutes: minutes),
      );
    }
    // Not enough free days: a short session after strength training.
    final strength = strengthDays.toList()..sort();
    for (final day in strength) {
      if (result.length >= sessions) break;
      result.add(
        PlannedCardio(
          weekday: day,
          activity: cardio[cardioIndex++ % cardio.length],
          minutes: 20,
        ),
      );
    }
    return result..sort((a, b) => a.weekday.compareTo(b.weekday));
  }
}

extension _FirstWhereOrNull<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final e in this) {
      if (test(e)) return e;
    }
    return null;
  }
}
