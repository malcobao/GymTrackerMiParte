import 'enums.dart';
import 'training_enums.dart';
import '../services/contracts.dart';
import '../services/energy_model.dart';
import '../services/exercise_catalog.dart';

/// How the week is organised.
enum TrainingSplit {
  fullBody('full_body'),
  upperLower('upper_lower'),
  pushPullLegs('push_pull_legs'),
  pplUpperLower('ppl_upper_lower');

  const TrainingSplit(this.dbValue);
  final String dbValue;

  static TrainingSplit fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// The kind of strength session.
enum DayType {
  fullBodyA('full_body_a'),
  fullBodyB('full_body_b'),
  upper('upper'),
  lower('lower'),
  push('push'),
  pull('pull'),
  legs('legs');

  const DayType(this.dbValue);
  final String dbValue;

  static DayType fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

/// One exercise of a session: sets × reps at a weight.
class Prescription {
  const Prescription({
    required this.exercise,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSeconds,
    this.weightKg,
    this.caution,
  });

  final CatalogExercise exercise;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSeconds;

  /// Starting weight; 0 = bodyweight; null = "start light and tell us"
  /// (no baseline to estimate from, e.g. a beginner before calibrating).
  final double? weightKg;

  /// An injured area this exercise loads (mild injury): shown as a warning.
  final BodyArea? caution;

  /// Rough minutes the exercise takes (sets × (45 s + rest) + 1 min setup).
  double get minutes => sets * (45 + restSeconds) / 60 + 1;
}

class PlannedDay {
  const PlannedDay({
    required this.weekday,
    required this.type,
    required this.variant,
    required this.exercises,
  });

  /// 1 = Monday … 7 = Sunday.
  final int weekday;
  final DayType type;

  /// 0 for the first session of its type in the week, 1 for the second…
  final int variant;
  final List<Prescription> exercises;

  /// "A", "B"… for repeated session types.
  String get letter => String.fromCharCode(65 + variant);
}

class PlannedCardio {
  const PlannedCardio({
    required this.weekday,
    required this.activity,
    required this.minutes,
  });

  final int weekday;
  final ActivityType activity;
  final int minutes;
}

/// Why the plan looks the way it does. The UI turns each one into a
/// translated sentence with its scientific source.
enum ReasonCode {
  frequency('frequency'), // each muscle about twice a week
  fatigueReduced('fatigue_reduced'), // one day less because of fatigue
  levelCap('level_cap'), // capped by experience
  timeShortSessions('time_short_sessions'), // few minutes → fewer exercises
  repsForGoal('reps_for_goal'),
  progression('progression'), // double progression, ACSM 2009
  startingWeights('starting_weights'), // medium-low start, reps in reserve
  calibrationPending('calibration_pending'), // beginner not calibrated yet
  injuryAvoided('injury_avoided'),
  injuryCaution('injury_caution'),
  steps('steps'),
  cardio('cardio'),
  energy('energy'),
  protein('protein');

  const ReasonCode(this.dbValue);
  final String dbValue;

  static ReasonCode fromDb(String value) =>
      values.firstWhere((v) => v.dbValue == value);
}

class PlanReason {
  const PlanReason(this.code, [this.args = const {}]);
  final ReasonCode code;
  final Map<String, Object> args;
}

/// The output of the plan generator (step 4, prediction): what to train,
/// when, how heavy, how much to move and to eat.
class GeneratedPlan {
  const GeneratedPlan({
    required this.goal,
    required this.classification,
    required this.split,
    required this.days,
    required this.cardio,
    required this.dailyStepsTarget,
    required this.currentSteps,
    required this.energy,
    required this.reasons,
  });

  final Goal goal;
  final UserClassification classification;
  final TrainingSplit split;
  final List<PlannedDay> days;
  final List<PlannedCardio> cardio;
  final int dailyStepsTarget;
  final int currentSteps;
  final EnergyEstimate energy;
  final List<PlanReason> reasons;

  int get weeklyCardioMinutes => cardio.fold(0, (s, c) => s + c.minutes);
}
