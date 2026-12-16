import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/services/energy_model.dart';
import 'package:gym_tracker/application/services/predictions.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';

const inputs = EnergyInputs(
  weightKg: 90,
  heightCm: 178,
  age: 30,
  sex: Sex.male,
  goal: Goal.fatLoss,
  dailySteps: 8000,
  occupation: OccupationActivity.sedentary,
  workHoursPerWeek: 40,
  strengthSessionsPerWeek: 3,
  sessionMinutes: 60,
  cardioMetMinutesPerWeek: 200,
);

void main() {
  group('weight projection', () {
    final e = EnergyModel.estimate(inputs);

    test('a deficit loses weight, more slowly every week (adaptation)', () {
      final points = WeightProjection.project(
        inputs: inputs,
        intakeKcal: e.targetIntake,
      );
      expect(points.first.estimate.value, 90);
      final losses = [
        for (var i = 1; i < points.length; i++)
          points[i - 1].estimate.value - points[i].estimate.value,
      ];
      expect(losses.first, greaterThan(0));
      expect(losses.last, lessThan(losses.first));
      // ~500 kcal/day ≈ 0.45 kg/week at first.
      expect(losses.first, closeTo(500 * 7 / 7700, 0.05));
      final last = points.last.estimate;
      expect(last.low, lessThan(last.value));
      expect(last.high, greaterThan(last.value));
    });

    test('missing sessions slows it down; maintenance changes nothing', () {
      final full = WeightProjection.weeksTo(
        inputs: inputs,
        intakeKcal: e.targetIntake,
        target: 86,
      )!;
      final half = WeightProjection.weeksTo(
        inputs: inputs,
        intakeKcal: e.targetIntake,
        target: 86,
        adherence: 0.5,
      )!;
      expect(half, greaterThan(full));
      expect(
        WeightProjection.weeksTo(
          inputs: inputs,
          intakeKcal: e.maintenance,
          target: 86,
        ),
        isNull,
      );
    });

    test('default targets: BMI 24.9 above 25, otherwise −5 %', () {
      expect(GoalTargets.bodyWeight(Goal.fatLoss, 90, 178), 78.9);
      expect(GoalTargets.bodyWeight(Goal.fatLoss, 70, 178), 66.5);
      expect(GoalTargets.bodyWeight(Goal.muscleGain, 70, 178), 73.5);
      expect(GoalTargets.bodyWeight(Goal.strength, 70, 178), isNull);
    });
  });

  group('strength projection', () {
    test('typical rate by level', () {
      final b = StrengthProjection.at(
        oneRepMaxKg: 100,
        weeks: 8,
        level: ExperienceLevel.beginner,
      );
      expect(b.value, closeTo(116, 0.001)); // 2 %/week
      expect(
        StrengthProjection.weeksTo(
          oneRepMaxKg: 100,
          target: 115,
          level: ExperienceLevel.intermediate,
        ),
        20,
      );
    });

    test('the user\'s own history wins when there is enough of it', () {
      final d = DateTime(2026, 11, 1);
      final slope = StrengthProjection.historySlopePerWeek([
        (d, 100),
        (d.add(const Duration(days: 7)), 102),
        (d.add(const Duration(days: 14)), 104),
      ]);
      expect(slope, closeTo(2, 1e-9));
      expect(
        StrengthProjection.historySlopePerWeek([(d, 100), (d, 101)]),
        isNull,
      );
    });
  });

  group('calendar faces', () {
    DayOutcome day({
      int planned = 5,
      int done = 0,
      bool cardioPlanned = false,
      bool cardioDone = false,
      bool skipped = false,
      bool weightUp = false,
      bool over = true,
    }) => DayOutcome.of(
      plannedExercises: planned,
      doneExercises: done,
      cardioPlanned: cardioPlanned,
      cardioDone: cardioDone,
      skipped: skipped,
      weightUp: weightUp,
      dayOver: over,
    );

    test('the agreed rules', () {
      expect(day(done: 5).mood, DayMood.happy);
      expect(day(done: 2, weightUp: true).mood, DayMood.happy);
      expect(day(done: 2).mood, DayMood.neutral);
      expect(day(done: 0).mood, DayMood.sad);
      expect(day(done: 0, over: false).mood, DayMood.none); // today
      expect(day(done: 5, skipped: true).mood, DayMood.sad);
      expect(day(done: 5, cardioPlanned: true, cardioDone: true).bonus, isTrue);
      expect(
        day(planned: 0, cardioPlanned: true, cardioDone: true).mood,
        DayMood.happy,
      );
      expect(day(planned: 0, cardioPlanned: true).mood, DayMood.neutral);
      expect(day(planned: 0).mood, DayMood.none); // rest day
    });

    test('adherence and streak', () {
      final happy = DayOutcome.of(
        plannedExercises: 1,
        doneExercises: 1,
        cardioPlanned: false,
        cardioDone: false,
        skipped: false,
        weightUp: false,
        dayOver: true,
      );
      const sad = DayOutcome(DayMood.sad);
      const half = DayOutcome(DayMood.neutral);
      const rest = DayOutcome(DayMood.none);
      final days = [(true, happy), (false, rest), (true, half), (true, sad)];
      expect(Adherence.rate(days), 0.5);
      expect(Adherence.streak(days), 2);
      expect(Adherence.rate([(false, rest)]), isNull);
    });
  });

  group('progression', () {
    double? next({
      double? current = 60,
      double used = 60,
      int reps = 8,
      LoadFeedback? feedback,
      double inc = 2.5,
    }) => Progression.nextWeight(
      current: current,
      used: used,
      repsDone: reps,
      repsMax: 10,
      incrementKg: inc,
      feedback: feedback,
    );

    test('double progression and the user\'s feedback', () {
      expect(next(), 60); // below the top of the range: same weight
      expect(next(reps: 10), 62.5); // top reached: one step more
      expect(next(feedback: LoadFeedback.tooLight), 65);
      expect(next(feedback: LoadFeedback.tooHeavy), 55); // −10 %
      expect(next(current: null, used: 12, inc: 1), 12); // first time
      expect(next(current: 0, used: 0, inc: 0), 0); // bodyweight
    });
  });

  group('robust trend (model improvement)', () {
    // Weekly weigh-ins going down 0.5 kg a week, with one typo (85 → 58).
    final clean = [for (var w = 0; w < 6; w++) (w * 7.0, 85 - 0.5 * w)];
    final withOutlier = [...clean]..[2] = (14.0, 58.0);

    test('Theil–Sen ignores one wrong point; least squares does not', () {
      expect(RobustTrend.slope(clean) * 7, closeTo(-0.5, 1e-9));
      expect(RobustTrend.slope(withOutlier) * 7, closeTo(-0.5, 1e-9));
      // Least squares is dragged far away by the single typo.
      expect(
        (LinearTrend.slope(withOutlier) * 7 + 0.5).abs(),
        greaterThan(0.5),
      );
    });

    test('median and robust scale', () {
      expect(RobustTrend.median([3, 1, 2]), 2);
      expect(RobustTrend.median([4, 1, 2, 3]), 2.5);
      final fit = RobustTrend.fit(clean)!;
      expect(fit.residualScale, closeTo(0, 1e-9)); // a perfect line
      expect(fit.halfWidth(50), isNull); // no scatter → no interval
      expect(RobustTrend.fit([(1, 1), (1, 2)]), isNull); // same x
    });

    test('the interval grows with scatter and with distance', () {
      List<(double, double)> noisy(double amp) => [
        for (var i = 0; i < 8; i++)
          (i * 7.0, 100 + 0.3 * i * 7 + (i.isEven ? amp : -amp)),
      ];
      final low = RobustTrend.fit(noisy(0.5))!;
      final high = RobustTrend.fit(noisy(2))!;
      expect(high.halfWidth(56)!, greaterThan(low.halfWidth(56)!));
      expect(low.halfWidth(84)!, greaterThan(low.halfWidth(56)!));
      expect(low.slope, closeTo(0.3, 0.05));
    });

    test('Student t quantiles', () {
      expect(TrendFit.studentT975(1), 12.706);
      expect(TrendFit.studentT975(11), 2.228); // nearest below: 10
      expect(TrendFit.studentT975(100), 1.96);
    });

    test('strength forecast uses the history interval when it can', () {
      final d = DateTime(2026, 10, 1);
      final history = [
        for (var i = 0; i < 6; i++)
          (d.add(Duration(days: 7 * i)), 100.0 + 2 * i + (i.isEven ? 1 : -1)),
      ];
      final trend = StrengthProjection.historyTrend(history)!;
      expect(trend.slopePerWeek, closeTo(2, 0.5));
      final withHistory = StrengthProjection.at(
        oneRepMaxKg: 110,
        weeks: 4,
        level: ExperienceLevel.intermediate,
        slopePerWeek: trend.slopePerWeek,
        history: trend,
      );
      final typical = StrengthProjection.at(
        oneRepMaxKg: 110,
        weeks: 4,
        level: ExperienceLevel.intermediate,
        slopePerWeek: trend.slopePerWeek,
      );
      expect(withHistory.value, typical.value); // same centre
      final half = trend.fit.halfWidth(trend.lastDay + 28)!;
      expect(withHistory.high - withHistory.value, closeTo(half, 1e-9));
      expect(withHistory.value - withHistory.low, closeTo(half, 1e-9));
    });
  });
}
