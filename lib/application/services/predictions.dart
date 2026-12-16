import 'dart:math' as math;

import '../models/enums.dart';
import '../models/training_enums.dart';
import 'energy_model.dart';

/// A predicted value with an uncertainty range.
class Estimate {
  const Estimate(this.value, this.low, this.high);
  final double value;
  final double low;
  final double high;
}

/// One point of a projected curve (weeks from today).
class ProjectionPoint {
  const ProjectionPoint(this.week, this.estimate);
  final int week;
  final Estimate estimate;
}

/// Default targets when the goals onboarding gives none.
abstract final class GoalTargets {
  /// Fat loss: a BMI of 24.9 when above 25 (WHO "normal" range), otherwise
  /// 5 % less. Muscle gain: 5 % more.
  static double? bodyWeight(Goal goal, double weightKg, double heightCm) {
    final m = heightCm / 100;
    return switch (goal) {
      Goal.fatLoss =>
        weightKg / (m * m) > 25
            ? (24.9 * m * m * 10).roundToDouble() / 10
            : (weightKg * 0.95 * 10).roundToDouble() / 10,
      Goal.muscleGain => (weightKg * 1.05 * 10).roundToDouble() / 10,
      _ => null,
    };
  }

  /// Strength: 15 % more estimated 1RM on the main lift.
  static double strength(double oneRepMaxKg) => oneRepMaxKg * 1.15;

  /// General fitness: 12 weeks meeting the WHO minimum (2 strength sessions
  /// and 150 min of activity).
  static const fitnessWeeks = 12;
}

/// Weight over the coming weeks. Instead of the static "7,700 kcal = 1 kg"
/// rule, expenditure is recomputed every week for the new body weight, so
/// the change slows down as in reality (simplified from Hall et al., 2011).
/// The range is ±25 % of the change.
abstract final class WeightProjection {
  static List<ProjectionPoint> project({
    required EnergyInputs inputs,
    required double intakeKcal,
    int weeks = 12,
    double adherence = 1,
  }) {
    final start = inputs.weightKg;
    var w = start;
    final points = [ProjectionPoint(0, Estimate(w, w, w))];
    for (var week = 1; week <= weeks; week++) {
      final maintenance = EnergyModel.estimate(inputs.withWeight(w))
          .maintenance;
      // Only the planned part of the change happens on missed days.
      final balance = (intakeKcal - maintenance) * adherence;
      w += balance * 7 / EnergyModel.kcalPerKg;
      final change = w - start;
      final a = start + change * 0.75;
      final b = start + change * 1.25;
      points.add(
        ProjectionPoint(week, Estimate(w, math.min(a, b), math.max(a, b))),
      );
    }
    return points;
  }

  /// Weeks until the projection reaches [target] (null if not within
  /// [maxWeeks]).
  static int? weeksTo({
    required EnergyInputs inputs,
    required double intakeKcal,
    required double target,
    double adherence = 1,
    int maxWeeks = 156,
  }) {
    final start = inputs.weightKg;
    if ((target - start).abs() < 0.1) return 0;
    final down = target < start;
    final points = project(
      inputs: inputs,
      intakeKcal: intakeKcal,
      weeks: maxWeeks,
      adherence: adherence,
    );
    for (final p in points) {
      final w = p.estimate.value;
      if (down ? w <= target : w >= target) return p.week;
    }
    return null;
  }
}

/// Strength over the coming weeks.
abstract final class StrengthProjection {
  /// Typical weekly gain of the estimated 1RM by experience; an estimate for
  /// planning, not a guarantee (novices progress fastest).
  static double weeklyRate(ExperienceLevel level) => switch (level) {
    ExperienceLevel.beginner => 0.02,
    ExperienceLevel.intermediate => 0.0075,
    ExperienceLevel.advanced => 0.003,
  };

  /// From the user's own history when there is enough of it (3+ training
  /// days over 2+ weeks): the robust (Theil–Sen) slope of the 1RM per week,
  /// so one bad or unusually good day does not bend the trend. Otherwise
  /// null and the typical rate is used.
  static double? historySlopePerWeek(List<(DateTime, double)> points) =>
      historyTrend(points)?.slopePerWeek;

  /// The robust trend of the history in days since its first point, or null
  /// when there is not enough history (see [historySlopePerWeek]).
  static HistoryTrend? historyTrend(List<(DateTime, double)> points) {
    if (points.length < 3) return null;
    final first = points.first.$1;
    final span = points.last.$1.difference(first).inDays;
    if (span < 14) return null;
    final fit = RobustTrend.fit([
      for (final (d, v) in points) (d.difference(first).inDays.toDouble(), v),
    ]);
    return fit == null ? null : HistoryTrend(fit, lastDay: span.toDouble());
  }

  /// The estimated 1RM in [weeks] weeks.
  ///
  /// The range is the typical one (60 %–130 % of the expected gain) unless
  /// [history] can measure it: then it is the approximate 95 % prediction
  /// interval of the user's own trend (see [TrendFit.halfWidth]), which is
  /// narrow for steady logs and wide for scattered ones.
  static Estimate at({
    required double oneRepMaxKg,
    required int weeks,
    required ExperienceLevel level,
    double? slopePerWeek,
    double adherence = 1,
    HistoryTrend? history,
  }) {
    final perWeek = slopePerWeek != null && slopePerWeek > 0
        ? slopePerWeek
        : oneRepMaxKg * weeklyRate(level);
    final gain = perWeek * weeks * adherence;
    final value = oneRepMaxKg + gain;
    final half = history?.fit.halfWidth(history.lastDay + 7.0 * weeks);
    if (half != null && half > 0) {
      return Estimate(value, math.max(0, value - half), value + half);
    }
    return Estimate(value, oneRepMaxKg + gain * 0.6, oneRepMaxKg + gain * 1.3);
  }

  static int? weeksTo({
    required double oneRepMaxKg,
    required double target,
    required ExperienceLevel level,
    double? slopePerWeek,
    double adherence = 1,
  }) {
    if (oneRepMaxKg >= target) return 0;
    final perWeek =
        (slopePerWeek != null && slopePerWeek > 0
            ? slopePerWeek
            : oneRepMaxKg * weeklyRate(level)) *
        adherence;
    if (perWeek <= 0) return null;
    final weeks = ((target - oneRepMaxKg) / perWeek).ceil();
    return weeks > 156 ? null : weeks;
  }
}

/// A strength history and its robust trend line (x = days since the first
/// logged day).
class HistoryTrend {
  const HistoryTrend(this.fit, {required this.lastDay});

  final TrendFit fit;

  /// x of the newest point.
  final double lastDay;

  double get slopePerWeek => fit.slope * 7;
}

/// A straight line fitted to (x, y) points, with what is needed to say how
/// sure the line is.
class TrendFit {
  const TrendFit({
    required this.slope,
    required this.intercept,
    required this.n,
    required this.meanX,
    required this.sxx,
    required this.residualScale,
  });

  final double slope;
  final double intercept;

  /// Number of points.
  final int n;

  /// Mean of x and Σ(x − x̄)², for the interval's width.
  final double meanX;
  final double sxx;

  /// Robust standard deviation of the residuals: 1.4826 × MAD. The factor
  /// makes the MAD estimate σ when the noise is normal (Rousseeuw &
  /// Croux 1993); unlike the plain standard deviation, an outlier barely
  /// changes it.
  final double residualScale;

  double at(double x) => intercept + slope * x;

  /// Half the width of an approximate 95 % prediction interval at [x]:
  /// t(0.975, n − 2) · s · √(1 + 1/n + (x − x̄)² / Sxx), the textbook
  /// interval for a new observation of a linear regression, with the robust
  /// scale `s`. Null when it cannot be measured: fewer than 4 points (with
  /// 2 degrees of freedom or less the interval is uselessly wide) or no
  /// scatter at all.
  double? halfWidth(double x) {
    if (n < 4 || sxx == 0 || residualScale == 0) return null;
    final d = x - meanX;
    return studentT975(n - 2) *
        residualScale *
        math.sqrt(1 + 1 / n + d * d / sxx);
  }

  /// Two-sided 95 % quantile of Student's t for [df] degrees of freedom
  /// (standard table values; 1.96 is the normal limit).
  static double studentT975(int df) {
    if (df <= 0) return double.infinity;
    if (df > 30) return 1.96;
    // The nearest tabulated df at or below: slightly conservative (wider).
    var best = 1;
    for (final k in _t975.keys) {
      if (k <= df && k > best) best = k;
    }
    return _t975[best]!;
  }

  static const _t975 = {
    1: 12.706,
    2: 4.303,
    3: 3.182,
    4: 2.776,
    5: 2.571,
    6: 2.447,
    7: 2.365,
    8: 2.306,
    9: 2.262,
    10: 2.228,
    12: 2.179,
    15: 2.131,
    20: 2.086,
    30: 2.042,
  };
}

/// Robust trend: the Theil–Sen estimator (Theil 1950; Sen 1968). The slope
/// is the median of the slopes of every pair of points, so up to about
/// 29 % of the points can be wrong (a typo, a day after a bad night, water
/// weight) without moving it; least squares can be dragged by a single one.
/// Used for the weigh-ins and the 1RM history.
abstract final class RobustTrend {
  static double slope(List<(double, double)> points) => fit(points)?.slope ?? 0;

  /// Null when fewer than two different x values.
  static TrendFit? fit(List<(double, double)> points) {
    final slopes = <double>[];
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final dx = points[j].$1 - points[i].$1;
        if (dx != 0) slopes.add((points[j].$2 - points[i].$2) / dx);
      }
    }
    if (slopes.isEmpty) return null;
    final b = median(slopes);
    final a = median([for (final (x, y) in points) y - b * x]);
    final residuals = [for (final (x, y) in points) (y - (a + b * x)).abs()];
    final n = points.length;
    final meanX = points.fold(0.0, (s, p) => s + p.$1) / n;
    final sxx = points.fold(0.0, (s, p) => s + (p.$1 - meanX) * (p.$1 - meanX));
    return TrendFit(
      slope: b,
      intercept: a,
      n: n,
      meanX: meanX,
      sxx: sxx,
      residualScale: 1.4826 * median(residuals),
    );
  }

  static double median(List<double> values) {
    final v = [...values]..sort();
    final m = v.length ~/ 2;
    return v.length.isOdd ? v[m] : (v[m - 1] + v[m]) / 2;
  }
}

/// Least squares on (x, y) points. Kept for comparison in the tests: the
/// app uses [RobustTrend].
abstract final class LinearTrend {
  static double slope(List<(double, double)> points) {
    final n = points.length;
    if (n < 2) return 0;
    final mx = points.fold(0.0, (s, p) => s + p.$1) / n;
    final my = points.fold(0.0, (s, p) => s + p.$2) / n;
    var num = 0.0;
    var den = 0.0;
    for (final (x, y) in points) {
      num += (x - mx) * (y - my);
      den += (x - mx) * (x - mx);
    }
    return den == 0 ? 0 : num / den;
  }
}

/// The face a day gets in the calendar.
enum DayMood { none, happy, neutral, sad }

class DayOutcome {
  const DayOutcome(this.mood, {this.bonus = false, this.weightUp = false});

  final DayMood mood;

  /// Cardio done: a star on top of the face.
  final bool bonus;

  /// Lifted more on some exercise than the time before.
  final bool weightUp;

  /// Rules agreed with the user:
  /// * "I didn't go" → sad;
  /// * all exercises done, or more weight on any of them → happy;
  /// * some done → neutral; none done once the day is over → sad;
  /// * a cardio-only day: done → happy, missed → neutral;
  /// * cardio done adds a star.
  static DayOutcome of({
    required int plannedExercises,
    required int doneExercises,
    required bool cardioPlanned,
    required bool cardioDone,
    required bool skipped,
    required bool weightUp,
    required bool dayOver,
  }) {
    if (skipped) return const DayOutcome(DayMood.sad);
    final bonus = cardioDone;
    if (plannedExercises > 0) {
      if (doneExercises >= plannedExercises || weightUp) {
        return DayOutcome(DayMood.happy, bonus: bonus, weightUp: weightUp);
      }
      if (doneExercises > 0) {
        return DayOutcome(DayMood.neutral, bonus: bonus);
      }
      if (dayOver) return DayOutcome(DayMood.sad, bonus: bonus);
      return DayOutcome(DayMood.none, bonus: bonus);
    }
    if (cardioPlanned) {
      if (cardioDone) return const DayOutcome(DayMood.happy, bonus: true);
      return DayOutcome(dayOver ? DayMood.neutral : DayMood.none);
    }
    return DayOutcome(DayMood.none, bonus: bonus);
  }

  /// Share of the planned work done, for adherence: happy 1, neutral 0.5.
  double get credit => switch (mood) {
    DayMood.happy => 1,
    DayMood.neutral => 0.5,
    _ => 0,
  };
}

/// What the next session's weight should be (double progression; ACSM
/// 2009: add 2–10 % when the top of the rep range is reached).
abstract final class Progression {
  static double? nextWeight({
    required double? current,
    required double used,
    required int repsDone,
    required int repsMax,
    required double incrementKg,
    required LoadFeedback? feedback,
  }) {
    if (incrementKg <= 0) return current; // bodyweight
    double round(double kg) =>
        math.max(incrementKg, (kg / incrementKg).round() * incrementKg);
    return switch (feedback) {
      LoadFeedback.tooHeavy => round(used * 0.9),
      LoadFeedback.tooLight => round(used + 2 * incrementKg),
      _ when repsDone >= repsMax => round(used + incrementKg),
      _ => used,
    };
  }
}

/// How much of the plan was actually done.
abstract final class Adherence {
  /// Credit / planned over the given days, between 0 and 1; null when
  /// nothing was planned yet.
  static double? rate(Iterable<(bool planned, DayOutcome outcome)> days) {
    var planned = 0;
    var credit = 0.0;
    for (final (p, o) in days) {
      if (!p) continue;
      planned++;
      credit += o.credit;
    }
    return planned == 0 ? null : credit / planned;
  }

  /// Consecutive planned days, newest first, that were not sad.
  static int streak(Iterable<(bool planned, DayOutcome outcome)> newestFirst) {
    var n = 0;
    for (final (planned, o) in newestFirst) {
      if (!planned) continue;
      if (o.mood == DayMood.sad) break;
      if (o.mood == DayMood.none) continue; // today, not done yet
      n++;
    }
    return n;
  }
}
