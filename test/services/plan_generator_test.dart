import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/services/contracts.dart';
import 'package:gym_tracker/application/services/energy_model.dart';
import 'package:gym_tracker/application/services/exercise_catalog.dart';
import 'package:gym_tracker/application/models/plan.dart';
import 'package:gym_tracker/application/services/plan_generator.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';
import 'package:gym_tracker/application/models/user_profile.dart';

import '../helpers.dart';

final today = DateTime(2026, 12, 2);

TrainingProfile training({
  List<int> days = const [1, 2, 3, 4, 5, 6, 7],
  int minutes = 75,
  double sleep = 7.5,
  WorkSchedule schedule = WorkSchedule.day,
  int workHours = 40,
  List<Injury> injuries = const [],
  Set<ActivityType> activities = const {},
  List<StrengthBaseline> baselines = const [],
  int steps = 6000,
}) => TrainingProfile(
  lifestyle: Lifestyle(
    workSchedule: schedule,
    occupationActivity: OccupationActivity.sedentary,
    workHoursPerWeek: workHours,
    sleepHours: sleep,
    dailySteps: steps,
  ),
  availability: [for (final d in days) AvailableDay(d, minutes)],
  injuries: injuries,
  activities: activities,
  baselines: baselines,
);

const intermediateLifts = [
  StrengthBaseline(
    movement: Movement.squat,
    weightKg: 100,
    reps: 5,
    source: BaselineSource.reported,
  ),
  StrengthBaseline(
    movement: Movement.benchPress,
    weightKg: 70,
    reps: 8,
    source: BaselineSource.reported,
  ),
  StrengthBaseline(
    movement: Movement.deadlift,
    weightKg: 120,
    reps: 5,
    source: BaselineSource.reported,
  ),
  StrengthBaseline(
    movement: Movement.overheadPress,
    weightKg: 45,
    reps: 6,
    source: BaselineSource.reported,
  ),
  StrengthBaseline(
    movement: Movement.barbellRow,
    weightKg: 60,
    reps: 8,
    source: BaselineSource.reported,
  ),
];

GeneratedPlan plan({
  ExperienceLevel level = ExperienceLevel.intermediate,
  Goal goal = Goal.muscleGain,
  TrainingProfile? t,
  UserProfile? profile,
}) {
  final p = profile ?? sampleProfile();
  final tp = t ?? training(baselines: intermediateLifts);
  final c = const RuleBasedClassifier().classify(
    ClassifierInput(
      profile: _withLevel(p, level),
      training: tp,
      features: _features(tp),
    ),
  );
  return PlanGenerator.generate(
    PlanInput(
      profile: _withLevel(p, level),
      training: tp,
      classification: c,
      goal: UserGoal(kind: goal),
      today: today,
    ),
  );
}

Map<String, double> _features(TrainingProfile t) => {
  'minutes_per_week': t.minutesPerWeek.toDouble(),
  'days_per_week': t.daysPerWeek.toDouble(),
  'sleep_hours': t.lifestyle!.sleepHours,
  'shift_work':
      const {
        WorkSchedule.night,
        WorkSchedule.rotating,
      }.contains(t.lifestyle!.workSchedule)
      ? 1
      : 0,
  'work_hours_per_week': t.lifestyle!.workHoursPerWeek.toDouble(),
  'occupation_activity': t.lifestyle!.occupationActivity.index.toDouble(),
  'injury_max_severity': t.injuries.fold(
    0,
    (m, i) => i.severity.index + 1 > m ? i.severity.index + 1 : m,
  ),
};

UserProfile _withLevel(UserProfile p, ExperienceLevel level) => UserProfile(
  displayName: p.displayName,
  birthDate: p.birthDate,
  sex: p.sex,
  heightCm: p.heightCm,
  bodyWeightKg: p.bodyWeightKg,
  experienceLevel: level,
  goal: p.goal,
);

void main() {
  group('rule-based classifier', () {
    test('the example from the brief: long days and short sleep', () {
      final t = training(
        days: [1, 3, 5],
        minutes: 45,
        sleep: 5.5,
        workHours: 60,
      );
      final c = const RuleBasedClassifier().classify(
        ClassifierInput(
          profile: sampleProfile(),
          training: t,
          features: _features(t),
        ),
      );
      expect(c.experience, ExperienceLevel.beginner);
      expect(c.timeAvailability, Level3.low); // 135 min/week
      expect(c.fatigue, Level3.high); // 2 (sleep) + 2 (hours)
      expect(UserClassification.fromCode(c.code).code, c.code);
    });
  });

  group('frequency and split', () {
    test('beginners: at most three full-body days, spread out', () {
      final p = plan(level: ExperienceLevel.beginner, t: training());
      expect(p.split, TrainingSplit.fullBody);
      expect(p.days.map((d) => d.weekday), [1, 3, 5]);
      expect(p.days.map((d) => d.type), [
        DayType.fullBodyA,
        DayType.fullBodyB,
        DayType.fullBodyA,
      ]);
    });

    test('intermediate with four days: upper/lower', () {
      final p = plan(
        t: training(days: [1, 2, 4, 5], baselines: intermediateLifts),
      );
      expect(p.split, TrainingSplit.upperLower);
      expect(p.days.map((d) => d.type), [
        DayType.upper,
        DayType.lower,
        DayType.upper,
        DayType.lower,
      ]);
    });

    test('high fatigue removes one day', () {
      final p = plan(
        t: training(sleep: 5, workHours: 60, baselines: intermediateLifts),
      );
      expect(p.classification.fatigue, Level3.high);
      expect(p.days, hasLength(3)); // 4 − 1
      expect(p.reasons.map((r) => r.code), contains(ReasonCode.fatigueReduced));
    });

    test('advanced, rested and with time: push/pull/legs twice', () {
      final p = plan(
        level: ExperienceLevel.advanced,
        t: training(minutes: 90, sleep: 8, baselines: intermediateLifts),
      );
      expect(p.split, TrainingSplit.pushPullLegs);
      expect(p.days, hasLength(6));
    });
  });

  group('sessions', () {
    test('fit in the minutes available, with at least three exercises', () {
      final short = plan(t: training(days: [1, 4], minutes: 30));
      final long = plan(t: training(days: [1, 4], minutes: 120));
      for (final d in short.days) {
        expect(d.exercises.length, greaterThanOrEqualTo(3));
      }
      expect(
        long.days.first.exercises.length,
        greaterThan(short.days.first.exercises.length),
      );
      for (final d in long.days) {
        final minutes = d.exercises.fold(0.0, (s, p) => s + p.minutes);
        expect(minutes, lessThanOrEqualTo(120 - 8));
      }
    });

    test('no repeated exercise in a day; deadlift once a week', () {
      final p = plan(
        t: training(days: [1, 2, 4, 5], baselines: intermediateLifts),
      );
      for (final d in p.days) {
        final names = d.exercises.map((e) => e.exercise).toList();
        expect(names.toSet(), hasLength(names.length));
      }
      final deadlifts = p.days
          .expand((d) => d.exercises)
          .where((e) => e.exercise == CatalogExercise.deadlift);
      expect(deadlifts, hasLength(1));
    });

    test('reps follow the goal', () {
      final strength = plan(goal: Goal.strength);
      final fat = plan(goal: Goal.fatLoss);
      final squatS = strength.days
          .expand((d) => d.exercises)
          .firstWhere((e) => e.exercise == CatalogExercise.backSquat);
      final squatF = fat.days
          .expand((d) => d.exercises)
          .firstWhere((e) => e.exercise == CatalogExercise.backSquat);
      expect((squatS.repsMin, squatS.repsMax), (4, 6));
      expect((squatF.repsMin, squatF.repsMax), (8, 12));
    });
  });

  group('weights', () {
    test('compounds from the typed lift, leaving 2 reps in reserve', () {
      // Squat 100 × 5 → 1RM 116.7; 6 reps + 2 RIR → 116.7 / (1 + 8/30) = 92.1
      // → rounded down to 2.5 kg = 90.
      final squat = plan().days
          .expand((d) => d.exercises)
          .firstWhere((e) => e.exercise == CatalogExercise.backSquat);
      expect(squat.repsMin, 6);
      expect(squat.weightKg, 90);
    });

    test('accessories: a medium-low weight from their reference lift', () {
      final w = PlanGenerator.startingWeight(
        CatalogExercise.legExtension,
        {for (final b in intermediateLifts) b.movement: b},
        reps: 10,
        rir: 3,
      );
      // 0.3 × 116.7 = 35 → 35 / (1 + 13/30) = 24.4 → 22.5
      expect(w, 22.5);
    });

    test('beginners without calibration: start light (no number)', () {
      final p = plan(
        level: ExperienceLevel.beginner,
        t: training(days: [1, 3, 5]),
      );
      final loaded = p.days
          .expand((d) => d.exercises)
          .where((e) => !e.exercise.isBodyweight);
      expect(loaded.every((e) => e.weightKg == null), isTrue);
      expect(
        p.reasons.map((r) => r.code),
        contains(ReasonCode.calibrationPending),
      );
    });

    test('beginners after calibrating: weights from the dumbbell tests', () {
      final p = plan(
        level: ExperienceLevel.beginner,
        t: training(
          days: [1, 3, 5],
          baselines: const [
            StrengthBaseline(
              movement: Movement.gobletSquat,
              weightKg: 16,
              reps: 10,
              rir: 3,
              source: BaselineSource.calibration,
            ),
          ],
        ),
      );
      final goblet = p.days.first.exercises.first;
      expect(goblet.exercise, CatalogExercise.gobletSquat);
      // 1RM = 16 × (1 + 13/30) = 22.9; 8 reps + 3 RIR → 16.2 → 16 kg.
      expect(goblet.weightKg, 16);
    });
  });

  group('injuries', () {
    test('severe knee: no squats or lunges, and no running', () {
      final p = plan(
        t: training(
          baselines: intermediateLifts,
          activities: {ActivityType.running, ActivityType.swimming},
          injuries: const [
            Injury(bodyArea: BodyArea.knee, severity: InjurySeverity.severe),
          ],
        ),
        goal: Goal.fatLoss,
      );
      final all = p.days.expand((d) => d.exercises).map((e) => e.exercise);
      expect(
        all.where((e) => e.contraindications.contains(BodyArea.knee)),
        isEmpty,
      );
      expect(
        p.cardio.map((c) => c.activity),
        isNot(contains(ActivityType.running)),
      );
      expect(p.reasons.map((r) => r.code), contains(ReasonCode.injuryAvoided));
    });

    test('moderate lower back: barbell variants replaced, not removed', () {
      final p = plan(
        t: training(
          days: [1, 2, 4, 5],
          baselines: intermediateLifts,
          injuries: const [
            Injury(
              bodyArea: BodyArea.lowerBack,
              severity: InjurySeverity.moderate,
            ),
          ],
        ),
      );
      final all = p.days.expand((d) => d.exercises).map((e) => e.exercise);
      expect(all, isNot(contains(CatalogExercise.deadlift)));
      expect(all, isNot(contains(CatalogExercise.backSquat)));
      expect(all, contains(CatalogExercise.legPress));
      expect(all, contains(CatalogExercise.hipThrust));
      expect(
        all.where(
          (e) =>
              e.equipment == Equipment.barbell &&
              e.contraindications.contains(BodyArea.lowerBack),
        ),
        isEmpty,
      );
    });

    test('mild injury: allowed with a caution', () {
      final p = plan(
        t: training(
          baselines: intermediateLifts,
          injuries: const [
            Injury(bodyArea: BodyArea.shoulder, severity: InjurySeverity.mild),
          ],
        ),
      );
      final bench = p.days
          .expand((d) => d.exercises)
          .firstWhere((e) => e.exercise == CatalogExercise.benchPress);
      expect(bench.caution, BodyArea.shoulder);
    });
  });

  group('cardio, steps and energy', () {
    test('sports go on free weekend days', () {
      final p = plan(
        level: ExperienceLevel.beginner,
        goal: Goal.fatLoss,
        t: training(
          days: [1, 3, 5, 6],
          activities: {ActivityType.tennis, ActivityType.cycling},
        ),
      );
      final saturday = p.cardio.firstWhere((c) => c.weekday == 6);
      expect(saturday.activity, ActivityType.tennis);
      expect(saturday.minutes, 60);
      // Three sessions for fat loss: the other two after strength days.
      expect(p.cardio, hasLength(3));
      expect(
        p.cardio.where((c) => c.weekday != 6).map((c) => c.minutes),
        everyElement(20),
      );
      expect(
        p.cardio.where((c) => c.weekday != 6).map((c) => c.activity),
        everyElement(ActivityType.cycling),
      );
    });

    test('steps rise 2,000 at a time towards the plateau', () {
      expect(
        PlanGenerator.stepsTarget(
          currentSteps: 4000,
          age: 30,
          goal: Goal.fatLoss,
        ),
        6000,
      );
      expect(
        PlanGenerator.stepsTarget(
          currentSteps: 9000,
          age: 30,
          goal: Goal.fatLoss,
        ),
        10000,
      );
      expect(
        PlanGenerator.stepsTarget(
          currentSteps: 7000,
          age: 65,
          goal: Goal.strength,
        ),
        7000,
      );
    });

    test('Mifflin–St Jeor matches the published equation', () {
      // Man, 75.5 kg, 178 cm, 23 y: 755 + 1112.5 − 115 + 5 = 1757.5
      expect(
        EnergyModel.bmr(weightKg: 75.5, heightCm: 178, age: 23, sex: Sex.male),
        1757.5,
      );
      expect(
        EnergyModel.bmr(weightKg: 60, heightCm: 165, age: 30, sex: Sex.female),
        600 + 1031.25 - 150 - 161,
      );
    });

    test('fat loss: a deficit of at most 500 kcal, never below the BMR', () {
      final p = plan(goal: Goal.fatLoss);
      final e = p.energy;
      expect(e.balance, lessThan(0));
      expect(e.balance, greaterThanOrEqualTo(-500));
      expect(e.targetIntake, greaterThanOrEqualTo(e.bmr));
      expect(e.proteinGrams, 120); // 75.5 × 1.6 = 120.8 → 120
    });

    test('muscle gain: a small surplus', () {
      final e = plan(goal: Goal.muscleGain).energy;
      expect(e.balance, greaterThan(0));
      expect(e.balance, lessThanOrEqualTo(350));
    });
  });

  test('the same input always gives the same plan', () {
    final a = plan();
    final b = plan();
    expect(
      a.days.map((d) => d.exercises.map((e) => '${e.exercise}${e.weightKg}')),
      b.days.map((d) => d.exercises.map((e) => '${e.exercise}${e.weightKg}')),
    );
  });

  test('no available days is an error', () {
    expect(() => plan(t: training(days: [])), throwsArgumentError);
  });

  test('dateOnly is used for plan dates', () {
    expect(dateOnly(today), '2026-12-02');
  });
}
