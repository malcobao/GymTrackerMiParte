import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../data/errors/app_exception.dart';
import '../../domain/coach/contracts.dart';
import '../../domain/coach/plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/exercise.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/reports.dart';
import '../../domain/statistics.dart';
import '../../domain/validation.dart';
import '../../l10n/app_localizations.dart';
import '../../utils/units.dart';

export '../../l10n/app_localizations.dart';

/// Shortcuts: `context.l10n` for texts, `context.fmt` for numbers and dates
/// in the current language and weight unit.
extension ContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
  Fmt get fmt => Fmt(
    Localizations.localeOf(this).toLanguageTag(),
    WeightUnitScope.of(this),
  );

  /// Like [fmt], for callbacks (outside `build`).
  Fmt get fmtNow => Fmt(
    Localizations.localeOf(this).toLanguageTag(),
    WeightUnitScope.read(this),
  );
}

/// Makes the user's weight unit available to `context.fmt` below every
/// screen. The root widget fills it from `weightUnitProvider` (Riverpod), so
/// formatting helpers that only have a [BuildContext] still rebuild when the
/// unit changes (an [InheritedWidget] is how Flutter passes values down).
class WeightUnitScope extends InheritedWidget {
  const WeightUnitScope({required this.unit, required super.child, super.key});

  final WeightUnit unit;

  static WeightUnit of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WeightUnitScope>()?.unit ??
      WeightUnit.kg;

  static WeightUnit read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<WeightUnitScope>()?.unit ??
      WeightUnit.kg;

  @override
  bool updateShouldNotify(WeightUnitScope oldWidget) => unit != oldWidget.unit;
}

/// Formats numbers, weights and dates for one locale and weight unit.
class Fmt {
  Fmt(this.locale, this.unit);

  final String locale;
  final WeightUnit unit;

  /// Up to [decimals] decimals, grouped thousands: "1,250.5" / "1.250,5".
  String number(num value, {int decimals = 1}) => (NumberFormat.decimalPattern(
    locale,
  )..maximumFractionDigits = decimals).format(value);

  /// Weight stored in kg, shown in the user's unit: "62.5 kg" / "137.8 lb".
  String weight(double kg, {int decimals = 1}) =>
      '${number(Units.fromKg(kg, unit), decimals: decimals)} ${unit.dbValue}';

  /// [kg] converted to the user's unit (charts plot these values).
  double inUnit(double kg) => Units.fromKg(kg, unit);

  /// A value already in the user's unit, with the unit: "137.8 lb".
  String unitValue(double value, {int decimals = 1}) =>
      '${number(value, decimals: decimals)} ${unit.dbValue}';

  /// Large weights without decimals: "12,340 kg".
  String volume(double kg) => weight(kg, decimals: 0);

  String date(DateTime d) => DateFormat.yMMMd(locale).format(d);
  String shortDate(DateTime d) => DateFormat.MMMd(locale).format(d);
  String weekdayShort(int weekday) =>
      DateFormat.E(locale)
          .format(DateTime(2024, 1, weekday)); // 2024-01-01 = Monday

  String period(DateTime start, Grouping grouping, AppLocalizations l10n) =>
      switch (grouping) {
        Grouping.day => date(start),
        Grouping.week => l10n.weekOf(shortDate(start)),
        Grouping.month => DateFormat.yMMM(locale).format(start),
      };
}

/// Translated names of enums, errors and validation results.
extension Labels on AppLocalizations {
  String sexLabel(Sex value) => switch (value) {
    Sex.male => sexMale,
    Sex.female => sexFemale,
    Sex.unspecified => sexUnspecified,
  };

  String level(ExperienceLevel value) => switch (value) {
    ExperienceLevel.beginner => levelBeginner,
    ExperienceLevel.intermediate => levelIntermediate,
    ExperienceLevel.advanced => levelAdvanced,
  };

  String goal(Goal value) => switch (value) {
    Goal.strength => goalStrength,
    Goal.muscleGain => goalMuscleGain,
    Goal.fatLoss => goalFatLoss,
    Goal.generalFitness => goalGeneralFitness,
  };

  String muscle(MuscleGroup? value) => switch (value) {
    null => muscleNone,
    MuscleGroup.chest => muscleChest,
    MuscleGroup.back => muscleBack,
    MuscleGroup.shoulders => muscleShoulders,
    MuscleGroup.biceps => muscleBiceps,
    MuscleGroup.triceps => muscleTriceps,
    MuscleGroup.legs => muscleLegs,
    MuscleGroup.glutes => muscleGlutes,
    MuscleGroup.core => muscleCore,
    MuscleGroup.fullBody => muscleFullBody,
    MuscleGroup.other => muscleOther,
  };

  String metricLabel(Metric value) => switch (value) {
    Metric.volume => volume,
    Metric.sets => statsSets,
    Metric.reps => statsReps,
  };

  String grouping(Grouping value) => switch (value) {
    Grouping.day => groupDay,
    Grouping.week => groupWeek,
    Grouping.month => groupMonth,
  };

  String reportTypeLabel(ReportType value) => switch (value) {
    ReportType.setLog => reportSetLog,
    ReportType.byExercise => reportByExercise,
    ReportType.byPeriod => reportByPeriod,
    ReportType.personalRecords => reportRecords,
  };

  String reportInfo(ReportType value) => switch (value) {
    ReportType.setLog => reportSetLogInfo,
    ReportType.byExercise => reportByExerciseInfo,
    ReportType.byPeriod => reportByPeriodInfo,
    ReportType.personalRecords => reportRecordsInfo,
  };

  String column(ReportColumn value) => switch (value) {
    ReportColumn.date => colDate,
    ReportColumn.period => colPeriod,
    ReportColumn.routine => colRoutine,
    ReportColumn.exercise => colExercise,
    ReportColumn.muscleGroup => colMuscleGroup,
    ReportColumn.setNumber => colSetNumber,
    ReportColumn.weight => colWeight,
    ReportColumn.reps => colReps,
    ReportColumn.volume => colVolume,
    ReportColumn.sets => colSets,
    ReportColumn.days => colDays,
    ReportColumn.topWeight => colTopWeight,
    ReportColumn.topWeightDate => colTopWeightDate,
    ReportColumn.bestOneRepMax => colBestOneRepMax,
    ReportColumn.bestOneRepMaxDate => colBestOneRepMaxDate,
  };

  /// "3 × 8", "3 sets", "8 reps" or null when the exercise has no target.
  String? target(Exercise e) => switch ((e.targetSets, e.targetReps)) {
    (final int s, final int r) => targetLabel(s, r),
    (final int s, null) => targetSetsOnly(s),
    (null, final int r) => targetRepsOnly(r),
    (null, null) => null,
  };

  String levelInfo(ExperienceLevel value) => switch (value) {
    ExperienceLevel.beginner => levelBeginnerInfo,
    ExperienceLevel.intermediate => levelIntermediateInfo,
    ExperienceLevel.advanced => levelAdvancedInfo,
  };

  String schedule(WorkSchedule value) => switch (value) {
    WorkSchedule.day => scheduleDay,
    WorkSchedule.night => scheduleNight,
    WorkSchedule.rotating => scheduleRotating,
    WorkSchedule.flexible => scheduleFlexible,
    WorkSchedule.none => scheduleNone,
  };

  String occupation(OccupationActivity value) => switch (value) {
    OccupationActivity.sedentary => occupationSedentary,
    OccupationActivity.standing => occupationStanding,
    OccupationActivity.physical => occupationPhysical,
  };

  String area(BodyArea value) => switch (value) {
    BodyArea.neck => areaNeck,
    BodyArea.shoulder => areaShoulder,
    BodyArea.elbow => areaElbow,
    BodyArea.wrist => areaWrist,
    BodyArea.upperBack => areaUpperBack,
    BodyArea.lowerBack => areaLowerBack,
    BodyArea.hip => areaHip,
    BodyArea.knee => areaKnee,
    BodyArea.ankle => areaAnkle,
    BodyArea.other => areaOther,
  };

  String severityLabel(InjurySeverity value) => switch (value) {
    InjurySeverity.mild => severityMild,
    InjurySeverity.moderate => severityModerate,
    InjurySeverity.severe => severitySevere,
  };

  String activity(ActivityType value) => switch (value) {
    ActivityType.walking => activityWalking,
    ActivityType.running => activityRunning,
    ActivityType.cycling => activityCycling,
    ActivityType.swimming => activitySwimming,
    ActivityType.rowing => activityRowing,
    ActivityType.elliptical => activityElliptical,
    ActivityType.jumpRope => activityJumpRope,
    ActivityType.hiking => activityHiking,
    ActivityType.football => activityFootball,
    ActivityType.basketball => activityBasketball,
    ActivityType.volleyball => activityVolleyball,
    ActivityType.tennis => activityTennis,
    ActivityType.martialArts => activityMartialArts,
    ActivityType.dancing => activityDancing,
    ActivityType.yoga => activityYoga,
  };

  String movement(Movement value) => switch (value) {
    Movement.squat => movementSquat,
    Movement.benchPress => movementBenchPress,
    Movement.deadlift => movementDeadlift,
    Movement.overheadPress => movementOverheadPress,
    Movement.barbellRow => movementBarbellRow,
    Movement.gobletSquat => movementGobletSquat,
    Movement.dumbbellBenchPress => movementDumbbellBenchPress,
    Movement.dumbbellRomanianDeadlift => movementDumbbellRomanianDeadlift,
    Movement.dumbbellShoulderPress => movementDumbbellShoulderPress,
    Movement.dumbbellRow => movementDumbbellRow,
  };

  // ---------------------------------------------------------------- coach

  /// "Beginner with little time and high fatigue".
  String classification(UserClassification c) => classLabel(
    level(c.experience),
    switch (c.timeAvailability) {
      Level3.low => timeLow,
      Level3.medium => timeMedium,
      Level3.high => timeHigh,
    },
    switch (c.fatigue) {
      Level3.low => fatigueLow,
      Level3.medium => fatigueMedium,
      Level3.high => fatigueHigh,
    },
  );

  String split(TrainingSplit value) => switch (value) {
    TrainingSplit.fullBody => splitFullBody,
    TrainingSplit.upperLower => splitUpperLower,
    TrainingSplit.pushPullLegs => splitPpl,
    TrainingSplit.pplUpperLower => splitPplUpperLower,
  };

  /// "Full body A", "Upper B", "Legs"…
  String dayTitle(DayType type, int variant) {
    final letter = String.fromCharCode(65 + variant);
    return switch (type) {
      DayType.fullBodyA => '$dayFullBody A',
      DayType.fullBodyB => '$dayFullBody B',
      DayType.upper => '$dayUpper $letter',
      DayType.lower => '$dayLower $letter',
      DayType.push => '$dayPush $letter',
      DayType.pull => '$dayPull $letter',
      DayType.legs => '$dayLegs $letter',
    };
  }

  String feedbackLabel(LoadFeedback value) => switch (value) {
    LoadFeedback.tooLight => feedbackTooLight,
    LoadFeedback.ok => feedbackOk,
    LoadFeedback.tooHeavy => feedbackTooHeavy,
  };

  String weeklyStatusLabel(WeeklyStatus value) => switch (value) {
    WeeklyStatus.progressing => statusProgressing,
    WeeklyStatus.stalled => statusStalled,
    WeeklyStatus.overtrainingRisk => statusOvertraining,
  };

  String quote(int index) => switch (index % 20) {
    0 => quote0,
    1 => quote1,
    2 => quote2,
    3 => quote3,
    4 => quote4,
    5 => quote5,
    6 => quote6,
    7 => quote7,
    8 => quote8,
    9 => quote9,
    10 => quote10,
    11 => quote11,
    12 => quote12,
    13 => quote13,
    14 => quote14,
    15 => quote15,
    16 => quote16,
    17 => quote17,
    18 => quote18,
    _ => quote19,
  };

  /// A plan reason as a sentence, with its scientific source (if any).
  (String, String?) reason(PlanReason r, String Function(num) number) {
    String areaArg() => area(BodyArea.fromDb(r.args['area']! as String));
    int intArg(String key) => (r.args[key]! as num).toInt();
    return switch (r.code) {
      ReasonCode.frequency => (
        reasonFrequency(intArg('days')),
        'Schoenfeld, Ogborn & Krieger · Sports Med 2016',
      ),
      ReasonCode.fatigueReduced => (
        reasonFatigueReduced,
        'Watson et al. · Sleep 2015',
      ),
      ReasonCode.levelCap => (
        reasonLevelCap(intArg('days')),
        'ACSM · Med Sci Sports Exerc 2009',
      ),
      ReasonCode.timeShortSessions => (reasonTime, null),
      ReasonCode.repsForGoal => (
        switch (Goal.fromDb(r.args['goal']! as String)) {
          Goal.strength => reasonRepsStrength,
          Goal.muscleGain => reasonRepsMuscle,
          Goal.fatLoss => reasonRepsFatLoss,
          Goal.generalFitness => reasonRepsGeneral,
        },
        'Schoenfeld et al. · J Strength Cond Res 2017',
      ),
      ReasonCode.startingWeights => (
        reasonStartingWeights,
        'Helms et al. · Strength Cond J 2016',
      ),
      ReasonCode.calibrationPending => (
        reasonCalibration,
        'Helms et al. · Strength Cond J 2016',
      ),
      ReasonCode.progression => (
        reasonProgression,
        'ACSM · Med Sci Sports Exerc 2009',
      ),
      ReasonCode.injuryAvoided => (reasonInjuryAvoided(areaArg()), null),
      ReasonCode.injuryCaution => (reasonInjuryCaution(areaArg()), null),
      ReasonCode.steps => (
        reasonSteps(number(intArg('current')), number(intArg('target'))),
        'Paluch et al. · Lancet Public Health 2022',
      ),
      ReasonCode.cardio => (reasonCardio(intArg('minutes')), 'WHO 2020'),
      ReasonCode.energy => (
        reasonEnergy,
        'Mifflin et al. 1990 · Ainsworth et al. 2011 · Hall et al. 2011',
      ),
      ReasonCode.protein => (
        reasonProtein,
        'Morton et al. · Br J Sports Med 2018',
      ),
    };
  }

  /// The message for a failed repository call.
  String error(Exception error) => switch (error) {
    DuplicateException() => errorDuplicate,
    InvalidDataException() => errorInvalidData,
    InUseException(:final setCount) => errorInUse(setCount),
    NotFoundException() => errorNotFound,
    _ => errorStorage,
  };

  /// The message for a field that failed validation (null when valid).
  String? field(FieldError? error) => switch (error) {
    null => null,
    FieldError(code: FieldErrorCode.required) => errRequired,
    FieldError(code: FieldErrorCode.tooLong, :final max) => errTooLong(
      max!.toInt(),
    ),
    FieldError(code: FieldErrorCode.notANumber) => errNotANumber,
    FieldError(code: FieldErrorCode.notAWholeNumber) => errNotWholeNumber,
    FieldError(code: FieldErrorCode.outOfRange, :final min, :final max) =>
      errOutOfRange(min!, max!),
    FieldError(code: FieldErrorCode.duplicate) => errDuplicateName,
  };
}
