import '../models/training_enums.dart';

/// The light test session a beginner does instead of typing lifts they have
/// never done. For each movement: warm up, pick a weight that feels light,
/// do [targetReps] controlled reps, and say how many more were left (reps in
/// reserve, RIR). The weight, reps and RIR give a safe first estimate of
/// strength without ever testing a maximum.
abstract final class CalibrationPlan {
  static const targetReps = 10;

  /// RIR the user should end each set with; 3 or more means "light".
  static const comfortableRir = 3;

  /// One dumbbell movement per basic pattern.
  static List<Movement> get movements => Movement.calibration;
}
