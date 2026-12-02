import '../../domain/coach/plan.dart';
import '../../domain/coach/stored_plan.dart';
import '../../domain/models/training_enums.dart';
import '../../utils/result.dart';

/// The coach's data: generated plans, the daily checklist and body weight.
abstract class CoachRepository {
  /// The plan in use, or `Ok(null)` before the first one.
  Future<Result<StoredPlan?>> activePlan();

  /// Every plan, newest first (the calendar needs the old ones too).
  Future<Result<List<StoredPlan>>> allPlans();

  /// Saves [plan] as the active one in one transaction: archives the
  /// previous plan and its routines, and creates one routine per strength
  /// day (named in Spanish when [spanish]) so the existing workout,
  /// statistics and reports screens work with the plan.
  Future<Result<StoredPlan>> savePlan(
    GeneratedPlan plan, {
    required bool spanish,
    required DateTime today,
    double? targetWeightKg,
  });

  Future<Result<DayLog>> dayLog(DateTime day);

  /// Logs from [from] to [to], both included, oldest first. Days without a
  /// check-in are left out.
  Future<Result<List<DayLog>>> logsBetween(DateTime from, DateTime to);

  /// Ticks an exercise: logs its sets in `workout_sets`, remembers the
  /// feedback and moves the next target weight (progression). Ticking it
  /// again replaces the previous entry.
  Future<Result<void>> completeExercise(
    DateTime day,
    StoredPrescription prescription, {
    required double weightKg,
    required int reps,
    required int sets,
    LoadFeedback? feedback,
  });

  /// Unticks an exercise: deletes its logged sets and restores the target.
  Future<Result<void>> undoExercise(DateTime day, int planExerciseId);

  Future<Result<void>> setCardioDone(DateTime day, int planDayId, bool done);

  Future<Result<void>> setStepsDone(DateTime day, bool done);

  /// "I didn't go today". Marking a day skipped removes what was ticked.
  Future<Result<void>> setSkipped(DateTime day, bool skipped);

  /// Saves the body weight of [day]; when it is the latest entry, it also
  /// becomes the profile's current weight.
  Future<Result<void>> logBodyWeight(DateTime day, double weightKg);

  /// Body weight entries, oldest first.
  Future<Result<List<(DateTime, double)>>> bodyWeights();

  /// Best estimated 1RM per training day for one exercise, oldest first.
  Future<Result<List<(DateTime, double)>>> oneRepMaxHistory(int exerciseId);
}
