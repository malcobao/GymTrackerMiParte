import '../models/enums.dart';
import '../models/training_enums.dart';

/// What a slot of a session trains. The generator fills each slot with the
/// first suitable exercise of the catalog.
enum Slot {
  squat,
  hinge,
  lunge,
  kneeFlexion,
  kneeExtension,
  calves,
  horizontalPush,
  inclinePush,
  verticalPush,
  lateralRaise,
  triceps,
  horizontalPull,
  verticalPull,
  rearDelt,
  biceps,
  core,
}

enum Equipment { barbell, dumbbell, machine, cable, bodyweight }

enum ExerciseKind { compound, accessory }

/// "This exercise's 1RM is roughly [ratio] × the 1RM of [movement]".
/// Used to give a medium-low starting weight from the user's baselines; the
/// user then corrects it with "too light / too heavy". The ratios are
/// deliberately conservative starting points, not validated constants.
class LoadReference {
  const LoadReference(this.movement, this.ratio);
  final Movement movement;
  final double ratio;
}

/// Mirrors the `exercise_catalog` lookup table and its child tables
/// `exercise_load_references` and `exercise_contraindications`.
enum CatalogExercise {
  backSquat(
    'back_squat',
    Slot.squat,
    MuscleGroup.legs,
    Equipment.barbell,
    ExerciseKind.compound,
    [LoadReference(Movement.squat, 1)],
    2.5,
    {BodyArea.knee, BodyArea.lowerBack},
    'Back squat',
    'Sentadilla con barra',
  ),
  gobletSquat(
    'goblet_squat',
    Slot.squat,
    MuscleGroup.legs,
    Equipment.dumbbell,
    ExerciseKind.compound,
    [
      LoadReference(Movement.gobletSquat, 1),
      LoadReference(Movement.squat, 0.3),
    ],
    2,
    {BodyArea.knee},
    'Goblet squat',
    'Sentadilla goblet',
  ),
  legPress(
    'leg_press',
    Slot.squat,
    MuscleGroup.legs,
    Equipment.machine,
    ExerciseKind.compound,
    [
      LoadReference(Movement.squat, 1.3),
      LoadReference(Movement.gobletSquat, 3),
    ],
    5,
    {BodyArea.knee},
    'Leg press',
    'Prensa de piernas',
  ),
  deadlift(
    'deadlift',
    Slot.hinge,
    MuscleGroup.back,
    Equipment.barbell,
    ExerciseKind.compound,
    [LoadReference(Movement.deadlift, 1)],
    2.5,
    {BodyArea.lowerBack},
    'Deadlift',
    'Peso muerto',
  ),
  romanianDeadlift(
    'romanian_deadlift',
    Slot.hinge,
    MuscleGroup.legs,
    Equipment.barbell,
    ExerciseKind.accessory,
    [LoadReference(Movement.deadlift, 0.6)],
    2.5,
    {BodyArea.lowerBack},
    'Romanian deadlift',
    'Peso muerto rumano',
  ),
  dumbbellRdl(
    'dumbbell_rdl',
    Slot.hinge,
    MuscleGroup.legs,
    Equipment.dumbbell,
    ExerciseKind.compound,
    [
      LoadReference(Movement.dumbbellRomanianDeadlift, 1),
      LoadReference(Movement.deadlift, 0.25),
    ],
    2,
    {BodyArea.lowerBack},
    'Dumbbell Romanian deadlift',
    'Peso muerto rumano con mancuernas',
  ),
  hipThrust(
    'hip_thrust',
    Slot.hinge,
    MuscleGroup.glutes,
    Equipment.barbell,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.deadlift, 0.7),
      LoadReference(Movement.dumbbellRomanianDeadlift, 2),
    ],
    2.5,
    {BodyArea.hip},
    'Hip thrust',
    'Hip thrust',
  ),
  splitSquat(
    'split_squat',
    Slot.lunge,
    MuscleGroup.legs,
    Equipment.dumbbell,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.squat, 0.15),
      LoadReference(Movement.gobletSquat, 0.5),
    ],
    1,
    {BodyArea.knee},
    'Bulgarian split squat',
    'Sentadilla búlgara',
  ),
  legCurl(
    'leg_curl',
    Slot.kneeFlexion,
    MuscleGroup.legs,
    Equipment.machine,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.deadlift, 0.25),
      LoadReference(Movement.dumbbellRomanianDeadlift, 1),
    ],
    2.5,
    {BodyArea.knee},
    'Leg curl',
    'Curl femoral',
  ),
  legExtension(
    'leg_extension',
    Slot.kneeExtension,
    MuscleGroup.legs,
    Equipment.machine,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.squat, 0.3),
      LoadReference(Movement.gobletSquat, 1),
    ],
    2.5,
    {BodyArea.knee},
    'Leg extension',
    'Extensión de cuádriceps',
  ),
  calfRaise(
    'calf_raise',
    Slot.calves,
    MuscleGroup.legs,
    Equipment.machine,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.squat, 0.5),
      LoadReference(Movement.gobletSquat, 1.5),
    ],
    5,
    {BodyArea.ankle},
    'Calf raise',
    'Elevación de talones',
  ),
  benchPress(
    'bench_press',
    Slot.horizontalPush,
    MuscleGroup.chest,
    Equipment.barbell,
    ExerciseKind.compound,
    [LoadReference(Movement.benchPress, 1)],
    2.5,
    {BodyArea.shoulder, BodyArea.elbow, BodyArea.wrist},
    'Bench press',
    'Press de banca',
  ),
  dumbbellBenchPress(
    'dumbbell_bench_press',
    Slot.horizontalPush,
    MuscleGroup.chest,
    Equipment.dumbbell,
    ExerciseKind.compound,
    [
      LoadReference(Movement.dumbbellBenchPress, 1),
      LoadReference(Movement.benchPress, 0.35),
    ],
    2,
    {BodyArea.shoulder, BodyArea.wrist},
    'Dumbbell bench press',
    'Press de banca con mancuernas',
  ),
  pushUp(
    'push_up',
    Slot.horizontalPush,
    MuscleGroup.chest,
    Equipment.bodyweight,
    ExerciseKind.accessory,
    [],
    0,
    {BodyArea.shoulder, BodyArea.wrist},
    'Push-up',
    'Flexiones de brazos',
  ),
  inclineDumbbellPress(
    'incline_dumbbell_press',
    Slot.inclinePush,
    MuscleGroup.chest,
    Equipment.dumbbell,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.benchPress, 0.3),
      LoadReference(Movement.dumbbellBenchPress, 0.8),
    ],
    2,
    {BodyArea.shoulder},
    'Incline dumbbell press',
    'Press inclinado con mancuernas',
  ),
  overheadPress(
    'overhead_press',
    Slot.verticalPush,
    MuscleGroup.shoulders,
    Equipment.barbell,
    ExerciseKind.compound,
    [LoadReference(Movement.overheadPress, 1)],
    2.5,
    {BodyArea.shoulder, BodyArea.lowerBack},
    'Overhead press',
    'Press militar',
  ),
  dumbbellShoulderPress(
    'dumbbell_shoulder_press',
    Slot.verticalPush,
    MuscleGroup.shoulders,
    Equipment.dumbbell,
    ExerciseKind.compound,
    [
      LoadReference(Movement.dumbbellShoulderPress, 1),
      LoadReference(Movement.overheadPress, 0.35),
    ],
    2,
    {BodyArea.shoulder},
    'Dumbbell shoulder press',
    'Press de hombros con mancuernas',
  ),
  lateralRaise(
    'lateral_raise',
    Slot.lateralRaise,
    MuscleGroup.shoulders,
    Equipment.dumbbell,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.overheadPress, 0.15),
      LoadReference(Movement.dumbbellShoulderPress, 0.4),
    ],
    1,
    {BodyArea.shoulder},
    'Lateral raise',
    'Elevaciones laterales',
  ),
  tricepsPushdown(
    'triceps_pushdown',
    Slot.triceps,
    MuscleGroup.triceps,
    Equipment.cable,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.benchPress, 0.3),
      LoadReference(Movement.dumbbellBenchPress, 0.9),
    ],
    2.5,
    {BodyArea.elbow},
    'Triceps pushdown',
    'Extensión de tríceps en polea',
  ),
  barbellRow(
    'barbell_row',
    Slot.horizontalPull,
    MuscleGroup.back,
    Equipment.barbell,
    ExerciseKind.compound,
    [LoadReference(Movement.barbellRow, 1)],
    2.5,
    {BodyArea.lowerBack},
    'Barbell row',
    'Remo con barra',
  ),
  dumbbellRow(
    'dumbbell_row',
    Slot.horizontalPull,
    MuscleGroup.back,
    Equipment.dumbbell,
    ExerciseKind.compound,
    [
      LoadReference(Movement.dumbbellRow, 1),
      LoadReference(Movement.barbellRow, 0.4),
    ],
    2,
    {},
    'One-arm dumbbell row',
    'Remo con mancuerna a una mano',
  ),
  seatedCableRow(
    'seated_cable_row',
    Slot.horizontalPull,
    MuscleGroup.back,
    Equipment.cable,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.barbellRow, 0.8),
      LoadReference(Movement.dumbbellRow, 1.6),
    ],
    2.5,
    {},
    'Seated cable row',
    'Remo sentado en polea',
  ),
  latPulldown(
    'lat_pulldown',
    Slot.verticalPull,
    MuscleGroup.back,
    Equipment.cable,
    ExerciseKind.compound,
    [
      LoadReference(Movement.barbellRow, 0.8),
      LoadReference(Movement.dumbbellRow, 1.6),
    ],
    2.5,
    {BodyArea.shoulder, BodyArea.elbow},
    'Lat pulldown',
    'Jalón al pecho',
  ),
  facePull(
    'face_pull',
    Slot.rearDelt,
    MuscleGroup.shoulders,
    Equipment.cable,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.barbellRow, 0.3),
      LoadReference(Movement.dumbbellRow, 0.6),
    ],
    2.5,
    {},
    'Face pull',
    'Face pull',
  ),
  bicepsCurl(
    'biceps_curl',
    Slot.biceps,
    MuscleGroup.biceps,
    Equipment.dumbbell,
    ExerciseKind.accessory,
    [
      LoadReference(Movement.barbellRow, 0.15),
      LoadReference(Movement.dumbbellRow, 0.45),
    ],
    1,
    {BodyArea.elbow, BodyArea.wrist},
    'Dumbbell biceps curl',
    'Curl de bíceps con mancuernas',
  ),
  deadBug(
    'dead_bug',
    Slot.core,
    MuscleGroup.core,
    Equipment.bodyweight,
    ExerciseKind.accessory,
    [],
    0,
    {},
    'Dead bug',
    'Dead bug (bicho muerto)',
  );

  const CatalogExercise(
    this.dbValue,
    this.slot,
    this.muscleGroup,
    this.equipment,
    this.kind,
    this.loadReferences,
    this.incrementKg,
    this.contraindications,
    this.nameEn,
    this.nameEs,
  );

  final String dbValue;
  final Slot slot;
  final MuscleGroup muscleGroup;
  final Equipment equipment;
  final ExerciseKind kind;

  /// Tried in order; the first one the user has a baseline for is used.
  final List<LoadReference> loadReferences;

  /// Smallest weight step (0 for bodyweight exercises).
  final double incrementKg;

  /// Body areas this exercise loads; avoided or replaced when injured.
  final Set<BodyArea> contraindications;
  final String nameEn;
  final String nameEs;

  bool get isBodyweight => equipment == Equipment.bodyweight;

  /// Per dumbbell, as people load them.
  bool get perDumbbell =>
      equipment == Equipment.dumbbell && this != CatalogExercise.gobletSquat;

  String name({required bool spanish}) => spanish ? nameEs : nameEn;

  static CatalogExercise fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);

  /// Exercises for each slot, best first. Beginners get dumbbell and machine
  /// variants, which are easier to learn and to load lightly.
  static List<CatalogExercise> candidates(
    Slot slot, {
    required bool beginner,
  }) => switch (slot) {
    Slot.squat =>
      beginner ? [gobletSquat, legPress] : [backSquat, legPress, gobletSquat],
    Slot.hinge =>
      beginner
          ? [dumbbellRdl, hipThrust]
          : [deadlift, romanianDeadlift, hipThrust, dumbbellRdl],
    Slot.lunge => [splitSquat],
    Slot.kneeFlexion => [legCurl],
    Slot.kneeExtension => [legExtension],
    Slot.calves => [calfRaise],
    Slot.horizontalPush =>
      beginner
          ? [dumbbellBenchPress, pushUp]
          : [benchPress, dumbbellBenchPress, pushUp],
    Slot.inclinePush => [inclineDumbbellPress, pushUp],
    Slot.verticalPush =>
      beginner
          ? [dumbbellShoulderPress]
          : [overheadPress, dumbbellShoulderPress],
    Slot.lateralRaise => [lateralRaise],
    Slot.triceps => [tricepsPushdown],
    Slot.horizontalPull =>
      beginner
          ? [dumbbellRow, seatedCableRow]
          : [barbellRow, seatedCableRow, dumbbellRow],
    Slot.verticalPull => [latPulldown],
    Slot.rearDelt => [facePull],
    Slot.biceps => [bicepsCurl],
    Slot.core => [deadBug],
  };
}
