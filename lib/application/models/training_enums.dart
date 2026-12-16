/// Enumerations of the user data collected for the AI features (database
/// version 2). Like `enums.dart`, each value knows the exact text stored in
/// the database; display labels are translated in `application/presentation/labels.dart`.
library;

/// When the user works. Night and rotating shifts affect recovery and the
/// times a plan can use.
enum WorkSchedule {
  day('day'),
  night('night'),
  rotating('rotating'),
  flexible('flexible'),
  none('none');

  const WorkSchedule(this.dbValue);
  final String dbValue;

  static WorkSchedule fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// How physically demanding the user's job (or main daily activity) is.
enum OccupationActivity {
  sedentary('sedentary'),
  standing('standing'),
  physical('physical');

  const OccupationActivity(this.dbValue);
  final String dbValue;

  static OccupationActivity fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

enum BodyArea {
  neck('neck'),
  shoulder('shoulder'),
  elbow('elbow'),
  wrist('wrist'),
  upperBack('upper_back'),
  lowerBack('lower_back'),
  hip('hip'),
  knee('knee'),
  ankle('ankle'),
  other('other');

  const BodyArea(this.dbValue);
  final String dbValue;

  static BodyArea fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

enum InjurySeverity {
  mild('mild'),
  moderate('moderate'),
  severe('severe');

  const InjurySeverity(this.dbValue);
  final String dbValue;

  static InjurySeverity fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

enum ActivityKind { cardio, sport }

/// Mirrors the `activity_types` lookup table (code, kind, approximate MET).
enum ActivityType {
  walking('walking', ActivityKind.cardio, 3.5),
  running('running', ActivityKind.cardio, 9.8),
  cycling('cycling', ActivityKind.cardio, 7.5),
  swimming('swimming', ActivityKind.cardio, 7.0),
  rowing('rowing', ActivityKind.cardio, 7.0),
  elliptical('elliptical', ActivityKind.cardio, 5.0),
  jumpRope('jump_rope', ActivityKind.cardio, 11.0),
  hiking('hiking', ActivityKind.cardio, 6.0),
  football('football', ActivityKind.sport, 7.0),
  basketball('basketball', ActivityKind.sport, 6.5),
  volleyball('volleyball', ActivityKind.sport, 4.0),
  tennis('tennis', ActivityKind.sport, 7.3),
  martialArts('martial_arts', ActivityKind.sport, 10.3),
  dancing('dancing', ActivityKind.sport, 5.0),
  yoga('yoga', ActivityKind.sport, 2.5);

  const ActivityType(this.dbValue, this.kind, this.met);
  final String dbValue;
  final ActivityKind kind;

  /// Approximate metabolic equivalent (energy cost relative to resting).
  final double met;

  static ActivityType fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// The five basic movement patterns a strength baseline covers.
enum MovementPattern {
  squat,
  horizontalPush,
  hinge,
  verticalPush,
  horizontalPull,
}

enum MovementKind { compound, calibration }

/// Mirrors the `movements` lookup table. Intermediate and advanced users type
/// their barbell lifts; beginners measure the lighter dumbbell movement of the
/// same pattern in a calibration session.
enum Movement {
  squat('squat', MovementKind.compound, MovementPattern.squat),
  benchPress(
    'bench_press',
    MovementKind.compound,
    MovementPattern.horizontalPush,
  ),
  deadlift('deadlift', MovementKind.compound, MovementPattern.hinge),
  overheadPress(
    'overhead_press',
    MovementKind.compound,
    MovementPattern.verticalPush,
  ),
  barbellRow(
    'barbell_row',
    MovementKind.compound,
    MovementPattern.horizontalPull,
  ),
  gobletSquat('goblet_squat', MovementKind.calibration, MovementPattern.squat),
  dumbbellBenchPress(
    'dumbbell_bench_press',
    MovementKind.calibration,
    MovementPattern.horizontalPush,
  ),
  dumbbellRomanianDeadlift(
    'dumbbell_romanian_deadlift',
    MovementKind.calibration,
    MovementPattern.hinge,
  ),
  dumbbellShoulderPress(
    'dumbbell_shoulder_press',
    MovementKind.calibration,
    MovementPattern.verticalPush,
  ),
  dumbbellRow(
    'dumbbell_row',
    MovementKind.calibration,
    MovementPattern.horizontalPull,
  );

  const Movement(this.dbValue, this.kind, this.pattern);
  final String dbValue;
  final MovementKind kind;
  final MovementPattern pattern;

  static Movement fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);

  static List<Movement> get compounds =>
      values.where((m) => m.kind == MovementKind.compound).toList();

  static List<Movement> get calibration =>
      values.where((m) => m.kind == MovementKind.calibration).toList();
}

enum BaselineSource {
  reported('reported'),
  calibration('calibration'),
  estimated('estimated');

  const BaselineSource(this.dbValue);
  final String dbValue;

  static BaselineSource fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// What the user says about a suggested weight after using it.
enum LoadFeedback {
  tooLight('too_light'),
  ok('ok'),
  tooHeavy('too_heavy');

  const LoadFeedback(this.dbValue);
  final String dbValue;

  static LoadFeedback? fromDb(String? value) =>
      value == null ? null : values.firstWhere((v) => v.dbValue == value);
}
