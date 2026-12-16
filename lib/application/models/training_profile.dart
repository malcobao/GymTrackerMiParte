import '../services/progress_calculator.dart';
import 'enums.dart';
import 'training_enums.dart';
import 'user_profile.dart' show dateOnly;

/// Work, sleep and everyday movement (table `lifestyle`, one row).
class Lifestyle {
  const Lifestyle({
    required this.workSchedule,
    required this.occupationActivity,
    required this.workHoursPerWeek,
    required this.sleepHours,
    required this.dailySteps,
  });

  factory Lifestyle.fromRow(Map<String, Object?> row) => Lifestyle(
    workSchedule: WorkSchedule.fromDb(row['work_schedule']! as String),
    occupationActivity: OccupationActivity.fromDb(
      row['occupation_activity']! as String,
    ),
    workHoursPerWeek: row['work_hours_per_week']! as int,
    sleepHours: (row['sleep_hours']! as num).toDouble(),
    dailySteps: row['daily_steps']! as int,
  );

  final WorkSchedule workSchedule;
  final OccupationActivity occupationActivity;
  final int workHoursPerWeek;

  /// Average hours slept per night.
  final double sleepHours;

  /// Average steps per day today, before any plan.
  final int dailySteps;

  Map<String, Object?> toRow(int profileId) => {
    'profile_id': profileId,
    'work_schedule': workSchedule.dbValue,
    'occupation_activity': occupationActivity.dbValue,
    'work_hours_per_week': workHoursPerWeek,
    'sleep_hours': sleepHours,
    'daily_steps': dailySteps,
  };
}

/// One weekday the user can train (table `training_availability`).
class AvailableDay {
  const AvailableDay(this.weekday, this.minutes);

  /// 1 = Monday … 7 = Sunday (like [DateTime.weekday]).
  final int weekday;

  /// Minutes available for a session that day.
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is AvailableDay &&
      other.weekday == weekday &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(weekday, minutes);
}

/// A current injury or pain (table `injuries`).
class Injury {
  const Injury({required this.bodyArea, required this.severity, this.notes});

  factory Injury.fromRow(Map<String, Object?> row) => Injury(
    bodyArea: BodyArea.fromDb(row['body_area']! as String),
    severity: InjurySeverity.fromDb(row['severity']! as String),
    notes: row['notes'] as String?,
  );

  final BodyArea bodyArea;
  final InjurySeverity severity;
  final String? notes;

  Map<String, Object?> toRow(int profileId) => {
    'profile_id': profileId,
    'body_area': bodyArea.dbValue,
    'severity': severity.dbValue,
    'notes': switch (notes?.trim()) {
      null || '' => null,
      final text => text,
    },
  };
}

/// The best known working set for one movement (table `strength_baselines`).
class StrengthBaseline {
  const StrengthBaseline({
    required this.movement,
    required this.weightKg,
    required this.reps,
    required this.source,
    this.rir,
    this.feedback,
  });

  factory StrengthBaseline.fromRow(Map<String, Object?> row) =>
      StrengthBaseline(
        movement: Movement.fromDb(row['movement_code']! as String),
        weightKg: (row['weight_kg']! as num).toDouble(),
        reps: row['reps']! as int,
        rir: row['rir'] as int?,
        source: BaselineSource.fromDb(row['source']! as String),
        feedback: LoadFeedback.fromDb(row['feedback'] as String?),
      );

  final Movement movement;
  final double weightKg;
  final int reps;

  /// Reps in reserve, when known (calibration): how many more reps the user
  /// could have done.
  final int? rir;
  final BaselineSource source;
  final LoadFeedback? feedback;

  /// Epley estimate of the one-repetition maximum. Reps in reserve count as
  /// reps the user could have done, so a set left far from failure is not
  /// under-estimated. Calculated, never stored.
  double get estimatedOneRepMaxKg =>
      ProgressCalculator.estimatedOneRepMax(weightKg, reps + (rir ?? 0));

  Map<String, Object?> toRow(int profileId) => {
    'profile_id': profileId,
    'movement_code': movement.dbValue,
    'weight_kg': weightKg,
    'reps': reps,
    'rir': rir,
    'source': source.dbValue,
    'feedback': feedback?.dbValue,
  };
}

enum CalibrationStatus {
  planned('planned'),
  completed('completed');

  const CalibrationStatus(this.dbValue);
  final String dbValue;

  static CalibrationStatus fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// One measured set of a calibration session (table `calibration_sets`).
class CalibrationSet {
  const CalibrationSet({
    required this.movement,
    required this.weightKg,
    required this.reps,
    required this.rir,
  });

  factory CalibrationSet.fromRow(Map<String, Object?> row) => CalibrationSet(
    movement: Movement.fromDb(row['movement_code']! as String),
    weightKg: (row['weight_kg']! as num).toDouble(),
    reps: row['reps']! as int,
    rir: row['rir']! as int,
  );

  final Movement movement;
  final double weightKg;
  final int reps;

  /// Reps in reserve, 0–5 (5 means "5 or more").
  final int rir;

  Map<String, Object?> toRow(int sessionId) => {
    'session_id': sessionId,
    'movement_code': movement.dbValue,
    'weight_kg': weightKg,
    'reps': reps,
    'rir': rir,
  };
}

/// A beginner's light test session (table `calibration_sessions`).
class CalibrationSession {
  const CalibrationSession({
    required this.id,
    required this.status,
    this.completedOn,
    this.sets = const [],
  });

  final int id;
  final CalibrationStatus status;
  final DateTime? completedOn;
  final List<CalibrationSet> sets;

  bool get isPlanned => status == CalibrationStatus.planned;

  String? get completedOnText =>
      completedOn == null ? null : dateOnly(completedOn!);
}

/// Everything the AI features know about the user beyond the basic profile
/// (name, age, sex, height, weight, experience and goal live in `profile`).
///
/// Extension point: the goals onboarding and the classification step add
/// their own fields and tables next to these, without changing them.
class TrainingProfile {
  const TrainingProfile({
    this.lifestyle,
    this.availability = const [],
    this.injuries = const [],
    this.activities = const {},
    this.baselines = const [],
    this.calibration,
  });

  /// Null until the user completes the questionnaire once. The questionnaire
  /// saves everything in one transaction, so a lifestyle row means every
  /// answer below is final (an empty injury list means "no injuries").
  final Lifestyle? lifestyle;
  final List<AvailableDay> availability;
  final List<Injury> injuries;
  final Set<ActivityType> activities;
  final List<StrengthBaseline> baselines;

  /// The latest calibration session (planned or completed), if any.
  final CalibrationSession? calibration;

  bool get isAnswered => lifestyle != null;

  int get daysPerWeek => availability.length;

  int get minutesPerWeek => availability.fold(0, (sum, d) => sum + d.minutes);

  /// Ready for classification and prediction: answered, with at least one
  /// training day and some measure of strength (typed lifts, or a planned or
  /// finished calibration session).
  bool get isComplete =>
      isAnswered &&
      availability.isNotEmpty &&
      (baselines.isNotEmpty || calibration != null);

  /// A beginner planned a calibration but has not recorded it yet.
  bool get calibrationPending => calibration?.isPlanned ?? false;

  StrengthBaseline? baselineFor(Movement movement) {
    for (final b in baselines) {
      if (b.movement == movement) return b;
    }
    return null;
  }
}

/// What the questionnaire saves in one go.
class TrainingProfileDraft {
  const TrainingProfileDraft({
    required this.experienceLevel,
    required this.lifestyle,
    required this.availability,
    required this.injuries,
    required this.activities,
    required this.reportedLifts,
    required this.planCalibration,
  });

  /// Stored in `profile`; asked again here because the strength questions
  /// depend on it.
  final ExperienceLevel experienceLevel;
  final Lifestyle lifestyle;
  final List<AvailableDay> availability;
  final List<Injury> injuries;
  final Set<ActivityType> activities;

  /// Lifts typed by intermediate / advanced users ([BaselineSource.reported]).
  /// They replace the previous typed lifts; measured ones are kept.
  final List<StrengthBaseline> reportedLifts;

  /// Plan a calibration session (beginners) if none is pending.
  final bool planCalibration;
}
