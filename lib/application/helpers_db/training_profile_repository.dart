import '../models/training_enums.dart';
import '../models/training_profile.dart';
import '../models/result.dart';

/// The user data the AI features need (database version 2): lifestyle,
/// availability, injuries, preferred activities, strength baselines and
/// calibration sessions. The basic profile stays in [ProfileRepository].
abstract class TrainingProfileRepository {
  /// Read every table at once. Before the questionnaire, an empty
  /// [TrainingProfile] (not answered).
  Future<Result<TrainingProfile>> getTrainingProfile();

  /// Saves the whole questionnaire in one transaction (create or update),
  /// including the experience level in `profile`.
  Future<Result<TrainingProfile>> saveTrainingProfile(
    TrainingProfileDraft draft,
  );

  /// Records the results of the planned calibration session, marks it
  /// completed on [day] and stores each result as a strength baseline.
  Future<Result<TrainingProfile>> completeCalibration(
    int sessionId,
    List<CalibrationSet> sets, {
    required DateTime day,
  });

  /// "Too light / OK / too heavy" for a baseline (used by the routine
  /// generator to adjust the next suggestion).
  Future<Result<void>> setFeedback(Movement movement, LoadFeedback? feedback);
}
