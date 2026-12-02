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
  /// days over 2+ weeks): least-squares slope of the 1RM per week. Otherwise
  /// null and the typical rate is used.
  static double? historySlopePerWeek(List<(DateTime, double)> points) {
    if (points.length < 3) return null;
    final first = points.first.$1;
    final span = points.last.$1.difference(first).inDays;
    if (span < 14) return null;
    return LinearTrend.slope([
          for (final (d, v) in points)
            (d.difference(first).inDays.toDouble(), v),
        ]) *
        7;
  }

  static Estimate at({
    required double oneRepMaxKg,
    required int weeks,
    required ExperienceLevel level,
    double? slopePerWeek,
    double adherence = 1,
  }) {
    final perWeek = slopePerWeek != null && slopePerWeek > 0
        ? slopePerWeek
        : oneRepMaxKg * weeklyRate(level);
    final gain = perWeek * weeks * adherence;
    return Estimate(
      oneRepMaxKg + gain,
      oneRepMaxKg + gain * 0.6,
      oneRepMaxKg + gain * 1.3,
    );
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

/// Least squares on (x, y) points.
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
