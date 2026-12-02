import '../models/enums.dart';
import '../models/training_enums.dart';
import '../models/user_profile.dart' show dayOf;
import 'contracts.dart';
import 'exercise_catalog.dart';
import 'plan.dart';

/// A prescription as saved (table `plan_exercises`).
class StoredPrescription {
  const StoredPrescription({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.exercise,
    required this.position,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSeconds,
    this.targetWeightKg,
    this.caution,
  });

  factory StoredPrescription.fromRow(Map<String, Object?> row) =>
      StoredPrescription(
        id: row['id']! as int,
        exerciseId: row['exercise_id']! as int,
        exerciseName: row['exercise_name']! as String,
        exercise: CatalogExercise.fromDb(row['catalog_code']! as String),
        position: row['position']! as int,
        sets: row['sets']! as int,
        repsMin: row['reps_min']! as int,
        repsMax: row['reps_max']! as int,
        restSeconds: row['rest_seconds']! as int,
        targetWeightKg: (row['target_weight_kg'] as num?)?.toDouble(),
        caution: switch (row['caution_area']) {
          final String a => BodyArea.fromDb(a),
          _ => null,
        },
      );

  final int id;

  /// The row in `exercises` (inside the plan's routine).
  final int exerciseId;
  final String exerciseName;
  final CatalogExercise exercise;
  final int position;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSeconds;

  /// Next session's weight: 0 bodyweight, null "start light".
  final double? targetWeightKg;
  final BodyArea? caution;
}

/// A day of a saved plan (table `plan_days`).
class StoredDay {
  const StoredDay({
    required this.id,
    required this.weekday,
    required this.isStrength,
    this.type,
    this.routineId,
    this.activity,
    this.minutes,
    this.exercises = const [],
  });

  final int id;
  final int weekday;
  final bool isStrength;
  final DayType? type;
  final int? routineId;
  final ActivityType? activity;
  final int? minutes;
  final List<StoredPrescription> exercises;
}

/// A saved plan (table `training_plans`) with its days.
class StoredPlan {
  const StoredPlan({
    required this.id,
    required this.goal,
    required this.split,
    required this.classification,
    required this.dailyStepsTarget,
    required this.bmrKcal,
    required this.maintenanceKcal,
    required this.targetKcal,
    required this.proteinGrams,
    required this.startWeightKg,
    required this.startsOn,
    required this.days,
    this.targetWeightKg,
    this.archivedOn,
    this.reasons = const [],
  });

  final int id;
  final Goal goal;
  final TrainingSplit split;
  final UserClassification classification;
  final int dailyStepsTarget;
  final double bmrKcal;
  final double maintenanceKcal;
  final double targetKcal;
  final int proteinGrams;
  final double startWeightKg;
  final double? targetWeightKg;
  final DateTime startsOn;
  final DateTime? archivedOn;
  final List<StoredDay> days;
  final List<PlanReason> reasons;

  bool get isActive => archivedOn == null;

  /// The plan applied on [day] (from its start until it was replaced).
  bool appliesOn(DateTime day) {
    final d = dayOf(day);
    return !d.isBefore(startsOn) &&
        (archivedOn == null || d.isBefore(archivedOn!));
  }

  StoredDay? strengthOn(int weekday) {
    for (final d in days) {
      if (d.isStrength && d.weekday == weekday) return d;
    }
    return null;
  }

  StoredDay? cardioOn(int weekday) {
    for (final d in days) {
      if (!d.isStrength && d.weekday == weekday) return d;
    }
    return null;
  }

  int get strengthDaysPerWeek => days.where((d) => d.isStrength).length;

  /// 0 for the first session of its type in the week, 1 for the second…
  /// (the letter in "Upper A", "Upper B").
  int variantOf(StoredDay day) => days
      .where(
        (d) => d.isStrength && d.type == day.type && d.weekday < day.weekday,
      )
      .length;

  List<StoredDay> get cardioDays => days.where((d) => !d.isStrength).toList();

  int get weeklyCardioMinutes =>
      cardioDays.fold(0, (s, d) => s + (d.minutes ?? 0));
}

/// A ticked item of a day's checklist (table `checkin_items`).
class ItemLog {
  const ItemLog({
    required this.id,
    this.planExerciseId,
    this.planDayId,
    this.setsDone,
    this.reps,
    this.weightKg,
    this.feedback,
    this.weightUp = false,
  });

  factory ItemLog.fromRow(Map<String, Object?> row) => ItemLog(
    id: row['id']! as int,
    planExerciseId: row['plan_exercise_id'] as int?,
    planDayId: row['plan_day_id'] as int?,
    setsDone: row['sets_done'] as int?,
    reps: row['reps'] as int?,
    weightKg: (row['weight_kg'] as num?)?.toDouble(),
    feedback: LoadFeedback.fromDb(row['feedback'] as String?),
    weightUp: row['weight_up'] == 1,
  );

  final int id;
  final int? planExerciseId;

  /// Set for a cardio item.
  final int? planDayId;
  final int? setsDone;
  final int? reps;
  final double? weightKg;
  final LoadFeedback? feedback;
  final bool weightUp;
}

/// Everything recorded for one day (table `daily_checkins` + items).
class DayLog {
  const DayLog({
    required this.day,
    this.skipped = false,
    this.stepsDone = false,
    this.items = const [],
  });

  final DateTime day;
  final bool skipped;
  final bool stepsDone;
  final List<ItemLog> items;

  ItemLog? exerciseItem(int planExerciseId) {
    for (final i in items) {
      if (i.planExerciseId == planExerciseId) return i;
    }
    return null;
  }

  bool cardioDone(int planDayId) => items.any((i) => i.planDayId == planDayId);

  bool get anyWeightUp => items.any((i) => i.weightUp);
}
