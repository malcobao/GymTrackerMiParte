// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gym Tracker';

  @override
  String get navRoutines => 'Routines';

  @override
  String get navStatistics => 'Statistics';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get create => 'Create';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get archive => 'Archive';

  @override
  String get restore => 'Restore';

  @override
  String get tryAgain => 'Try again';

  @override
  String get loading => 'Loading';

  @override
  String get nameLabel => 'Name';

  @override
  String get descriptionLabel => 'Description (optional)';

  @override
  String get errRequired => 'This field is required';

  @override
  String errTooLong(int max) {
    return 'Use at most $max characters';
  }

  @override
  String get errNotANumber => 'Enter a number';

  @override
  String get errNotWholeNumber => 'Enter a whole number';

  @override
  String errOutOfRange(num min, num max) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Must be between $minString and $maxString';
  }

  @override
  String get errDuplicateName => 'That name already exists';

  @override
  String errAgeRange(int min, int max) {
    return 'Age must be between $min and $max years';
  }

  @override
  String get errorDuplicate => 'That name is already in use.';

  @override
  String get errorInvalidData => 'Some values are out of the allowed range.';

  @override
  String errorInUse(int count) {
    return 'It has $count logged sets.';
  }

  @override
  String get errorNotFound => 'That item no longer exists.';

  @override
  String get errorStorage => 'Could not access the local database.';

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String get sexUnspecified => 'Prefer not to say';

  @override
  String get levelBeginner => 'Beginner';

  @override
  String get levelIntermediate => 'Intermediate';

  @override
  String get levelAdvanced => 'Advanced';

  @override
  String get goalStrength => 'Get stronger';

  @override
  String get goalMuscleGain => 'Build muscle';

  @override
  String get goalFatLoss => 'Lose fat';

  @override
  String get goalGeneralFitness => 'General fitness';

  @override
  String get muscleChest => 'Chest';

  @override
  String get muscleBack => 'Back';

  @override
  String get muscleShoulders => 'Shoulders';

  @override
  String get muscleBiceps => 'Biceps';

  @override
  String get muscleTriceps => 'Triceps';

  @override
  String get muscleLegs => 'Legs';

  @override
  String get muscleGlutes => 'Glutes';

  @override
  String get muscleCore => 'Core';

  @override
  String get muscleFullBody => 'Full body';

  @override
  String get muscleOther => 'Other';

  @override
  String get muscleNone => 'No muscle group';

  @override
  String get onboardingTitle => 'Tell us about you';

  @override
  String get onboardingIntro =>
      'Used to personalise your training. You can change it any time.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get birthDate => 'Birth date';

  @override
  String get chooseDate => 'Choose a date';

  @override
  String get sex => 'Sex';

  @override
  String get height => 'Height';

  @override
  String get bodyWeight => 'Body weight';

  @override
  String get experience => 'Experience';

  @override
  String get mainGoal => 'Main goal';

  @override
  String get startTraining => 'Start training';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String ageAndBmi(int age, String bmi) {
    return '$age years · BMI $bmi';
  }

  @override
  String get myRoutines => 'My routines';

  @override
  String get archivedRoutines => 'Archived routines';

  @override
  String get showArchived => 'Show archived';

  @override
  String get routineFab => 'Routine';

  @override
  String get noRoutines =>
      'No routines yet. Create your first one, such as \"Push day\".';

  @override
  String get noArchivedRoutines => 'No archived routines.';

  @override
  String get createRoutine => 'Create routine';

  @override
  String get newRoutine => 'New routine';

  @override
  String get editRoutine => 'Edit routine';

  @override
  String exerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
      zero: 'No exercises',
    );
    return '$_temp0';
  }

  @override
  String get routineCreated => 'Routine created';

  @override
  String get routineUpdated => 'Routine updated';

  @override
  String get routineArchived => 'Routine archived';

  @override
  String get routineRestored => 'Routine restored';

  @override
  String get routineDeleted => 'Routine deleted';

  @override
  String deleteTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteRoutineMessage =>
      'The routine and its exercises are deleted for good.';

  @override
  String get deleteExerciseMessage => 'The exercise is deleted for good.';

  @override
  String inUseTitle(String name) {
    return '\"$name\" has history';
  }

  @override
  String inUseMessage(int count) {
    return 'The database blocked the delete: $count logged sets depend on it (referential integrity). Archive it to hide it and keep the history, or delete it together with all its sets.';
  }

  @override
  String get deleteEverything => 'Delete everything';

  @override
  String get addExercise => 'Add exercise';

  @override
  String get editExercise => 'Edit exercise';

  @override
  String get noExercises => 'This routine has no exercises yet.';

  @override
  String get noArchivedExercises => 'No archived exercises.';

  @override
  String get archivedExercises => 'Archived exercises';

  @override
  String get startWorkout => 'Start today\'s workout';

  @override
  String get progressTooltip => 'Progress';

  @override
  String get moreOptions => 'More options';

  @override
  String get exerciseNameHint => 'Name, e.g. Bench press';

  @override
  String get muscleGroupOptional => 'Muscle group (optional)';

  @override
  String get targetSets => 'Target sets';

  @override
  String get targetReps => 'Target reps';

  @override
  String targetLabel(int sets, int reps) {
    return '$sets × $reps';
  }

  @override
  String targetSetsOnly(int sets) {
    return '$sets sets';
  }

  @override
  String targetRepsOnly(int reps) {
    return '$reps reps';
  }

  @override
  String get exerciseAdded => 'Exercise added';

  @override
  String get exerciseUpdated => 'Exercise updated';

  @override
  String get exerciseArchived => 'Exercise archived';

  @override
  String get exerciseRestored => 'Exercise restored';

  @override
  String get exerciseDeleted => 'Exercise deleted';

  @override
  String workoutOf(String date) {
    return 'Workout of $date';
  }

  @override
  String get weight => 'Weight';

  @override
  String get reps => 'Reps';

  @override
  String get logSet => 'Log set';

  @override
  String setLogged(int number) {
    return 'Set $number logged';
  }

  @override
  String setDeleted(int number) {
    return 'Set $number deleted';
  }

  @override
  String get setUpdated => 'Set updated';

  @override
  String editSet(int number) {
    return 'Edit set $number';
  }

  @override
  String deleteSet(int number) {
    return 'Delete set $number';
  }

  @override
  String get noExercisesWorkout => 'Add exercises to this routine first.';

  @override
  String targetPrefix(String target) {
    return 'Target: $target';
  }

  @override
  String get bestOneRepMax => 'Best estimated 1RM';

  @override
  String get changeSinceFirst => 'Change since first day';

  @override
  String get trainingDays => 'Training days';

  @override
  String get oneRepMaxPerDay => 'Estimated 1-rep max per day';

  @override
  String get epleyNote =>
      'Estimate uses the Epley formula: weight × (1 + reps / 30).';

  @override
  String get history => 'History';

  @override
  String get date => 'Date';

  @override
  String get topSet => 'Top set';

  @override
  String get estimated1rm => 'Est. 1RM';

  @override
  String get volume => 'Volume';

  @override
  String get noSetsForExercise => 'No sets logged for this exercise yet.';

  @override
  String get period => 'Period';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get last30Days => 'Last 30 days';

  @override
  String get last90Days => 'Last 90 days';

  @override
  String get lastYear => 'Last 12 months';

  @override
  String get allTime => 'All time';

  @override
  String get customRange => 'Custom range…';

  @override
  String get routine => 'Routine';

  @override
  String get allRoutines => 'All routines';

  @override
  String get exercise => 'Exercise';

  @override
  String get allExercises => 'All exercises';

  @override
  String get muscleGroup => 'Muscle group';

  @override
  String get allMuscleGroups => 'All muscle groups';

  @override
  String get filters => 'Filters';

  @override
  String get archivedTag => 'archived';

  @override
  String get statsSets => 'Sets';

  @override
  String get statsReps => 'Reps';

  @override
  String get statsVolume => 'Total volume';

  @override
  String get statsAvgVolume => 'Avg volume / session';

  @override
  String get statsAvgSets => 'Avg sets / session';

  @override
  String get statsStreak => 'Week streak';

  @override
  String statsWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String get chartOverTime => 'Progress over time';

  @override
  String get metric => 'Metric';

  @override
  String get groupBy => 'Group by';

  @override
  String get groupDay => 'Day';

  @override
  String get groupWeek => 'Week';

  @override
  String get groupMonth => 'Month';

  @override
  String get chartOneRepMax => 'Estimated 1RM progress';

  @override
  String get chooseExercise => 'Choose an exercise';

  @override
  String get chartMuscleGroups => 'Distribution by muscle group';

  @override
  String get chartWeekdays => 'Training days by weekday';

  @override
  String get chartTopExercises => 'Top exercises';

  @override
  String get rankBy => 'Rank by';

  @override
  String get rankOneRepMax => 'Best 1RM';

  @override
  String topN(int count) {
    return 'Top $count';
  }

  @override
  String get noData =>
      'No sets in this selection. Log a workout or load the sample data in Settings.';

  @override
  String get noDataExercise => 'No sets of this exercise in the period.';

  @override
  String get reportType => 'Report';

  @override
  String get reportSetLog => 'Set log';

  @override
  String get reportByExercise => 'Summary by exercise';

  @override
  String get reportByPeriod => 'Summary by period';

  @override
  String get reportRecords => 'Personal records';

  @override
  String get reportSetLogInfo => 'Every logged set, one row each.';

  @override
  String get reportByExerciseInfo =>
      'Days, sets, reps, volume and best lifts per exercise.';

  @override
  String get reportByPeriodInfo =>
      'Your training grouped by day, week or month.';

  @override
  String get reportRecordsInfo =>
      'Heaviest weight and best estimated 1RM per exercise, with dates.';

  @override
  String get show => 'Show';

  @override
  String get order => 'Order';

  @override
  String get sortBy => 'Sort by';

  @override
  String get ascending => 'Ascending';

  @override
  String get descending => 'Descending';

  @override
  String rowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String get total => 'Total';

  @override
  String get copyCsv => 'Copy as CSV';

  @override
  String get csvCopied =>
      'Report copied as CSV. Paste it into Excel or Google Sheets.';

  @override
  String get colDate => 'Date';

  @override
  String get colPeriod => 'Period';

  @override
  String get colRoutine => 'Routine';

  @override
  String get colExercise => 'Exercise';

  @override
  String get colMuscleGroup => 'Muscle group';

  @override
  String get colSetNumber => 'Set';

  @override
  String get colWeight => 'Weight';

  @override
  String get colReps => 'Reps';

  @override
  String get colVolume => 'Volume';

  @override
  String get colSets => 'Sets';

  @override
  String get colDays => 'Days';

  @override
  String get colTopWeight => 'Top weight';

  @override
  String get colTopWeightDate => 'Top weight date';

  @override
  String get colBestOneRepMax => 'Best est. 1RM';

  @override
  String get colBestOneRepMaxDate => '1RM date';

  @override
  String weekOf(String date) {
    return 'Week of $date';
  }

  @override
  String get profileSection => 'Profile';

  @override
  String get appearance => 'Appearance';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Automatic';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get accentColor => 'Accent color';

  @override
  String get weightUnit => 'Weight unit';

  @override
  String get databaseSection => 'Local database (SQLite)';

  @override
  String get databaseInfo =>
      'Everything is stored on this device in related tables.';

  @override
  String tableRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String get tableProfile => 'profile — your profile';

  @override
  String get tableRoutines => 'routines — training plans';

  @override
  String get tableExercises => 'exercises — exercises of each routine';

  @override
  String get tableSets => 'workout_sets — every set lifted';

  @override
  String get loadSampleData => 'Load sample data';

  @override
  String get loadSampleDataInfo =>
      'Adds 3 routines and 8 weeks of workouts to try the statistics and reports.';

  @override
  String get sampleDataLoaded => 'Sample data loaded';

  @override
  String get deleteAllData => 'Delete all data';

  @override
  String get deleteAllDataMessage =>
      'Every routine, exercise, set, your profile and your training data are deleted from this device. This cannot be undone.';

  @override
  String get about => 'About';

  @override
  String get aboutText =>
      'Personal gym tracker. Works offline; your data never leaves this device.';

  @override
  String get trainingProfile => 'Training profile';

  @override
  String get tpIntro =>
      'A few questions so the app can tailor your plan. It takes about two minutes.';

  @override
  String get later => 'Later';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get finish => 'Finish';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get tpStepLifestyle => 'Your day';

  @override
  String get tpStepLifestyleInfo =>
      'Work, sleep and everyday movement change how much training you can recover from.';

  @override
  String get tpStepAvailability => 'Your time';

  @override
  String get tpStepAvailabilityInfo =>
      'Choose the days you can train and how long you have.';

  @override
  String get tpStepHealth => 'Experience and health';

  @override
  String get tpStepHealthInfo =>
      'So the plan matches your level and protects what hurts.';

  @override
  String get tpStepStrength => 'Your strength';

  @override
  String get workSchedule => 'Work schedule';

  @override
  String get scheduleDay => 'Daytime';

  @override
  String get scheduleNight => 'Night shift';

  @override
  String get scheduleRotating => 'Rotating shifts';

  @override
  String get scheduleFlexible => 'Flexible';

  @override
  String get scheduleNone => 'I don\'t work';

  @override
  String get occupationActivity => 'At work you are mostly…';

  @override
  String get occupationSedentary => 'Sitting';

  @override
  String get occupationStanding => 'Standing or walking';

  @override
  String get occupationPhysical => 'Doing physical work';

  @override
  String get workHours => 'Work or study hours per week';

  @override
  String hoursPerWeek(int count) {
    return '$count h / week';
  }

  @override
  String get sleepHours => 'Sleep per night';

  @override
  String hoursValue(String value) {
    return '$value h';
  }

  @override
  String get dailySteps => 'Steps per day (average)';

  @override
  String get dailyStepsHint => 'Not sure? Your phone\'s health app shows it.';

  @override
  String stepsValue(String value) {
    return '$value steps';
  }

  @override
  String get availableDays => 'Days you can train';

  @override
  String get errPickDay => 'Choose at least one day';

  @override
  String get sessionLength => 'Time per session';

  @override
  String minutesValue(int count) {
    return '$count min';
  }

  @override
  String weeklySummary(int days, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 · $minutes min per week';
  }

  @override
  String get levelBeginnerInfo =>
      'New to the gym, or under 6 months of regular training';

  @override
  String get levelIntermediateInfo => '6 months to 2 years of regular training';

  @override
  String get levelAdvancedInfo => 'Over 2 years, you know your lifts well';

  @override
  String get injuries => 'Injuries or pain';

  @override
  String get injuriesInfo =>
      'Select any area that hurts or limits you. Leave empty if none.';

  @override
  String get severity => 'Severity';

  @override
  String get severityMild => 'Mild';

  @override
  String get severityModerate => 'Moderate';

  @override
  String get severitySevere => 'Severe';

  @override
  String get injuryNotes => 'Notes (optional)';

  @override
  String get areaNeck => 'Neck';

  @override
  String get areaShoulder => 'Shoulder';

  @override
  String get areaElbow => 'Elbow';

  @override
  String get areaWrist => 'Wrist';

  @override
  String get areaUpperBack => 'Upper back';

  @override
  String get areaLowerBack => 'Lower back';

  @override
  String get areaHip => 'Hip';

  @override
  String get areaKnee => 'Knee';

  @override
  String get areaAnkle => 'Ankle';

  @override
  String get areaOther => 'Other';

  @override
  String get activities => 'Sports and cardio you enjoy';

  @override
  String get activitiesInfo =>
      'Optional. Used to suggest cardio you will actually do.';

  @override
  String get kindCardio => 'Cardio';

  @override
  String get kindSport => 'Sports';

  @override
  String get activityWalking => 'Walking';

  @override
  String get activityRunning => 'Running';

  @override
  String get activityCycling => 'Cycling';

  @override
  String get activitySwimming => 'Swimming';

  @override
  String get activityRowing => 'Rowing';

  @override
  String get activityElliptical => 'Elliptical';

  @override
  String get activityJumpRope => 'Jump rope';

  @override
  String get activityHiking => 'Hiking';

  @override
  String get activityFootball => 'Football';

  @override
  String get activityBasketball => 'Basketball';

  @override
  String get activityVolleyball => 'Volleyball';

  @override
  String get activityTennis => 'Tennis';

  @override
  String get activityMartialArts => 'Martial arts';

  @override
  String get activityDancing => 'Dancing';

  @override
  String get activityYoga => 'Yoga';

  @override
  String get movementSquat => 'Squat';

  @override
  String get movementBenchPress => 'Bench press';

  @override
  String get movementDeadlift => 'Deadlift';

  @override
  String get movementOverheadPress => 'Overhead press';

  @override
  String get movementBarbellRow => 'Barbell row';

  @override
  String get movementGobletSquat => 'Goblet squat';

  @override
  String get movementDumbbellBenchPress => 'Dumbbell bench press';

  @override
  String get movementDumbbellRomanianDeadlift => 'Dumbbell Romanian deadlift';

  @override
  String get movementDumbbellShoulderPress => 'Dumbbell shoulder press';

  @override
  String get movementDumbbellRow => 'One-arm dumbbell row';

  @override
  String get strengthLiftsInfo =>
      'Enter a recent working set for the lifts you do: a weight and the reps you can do with good form. Skip the ones you don\'t do.';

  @override
  String get errAtLeastOneLift => 'Fill in at least one movement';

  @override
  String get errFillBoth => 'Enter both weight and reps';

  @override
  String estimatedOneRepMax(String value) {
    return 'Est. 1RM $value';
  }

  @override
  String get accessoriesInfo =>
      'Accessory exercises will start at a moderate-light weight. You can mark them as too light or too heavy later.';

  @override
  String get calibrationTitle => 'Calibration session';

  @override
  String calibrationIntro(int reps) {
    return 'Instead of guessing your strength, your first session is a light test of five movements. For each one: warm up, pick a weight that feels easy, do $reps slow reps and tell us how many more you could have done.';
  }

  @override
  String get calibrationSafety =>
      'Never test your maximum. Stop if anything hurts.';

  @override
  String get calibrationPlan => 'Plan my calibration session';

  @override
  String get calibrationRecord => 'Record calibration';

  @override
  String get calibrationRecordInfo =>
      'Fill in what you did. Skip a movement if you could not do it.';

  @override
  String get perDumbbell => 'per dumbbell';

  @override
  String get rirQuestion => 'How many more reps could you have done?';

  @override
  String get rirTooClose =>
      'That was close to your limit. The plan will start lighter.';

  @override
  String get calibrationSaved =>
      'Calibration saved: your strength baseline is ready.';

  @override
  String calibrationDone(String date) {
    return 'Calibrated on $date';
  }

  @override
  String get tpBannerTitle => 'Complete your training profile';

  @override
  String get tpBannerText =>
      'Two minutes of questions so the app can classify you and predict your progress.';

  @override
  String get start => 'Start';

  @override
  String get calibrationBannerTitle => 'Calibration pending';

  @override
  String get calibrationBannerText =>
      'Do the light test session, then record how it went.';

  @override
  String get record => 'Record';

  @override
  String get tpNotAnswered => 'Not completed yet';

  @override
  String get tpSaved => 'Training profile saved';

  @override
  String injuryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count injuries',
      one: '1 injury',
      zero: 'No injuries',
    );
    return '$_temp0';
  }

  @override
  String get navCoach => 'Coach';

  @override
  String get coachToday => 'Today';

  @override
  String get coachCalendar => 'Calendar';

  @override
  String get coachProgress => 'Progress';

  @override
  String get coachPlan => 'Plan';

  @override
  String get coachNeedsProfile =>
      'Answer the training questionnaire so the coach can build your plan.';

  @override
  String get coachNoPlanTitle => 'Your personalised plan';

  @override
  String get coachNoPlanText =>
      'The coach combines your schedule, sleep, steps, injuries, strength and goal into a science-based weekly plan with sets, reps and weights.';

  @override
  String get generatePlan => 'Generate my plan';

  @override
  String get regeneratePlan => 'Generate a new plan';

  @override
  String get planPreviewTitle => 'Your new plan';

  @override
  String get usePlan => 'Use this plan';

  @override
  String get replacePlanTitle => 'Replace your current plan?';

  @override
  String get replacePlanMessage =>
      'Its routines are archived; your history, calendar and statistics are kept.';

  @override
  String get replace => 'Replace';

  @override
  String get planSaved => 'Your plan is ready. Let\'s go!';

  @override
  String get yourProfile => 'Your profile';

  @override
  String classLabel(String level, String time, String fatigue) {
    return '$level with $time and $fatigue';
  }

  @override
  String get timeLow => 'little time';

  @override
  String get timeMedium => 'some time';

  @override
  String get timeHigh => 'plenty of time';

  @override
  String get fatigueLow => 'low fatigue';

  @override
  String get fatigueMedium => 'moderate fatigue';

  @override
  String get fatigueHigh => 'high fatigue';

  @override
  String get splitFullBody => 'Full body';

  @override
  String get splitUpperLower => 'Upper / lower';

  @override
  String get splitPpl => 'Push / pull / legs';

  @override
  String get splitPplUpperLower => 'Push / pull / legs + upper / lower';

  @override
  String daysPerWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days a week',
      one: '1 day a week',
    );
    return '$_temp0';
  }

  @override
  String get dayFullBody => 'Full body';

  @override
  String get dayUpper => 'Upper';

  @override
  String get dayLower => 'Lower';

  @override
  String get dayPush => 'Push';

  @override
  String get dayPull => 'Pull';

  @override
  String get dayLegs => 'Legs';

  @override
  String get bodyweight => 'Bodyweight';

  @override
  String get startLight => 'Start light';

  @override
  String restSeconds(int seconds) {
    return 'Rest $seconds s';
  }

  @override
  String cautionArea(String area) {
    return 'Take care: $area';
  }

  @override
  String get classifiedByNetwork => 'Neural network';

  @override
  String networkConfidence(String percent) {
    return 'Neural network · $percent% sure';
  }

  @override
  String stepsGoal(String steps) {
    return 'Walk $steps steps';
  }

  @override
  String get yourWeek => 'Your week';

  @override
  String get strengthSessions => 'Strength sessions';

  @override
  String get cardioSessions => 'Cardio and sports';

  @override
  String get energyTitle => 'Energy (estimate)';

  @override
  String get maintenanceKcal => 'Maintenance';

  @override
  String get targetKcal => 'Suggested intake';

  @override
  String get proteinLabel => 'Protein';

  @override
  String kcalPerDay(String value) {
    return '$value kcal/day';
  }

  @override
  String gramsPerDay(String value) {
    return '$value g/day';
  }

  @override
  String balanceDeficit(String value) {
    return 'Deficit of $value kcal/day';
  }

  @override
  String balanceSurplus(String value) {
    return 'Surplus of $value kcal/day';
  }

  @override
  String get balanceMaintain => 'Maintenance calories';

  @override
  String get whyThisPlan => 'Why this plan';

  @override
  String get disclaimer =>
      'Estimates for healthy adults, not medical or nutritional advice. If you have a health condition, check with a professional.';

  @override
  String reasonFrequency(int days) {
    return '$days strength days: every muscle is trained about twice a week, which builds more muscle than once a week.';
  }

  @override
  String get reasonFatigueReduced =>
      'One day less than you have available: with short sleep or long workdays, recovery is the limit.';

  @override
  String reasonLevelCap(int days) {
    return '$days days is the right amount for your level; more would add fatigue faster than results.';
  }

  @override
  String get reasonTime =>
      'Short sessions: the most important exercises go first, so nothing essential is cut.';

  @override
  String get reasonRepsStrength =>
      'Heavy sets of 4–6 reps on the big lifts build strength; 8–10 on accessories.';

  @override
  String get reasonRepsMuscle =>
      '6–10 reps on compounds and 10–15 on accessories: muscle grows across a wide range of loads when sets end close to failure.';

  @override
  String get reasonRepsFatLoss =>
      '8–15 reps with shorter rests: you keep your muscle while eating less and work more per minute.';

  @override
  String get reasonRepsGeneral =>
      '8–15 reps with moderate weights: safe, effective and easy to recover from.';

  @override
  String get reasonStartingWeights =>
      'Starting weights come from your lifts, leaving 2–3 reps in reserve; accessories start medium-low. Mark them too light or too heavy and the next session adjusts.';

  @override
  String get reasonCalibration =>
      'You haven\'t calibrated yet: start light (a weight you could lift 3 more times) and the weights you record become your baseline.';

  @override
  String get reasonProgression =>
      'Double progression: when you reach the top of the rep range in every set, the weight goes up one step.';

  @override
  String reasonInjuryAvoided(String area) {
    return 'Exercises that load your $area were replaced or removed.';
  }

  @override
  String reasonInjuryCaution(String area) {
    return 'Mild injury ($area): those exercises stay, marked with a warning. Stop if it hurts.';
  }

  @override
  String reasonSteps(String current, String target) {
    return 'Steps: from $current to $target a day. The benefit levels off around 8,000–10,000 a day under 60, and 6,000–8,000 from 60.';
  }

  @override
  String reasonCardio(int minutes) {
    return '$minutes min of cardio a week with the activities you enjoy; with your steps it adds up towards the 150–300 min of weekly activity adults need.';
  }

  @override
  String get reasonEnergy =>
      'Calories: resting expenditure (Mifflin–St Jeor) plus your steps, work and training. The weight forecast is recalculated every week as your weight changes.';

  @override
  String get reasonProtein =>
      'Protein around 1.6 g per kg a day supports the muscle you build training.';

  @override
  String get quote0 => 'Small steps every day add up to big changes.';

  @override
  String get quote1 =>
      'You don\'t have to be great to start, but you have to start to be great.';

  @override
  String get quote2 => 'The best workout is the one you actually do.';

  @override
  String get quote3 => 'Consistency beats intensity.';

  @override
  String get quote4 => 'Your future self is watching. Make them proud.';

  @override
  String get quote5 => 'One more rep. One more day. One more step.';

  @override
  String get quote6 => 'Progress, not perfection.';

  @override
  String get quote7 => 'Strong is built one session at a time.';

  @override
  String get quote8 => 'Rest when you need to, but never quit.';

  @override
  String get quote9 =>
      'Discipline is choosing what you want most over what you want now.';

  @override
  String get quote10 => 'Every expert was once a beginner.';

  @override
  String get quote11 => 'Show up today. Tomorrow will thank you.';

  @override
  String get quote12 => 'Motivation starts you; habit keeps you going.';

  @override
  String get quote13 => 'The hardest part is walking through the door.';

  @override
  String get quote14 => 'Your only competition is who you were yesterday.';

  @override
  String get quote15 => 'A missed day is a pause, not the end.';

  @override
  String get quote16 =>
      'Fall in love with the process and the results will follow.';

  @override
  String get quote17 => 'Sweat now, smile later.';

  @override
  String get quote18 => 'You are stronger than your excuses.';

  @override
  String get quote19 => 'Today counts. Make it a good one.';

  @override
  String todaySession(String title) {
    return 'Today: $title';
  }

  @override
  String get restDay => 'Rest day';

  @override
  String get restDayText =>
      'Recovery is part of the plan. Hit your steps and come back stronger.';

  @override
  String nextSession(String day, String title) {
    return 'Next: $day · $title';
  }

  @override
  String exercisesDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get markDone => 'Mark as done';

  @override
  String get undo => 'Undo';

  @override
  String get setsLabel => 'Sets';

  @override
  String get howDidItFeel => 'How did the weight feel?';

  @override
  String get feedbackTooLight => 'Too light';

  @override
  String get feedbackOk => 'Just right';

  @override
  String get feedbackTooHeavy => 'Too heavy';

  @override
  String nextTargetHint(int reps) {
    return 'Reach $reps reps in every set and the weight goes up next time.';
  }

  @override
  String get startLightHint =>
      'Pick a weight you could lift 3 more times; it becomes your starting point.';

  @override
  String get weightUpBadge => 'More weight!';

  @override
  String get cardioBonus => 'Bonus';

  @override
  String get didntGo => 'I didn\'t go today';

  @override
  String get didntGoTitle => 'Mark today as missed?';

  @override
  String get didntGoMessage => 'What you ticked today will be removed.';

  @override
  String get missedToday =>
      'Today is marked as missed. It happens: tomorrow is a new chance.';

  @override
  String get iDidTrain => 'I did train';

  @override
  String get openWorkout => 'Detailed log';

  @override
  String get sessionComplete => 'Great job! Session complete.';

  @override
  String get legendHappy => 'All done or more weight';

  @override
  String get legendNeutral => 'Partly done';

  @override
  String get legendSad => 'Didn\'t go';

  @override
  String get legendBonus => 'Cardio bonus';

  @override
  String get nothingRecorded => 'Nothing recorded';

  @override
  String get plannedLabel => 'Planned';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String goalTargetWeight(String weight) {
    return 'Goal: reach $weight';
  }

  @override
  String goalTargetLift(String lift, String weight) {
    return 'Goal: $lift at $weight';
  }

  @override
  String goalFitnessWeeks(int count) {
    return 'Goal: $count active weeks';
  }

  @override
  String get etaIfYouKeep => 'If you keep this pace, you\'ll get there in';

  @override
  String etaWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $count weeks',
      one: '≈ 1 week',
    );
    return '$_temp0';
  }

  @override
  String etaDate(String date) {
    return 'around $date';
  }

  @override
  String get etaReached => 'Goal reached! Time to set a new one.';

  @override
  String get etaUnknown =>
      'At this pace the goal is more than 3 years away. More steps or one more session would help.';

  @override
  String etaRealPace(String pace, int count) {
    return 'Your weigh-ins say $pace a week: $count weeks';
  }

  @override
  String etaBasis(String kcal, int percent) {
    return 'Based on a balance of $kcal kcal/day and your consistency of $percent %.';
  }

  @override
  String etaBasisLift(String source, int percent) {
    return 'Based on $source and your consistency of $percent %.';
  }

  @override
  String etaBasisFitness(int done, int total) {
    return '$done of $total weeks done (2+ strength sessions and 3+ active days, the WHO minimum).';
  }

  @override
  String get etaNeedWeighIns =>
      'Log your weight once a week to compare the plan with your real pace.';

  @override
  String get consistency => 'Consistency';

  @override
  String get last4Weeks => 'Last 4 weeks';

  @override
  String streakLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions in a row',
      one: '1 session in a row',
    );
    return '$_temp0';
  }

  @override
  String thisWeekLabel(int done, int planned) {
    return 'This week: $done of $planned sessions';
  }

  @override
  String get bodyWeightTitle => 'Body weight';

  @override
  String get logWeight => 'Log weight';

  @override
  String get logWeightTitle => 'Today\'s weight';

  @override
  String get weightLogged => 'Weight saved';

  @override
  String get projectionLegend => 'Forecast';

  @override
  String get loggedLegend => 'Your weigh-ins';

  @override
  String get strengthForecast => 'Strength forecast';

  @override
  String inWeeks(int count) {
    return 'In $count weeks';
  }

  @override
  String get fromYourHistory => 'your own logged sets';

  @override
  String get fromTypical => 'typical progress for your level';

  @override
  String get weeklyStatus => 'This week';

  @override
  String get statusProgressing => 'Progressing';

  @override
  String get statusStalled => 'Stalled';

  @override
  String get statusOvertraining => 'Overtraining risk';

  @override
  String get predictionsNote =>
      'Predictions are population estimates shown as ranges; they get closer to you the more you log.';

  @override
  String get noLiftData => 'Log a session to see your strength forecast.';
}
