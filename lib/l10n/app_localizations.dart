import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gym Tracker'**
  String get appTitle;

  /// No description provided for @navRoutines.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get navRoutines;

  /// No description provided for @navStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get navStatistics;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get nameLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionLabel;

  /// No description provided for @errRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get errRequired;

  /// No description provided for @errTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most {max} characters'**
  String errTooLong(int max);

  /// No description provided for @errNotANumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get errNotANumber;

  /// No description provided for @errNotWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number'**
  String get errNotWholeNumber;

  /// No description provided for @errOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Must be between {min} and {max}'**
  String errOutOfRange(num min, num max);

  /// No description provided for @errDuplicateName.
  ///
  /// In en, this message translates to:
  /// **'That name already exists'**
  String get errDuplicateName;

  /// No description provided for @errAgeRange.
  ///
  /// In en, this message translates to:
  /// **'Age must be between {min} and {max} years'**
  String errAgeRange(int min, int max);

  /// No description provided for @errorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'That name is already in use.'**
  String get errorDuplicate;

  /// No description provided for @errorInvalidData.
  ///
  /// In en, this message translates to:
  /// **'Some values are out of the allowed range.'**
  String get errorInvalidData;

  /// No description provided for @errorInUse.
  ///
  /// In en, this message translates to:
  /// **'It has {count} logged sets.'**
  String errorInUse(int count);

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'That item no longer exists.'**
  String get errorNotFound;

  /// No description provided for @errorStorage.
  ///
  /// In en, this message translates to:
  /// **'Could not access the local database.'**
  String get errorStorage;

  /// No description provided for @sexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get sexFemale;

  /// No description provided for @sexUnspecified.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get sexUnspecified;

  /// No description provided for @levelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get levelBeginner;

  /// No description provided for @levelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get levelIntermediate;

  /// No description provided for @levelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get levelAdvanced;

  /// No description provided for @goalStrength.
  ///
  /// In en, this message translates to:
  /// **'Get stronger'**
  String get goalStrength;

  /// No description provided for @goalMuscleGain.
  ///
  /// In en, this message translates to:
  /// **'Build muscle'**
  String get goalMuscleGain;

  /// No description provided for @goalFatLoss.
  ///
  /// In en, this message translates to:
  /// **'Lose fat'**
  String get goalFatLoss;

  /// No description provided for @goalGeneralFitness.
  ///
  /// In en, this message translates to:
  /// **'General fitness'**
  String get goalGeneralFitness;

  /// No description provided for @muscleChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get muscleChest;

  /// No description provided for @muscleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get muscleBack;

  /// No description provided for @muscleShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get muscleShoulders;

  /// No description provided for @muscleBiceps.
  ///
  /// In en, this message translates to:
  /// **'Biceps'**
  String get muscleBiceps;

  /// No description provided for @muscleTriceps.
  ///
  /// In en, this message translates to:
  /// **'Triceps'**
  String get muscleTriceps;

  /// No description provided for @muscleLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get muscleLegs;

  /// No description provided for @muscleGlutes.
  ///
  /// In en, this message translates to:
  /// **'Glutes'**
  String get muscleGlutes;

  /// No description provided for @muscleCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get muscleCore;

  /// No description provided for @muscleFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get muscleFullBody;

  /// No description provided for @muscleOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get muscleOther;

  /// No description provided for @muscleNone.
  ///
  /// In en, this message translates to:
  /// **'No muscle group'**
  String get muscleNone;

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us about you'**
  String get onboardingTitle;

  /// No description provided for @onboardingIntro.
  ///
  /// In en, this message translates to:
  /// **'Used to personalise your training. You can change it any time.'**
  String get onboardingIntro;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfile;

  /// No description provided for @birthDate.
  ///
  /// In en, this message translates to:
  /// **'Birth date'**
  String get birthDate;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose a date'**
  String get chooseDate;

  /// No description provided for @sex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get sex;

  /// No description provided for @height.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get height;

  /// No description provided for @bodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get bodyWeight;

  /// No description provided for @experience.
  ///
  /// In en, this message translates to:
  /// **'Experience'**
  String get experience;

  /// No description provided for @mainGoal.
  ///
  /// In en, this message translates to:
  /// **'Main goal'**
  String get mainGoal;

  /// No description provided for @startTraining.
  ///
  /// In en, this message translates to:
  /// **'Start training'**
  String get startTraining;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @ageAndBmi.
  ///
  /// In en, this message translates to:
  /// **'{age} years · BMI {bmi}'**
  String ageAndBmi(int age, String bmi);

  /// No description provided for @myRoutines.
  ///
  /// In en, this message translates to:
  /// **'My routines'**
  String get myRoutines;

  /// No description provided for @archivedRoutines.
  ///
  /// In en, this message translates to:
  /// **'Archived routines'**
  String get archivedRoutines;

  /// No description provided for @showArchived.
  ///
  /// In en, this message translates to:
  /// **'Show archived'**
  String get showArchived;

  /// No description provided for @routineFab.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get routineFab;

  /// No description provided for @noRoutines.
  ///
  /// In en, this message translates to:
  /// **'No routines yet. Create your first one, such as \"Push day\".'**
  String get noRoutines;

  /// No description provided for @noArchivedRoutines.
  ///
  /// In en, this message translates to:
  /// **'No archived routines.'**
  String get noArchivedRoutines;

  /// No description provided for @createRoutine.
  ///
  /// In en, this message translates to:
  /// **'Create routine'**
  String get createRoutine;

  /// No description provided for @newRoutine.
  ///
  /// In en, this message translates to:
  /// **'New routine'**
  String get newRoutine;

  /// No description provided for @editRoutine.
  ///
  /// In en, this message translates to:
  /// **'Edit routine'**
  String get editRoutine;

  /// No description provided for @exerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No exercises} =1{1 exercise} other{{count} exercises}}'**
  String exerciseCount(int count);

  /// No description provided for @routineCreated.
  ///
  /// In en, this message translates to:
  /// **'Routine created'**
  String get routineCreated;

  /// No description provided for @routineUpdated.
  ///
  /// In en, this message translates to:
  /// **'Routine updated'**
  String get routineUpdated;

  /// No description provided for @routineArchived.
  ///
  /// In en, this message translates to:
  /// **'Routine archived'**
  String get routineArchived;

  /// No description provided for @routineRestored.
  ///
  /// In en, this message translates to:
  /// **'Routine restored'**
  String get routineRestored;

  /// No description provided for @routineDeleted.
  ///
  /// In en, this message translates to:
  /// **'Routine deleted'**
  String get routineDeleted;

  /// No description provided for @deleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deleteTitle(String name);

  /// No description provided for @deleteRoutineMessage.
  ///
  /// In en, this message translates to:
  /// **'The routine and its exercises are deleted for good.'**
  String get deleteRoutineMessage;

  /// No description provided for @deleteExerciseMessage.
  ///
  /// In en, this message translates to:
  /// **'The exercise is deleted for good.'**
  String get deleteExerciseMessage;

  /// No description provided for @inUseTitle.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" has history'**
  String inUseTitle(String name);

  /// No description provided for @inUseMessage.
  ///
  /// In en, this message translates to:
  /// **'The database blocked the delete: {count} logged sets depend on it (referential integrity). Archive it to hide it and keep the history, or delete it together with all its sets.'**
  String inUseMessage(int count);

  /// No description provided for @deleteEverything.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteEverything;

  /// No description provided for @addExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get addExercise;

  /// No description provided for @editExercise.
  ///
  /// In en, this message translates to:
  /// **'Edit exercise'**
  String get editExercise;

  /// No description provided for @noExercises.
  ///
  /// In en, this message translates to:
  /// **'This routine has no exercises yet.'**
  String get noExercises;

  /// No description provided for @noArchivedExercises.
  ///
  /// In en, this message translates to:
  /// **'No archived exercises.'**
  String get noArchivedExercises;

  /// No description provided for @archivedExercises.
  ///
  /// In en, this message translates to:
  /// **'Archived exercises'**
  String get archivedExercises;

  /// No description provided for @startWorkout.
  ///
  /// In en, this message translates to:
  /// **'Start today\'s workout'**
  String get startWorkout;

  /// No description provided for @progressTooltip.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTooltip;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @exerciseNameHint.
  ///
  /// In en, this message translates to:
  /// **'Name, e.g. Bench press'**
  String get exerciseNameHint;

  /// No description provided for @muscleGroupOptional.
  ///
  /// In en, this message translates to:
  /// **'Muscle group (optional)'**
  String get muscleGroupOptional;

  /// No description provided for @targetSets.
  ///
  /// In en, this message translates to:
  /// **'Target sets'**
  String get targetSets;

  /// No description provided for @targetReps.
  ///
  /// In en, this message translates to:
  /// **'Target reps'**
  String get targetReps;

  /// No description provided for @targetLabel.
  ///
  /// In en, this message translates to:
  /// **'{sets} × {reps}'**
  String targetLabel(int sets, int reps);

  /// No description provided for @targetSetsOnly.
  ///
  /// In en, this message translates to:
  /// **'{sets} sets'**
  String targetSetsOnly(int sets);

  /// No description provided for @targetRepsOnly.
  ///
  /// In en, this message translates to:
  /// **'{reps} reps'**
  String targetRepsOnly(int reps);

  /// No description provided for @exerciseAdded.
  ///
  /// In en, this message translates to:
  /// **'Exercise added'**
  String get exerciseAdded;

  /// No description provided for @exerciseUpdated.
  ///
  /// In en, this message translates to:
  /// **'Exercise updated'**
  String get exerciseUpdated;

  /// No description provided for @exerciseArchived.
  ///
  /// In en, this message translates to:
  /// **'Exercise archived'**
  String get exerciseArchived;

  /// No description provided for @exerciseRestored.
  ///
  /// In en, this message translates to:
  /// **'Exercise restored'**
  String get exerciseRestored;

  /// No description provided for @exerciseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Exercise deleted'**
  String get exerciseDeleted;

  /// No description provided for @workoutOf.
  ///
  /// In en, this message translates to:
  /// **'Workout of {date}'**
  String workoutOf(String date);

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weight;

  /// No description provided for @reps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get reps;

  /// No description provided for @logSet.
  ///
  /// In en, this message translates to:
  /// **'Log set'**
  String get logSet;

  /// No description provided for @setLogged.
  ///
  /// In en, this message translates to:
  /// **'Set {number} logged'**
  String setLogged(int number);

  /// No description provided for @setDeleted.
  ///
  /// In en, this message translates to:
  /// **'Set {number} deleted'**
  String setDeleted(int number);

  /// No description provided for @setUpdated.
  ///
  /// In en, this message translates to:
  /// **'Set updated'**
  String get setUpdated;

  /// No description provided for @editSet.
  ///
  /// In en, this message translates to:
  /// **'Edit set {number}'**
  String editSet(int number);

  /// No description provided for @deleteSet.
  ///
  /// In en, this message translates to:
  /// **'Delete set {number}'**
  String deleteSet(int number);

  /// No description provided for @noExercisesWorkout.
  ///
  /// In en, this message translates to:
  /// **'Add exercises to this routine first.'**
  String get noExercisesWorkout;

  /// No description provided for @targetPrefix.
  ///
  /// In en, this message translates to:
  /// **'Target: {target}'**
  String targetPrefix(String target);

  /// No description provided for @bestOneRepMax.
  ///
  /// In en, this message translates to:
  /// **'Best estimated 1RM'**
  String get bestOneRepMax;

  /// No description provided for @changeSinceFirst.
  ///
  /// In en, this message translates to:
  /// **'Change since first day'**
  String get changeSinceFirst;

  /// No description provided for @trainingDays.
  ///
  /// In en, this message translates to:
  /// **'Training days'**
  String get trainingDays;

  /// No description provided for @oneRepMaxPerDay.
  ///
  /// In en, this message translates to:
  /// **'Estimated 1-rep max per day'**
  String get oneRepMaxPerDay;

  /// No description provided for @epleyNote.
  ///
  /// In en, this message translates to:
  /// **'Estimate uses the Epley formula: weight × (1 + reps / 30).'**
  String get epleyNote;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @topSet.
  ///
  /// In en, this message translates to:
  /// **'Top set'**
  String get topSet;

  /// No description provided for @estimated1rm.
  ///
  /// In en, this message translates to:
  /// **'Est. 1RM'**
  String get estimated1rm;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @noSetsForExercise.
  ///
  /// In en, this message translates to:
  /// **'No sets logged for this exercise yet.'**
  String get noSetsForExercise;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// No description provided for @last30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get last30Days;

  /// No description provided for @last90Days.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get last90Days;

  /// No description provided for @lastYear.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get lastYear;

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @customRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range…'**
  String get customRange;

  /// No description provided for @routine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get routine;

  /// No description provided for @allRoutines.
  ///
  /// In en, this message translates to:
  /// **'All routines'**
  String get allRoutines;

  /// No description provided for @exercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get exercise;

  /// No description provided for @allExercises.
  ///
  /// In en, this message translates to:
  /// **'All exercises'**
  String get allExercises;

  /// No description provided for @muscleGroup.
  ///
  /// In en, this message translates to:
  /// **'Muscle group'**
  String get muscleGroup;

  /// No description provided for @allMuscleGroups.
  ///
  /// In en, this message translates to:
  /// **'All muscle groups'**
  String get allMuscleGroups;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @archivedTag.
  ///
  /// In en, this message translates to:
  /// **'archived'**
  String get archivedTag;

  /// No description provided for @statsSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get statsSets;

  /// No description provided for @statsReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get statsReps;

  /// No description provided for @statsVolume.
  ///
  /// In en, this message translates to:
  /// **'Total volume'**
  String get statsVolume;

  /// No description provided for @statsAvgVolume.
  ///
  /// In en, this message translates to:
  /// **'Avg volume / session'**
  String get statsAvgVolume;

  /// No description provided for @statsAvgSets.
  ///
  /// In en, this message translates to:
  /// **'Avg sets / session'**
  String get statsAvgSets;

  /// No description provided for @statsStreak.
  ///
  /// In en, this message translates to:
  /// **'Week streak'**
  String get statsStreak;

  /// No description provided for @statsWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String statsWeeks(int count);

  /// No description provided for @chartOverTime.
  ///
  /// In en, this message translates to:
  /// **'Progress over time'**
  String get chartOverTime;

  /// No description provided for @metric.
  ///
  /// In en, this message translates to:
  /// **'Metric'**
  String get metric;

  /// No description provided for @groupBy.
  ///
  /// In en, this message translates to:
  /// **'Group by'**
  String get groupBy;

  /// No description provided for @groupDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get groupDay;

  /// No description provided for @groupWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get groupWeek;

  /// No description provided for @groupMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get groupMonth;

  /// No description provided for @chartOneRepMax.
  ///
  /// In en, this message translates to:
  /// **'Estimated 1RM progress'**
  String get chartOneRepMax;

  /// No description provided for @chooseExercise.
  ///
  /// In en, this message translates to:
  /// **'Choose an exercise'**
  String get chooseExercise;

  /// No description provided for @chartMuscleGroups.
  ///
  /// In en, this message translates to:
  /// **'Distribution by muscle group'**
  String get chartMuscleGroups;

  /// No description provided for @chartWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Training days by weekday'**
  String get chartWeekdays;

  /// No description provided for @chartTopExercises.
  ///
  /// In en, this message translates to:
  /// **'Top exercises'**
  String get chartTopExercises;

  /// No description provided for @rankBy.
  ///
  /// In en, this message translates to:
  /// **'Rank by'**
  String get rankBy;

  /// No description provided for @rankOneRepMax.
  ///
  /// In en, this message translates to:
  /// **'Best 1RM'**
  String get rankOneRepMax;

  /// No description provided for @topN.
  ///
  /// In en, this message translates to:
  /// **'Top {count}'**
  String topN(int count);

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No sets in this selection. Log a workout or load the sample data in Settings.'**
  String get noData;

  /// No description provided for @noDataExercise.
  ///
  /// In en, this message translates to:
  /// **'No sets of this exercise in the period.'**
  String get noDataExercise;

  /// No description provided for @reportType.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportType;

  /// No description provided for @reportSetLog.
  ///
  /// In en, this message translates to:
  /// **'Set log'**
  String get reportSetLog;

  /// No description provided for @reportByExercise.
  ///
  /// In en, this message translates to:
  /// **'Summary by exercise'**
  String get reportByExercise;

  /// No description provided for @reportByPeriod.
  ///
  /// In en, this message translates to:
  /// **'Summary by period'**
  String get reportByPeriod;

  /// No description provided for @reportRecords.
  ///
  /// In en, this message translates to:
  /// **'Personal records'**
  String get reportRecords;

  /// No description provided for @reportSetLogInfo.
  ///
  /// In en, this message translates to:
  /// **'Every logged set, one row each.'**
  String get reportSetLogInfo;

  /// No description provided for @reportByExerciseInfo.
  ///
  /// In en, this message translates to:
  /// **'Days, sets, reps, volume and best lifts per exercise.'**
  String get reportByExerciseInfo;

  /// No description provided for @reportByPeriodInfo.
  ///
  /// In en, this message translates to:
  /// **'Your training grouped by day, week or month.'**
  String get reportByPeriodInfo;

  /// No description provided for @reportRecordsInfo.
  ///
  /// In en, this message translates to:
  /// **'Heaviest weight and best estimated 1RM per exercise, with dates.'**
  String get reportRecordsInfo;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @order.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get order;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @ascending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get ascending;

  /// No description provided for @descending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get descending;

  /// No description provided for @rowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row} other{{count} rows}}'**
  String rowCount(int count);

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @copyCsv.
  ///
  /// In en, this message translates to:
  /// **'Copy as CSV'**
  String get copyCsv;

  /// No description provided for @csvCopied.
  ///
  /// In en, this message translates to:
  /// **'Report copied as CSV. Paste it into Excel or Google Sheets.'**
  String get csvCopied;

  /// No description provided for @colDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get colDate;

  /// No description provided for @colPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get colPeriod;

  /// No description provided for @colRoutine.
  ///
  /// In en, this message translates to:
  /// **'Routine'**
  String get colRoutine;

  /// No description provided for @colExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get colExercise;

  /// No description provided for @colMuscleGroup.
  ///
  /// In en, this message translates to:
  /// **'Muscle group'**
  String get colMuscleGroup;

  /// No description provided for @colSetNumber.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get colSetNumber;

  /// No description provided for @colWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get colWeight;

  /// No description provided for @colReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get colReps;

  /// No description provided for @colVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get colVolume;

  /// No description provided for @colSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get colSets;

  /// No description provided for @colDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get colDays;

  /// No description provided for @colTopWeight.
  ///
  /// In en, this message translates to:
  /// **'Top weight'**
  String get colTopWeight;

  /// No description provided for @colTopWeightDate.
  ///
  /// In en, this message translates to:
  /// **'Top weight date'**
  String get colTopWeightDate;

  /// No description provided for @colBestOneRepMax.
  ///
  /// In en, this message translates to:
  /// **'Best est. 1RM'**
  String get colBestOneRepMax;

  /// No description provided for @colBestOneRepMaxDate.
  ///
  /// In en, this message translates to:
  /// **'1RM date'**
  String get colBestOneRepMaxDate;

  /// No description provided for @weekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String weekOf(String date);

  /// No description provided for @profileSection.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileSection;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get languageSystem;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// No description provided for @weightUnit.
  ///
  /// In en, this message translates to:
  /// **'Weight unit'**
  String get weightUnit;

  /// No description provided for @databaseSection.
  ///
  /// In en, this message translates to:
  /// **'Local database (SQLite)'**
  String get databaseSection;

  /// No description provided for @databaseInfo.
  ///
  /// In en, this message translates to:
  /// **'Everything is stored on this device in related tables.'**
  String get databaseInfo;

  /// No description provided for @tableRows.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 row} other{{count} rows}}'**
  String tableRows(int count);

  /// No description provided for @tableProfile.
  ///
  /// In en, this message translates to:
  /// **'profile — your profile'**
  String get tableProfile;

  /// No description provided for @tableRoutines.
  ///
  /// In en, this message translates to:
  /// **'routines — training plans'**
  String get tableRoutines;

  /// No description provided for @tableExercises.
  ///
  /// In en, this message translates to:
  /// **'exercises — exercises of each routine'**
  String get tableExercises;

  /// No description provided for @tableSets.
  ///
  /// In en, this message translates to:
  /// **'workout_sets — every set lifted'**
  String get tableSets;

  /// No description provided for @loadSampleData.
  ///
  /// In en, this message translates to:
  /// **'Load sample data'**
  String get loadSampleData;

  /// No description provided for @loadSampleDataInfo.
  ///
  /// In en, this message translates to:
  /// **'Adds 3 routines and 8 weeks of workouts to try the statistics and reports.'**
  String get loadSampleDataInfo;

  /// No description provided for @sampleDataLoaded.
  ///
  /// In en, this message translates to:
  /// **'Sample data loaded'**
  String get sampleDataLoaded;

  /// No description provided for @deleteAllData.
  ///
  /// In en, this message translates to:
  /// **'Delete all data'**
  String get deleteAllData;

  /// No description provided for @deleteAllDataMessage.
  ///
  /// In en, this message translates to:
  /// **'Every routine, exercise, set, your profile and your training data are deleted from this device. This cannot be undone.'**
  String get deleteAllDataMessage;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'Personal gym tracker. Works offline; your data never leaves this device.'**
  String get aboutText;

  /// No description provided for @trainingProfile.
  ///
  /// In en, this message translates to:
  /// **'Training profile'**
  String get trainingProfile;

  /// No description provided for @tpIntro.
  ///
  /// In en, this message translates to:
  /// **'A few questions so the app can tailor your plan. It takes about two minutes.'**
  String get tpIntro;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get finish;

  /// No description provided for @stepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @tpStepLifestyle.
  ///
  /// In en, this message translates to:
  /// **'Your day'**
  String get tpStepLifestyle;

  /// No description provided for @tpStepLifestyleInfo.
  ///
  /// In en, this message translates to:
  /// **'Work, sleep and everyday movement change how much training you can recover from.'**
  String get tpStepLifestyleInfo;

  /// No description provided for @tpStepAvailability.
  ///
  /// In en, this message translates to:
  /// **'Your time'**
  String get tpStepAvailability;

  /// No description provided for @tpStepAvailabilityInfo.
  ///
  /// In en, this message translates to:
  /// **'Choose the days you can train and how long you have.'**
  String get tpStepAvailabilityInfo;

  /// No description provided for @tpStepHealth.
  ///
  /// In en, this message translates to:
  /// **'Experience and health'**
  String get tpStepHealth;

  /// No description provided for @tpStepHealthInfo.
  ///
  /// In en, this message translates to:
  /// **'So the plan matches your level and protects what hurts.'**
  String get tpStepHealthInfo;

  /// No description provided for @tpStepStrength.
  ///
  /// In en, this message translates to:
  /// **'Your strength'**
  String get tpStepStrength;

  /// No description provided for @workSchedule.
  ///
  /// In en, this message translates to:
  /// **'Work schedule'**
  String get workSchedule;

  /// No description provided for @scheduleDay.
  ///
  /// In en, this message translates to:
  /// **'Daytime'**
  String get scheduleDay;

  /// No description provided for @scheduleNight.
  ///
  /// In en, this message translates to:
  /// **'Night shift'**
  String get scheduleNight;

  /// No description provided for @scheduleRotating.
  ///
  /// In en, this message translates to:
  /// **'Rotating shifts'**
  String get scheduleRotating;

  /// No description provided for @scheduleFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get scheduleFlexible;

  /// No description provided for @scheduleNone.
  ///
  /// In en, this message translates to:
  /// **'I don\'t work'**
  String get scheduleNone;

  /// No description provided for @occupationActivity.
  ///
  /// In en, this message translates to:
  /// **'At work you are mostly…'**
  String get occupationActivity;

  /// No description provided for @occupationSedentary.
  ///
  /// In en, this message translates to:
  /// **'Sitting'**
  String get occupationSedentary;

  /// No description provided for @occupationStanding.
  ///
  /// In en, this message translates to:
  /// **'Standing or walking'**
  String get occupationStanding;

  /// No description provided for @occupationPhysical.
  ///
  /// In en, this message translates to:
  /// **'Doing physical work'**
  String get occupationPhysical;

  /// No description provided for @workHours.
  ///
  /// In en, this message translates to:
  /// **'Work or study hours per week'**
  String get workHours;

  /// No description provided for @hoursPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{count} h / week'**
  String hoursPerWeek(int count);

  /// No description provided for @sleepHours.
  ///
  /// In en, this message translates to:
  /// **'Sleep per night'**
  String get sleepHours;

  /// No description provided for @hoursValue.
  ///
  /// In en, this message translates to:
  /// **'{value} h'**
  String hoursValue(String value);

  /// No description provided for @dailySteps.
  ///
  /// In en, this message translates to:
  /// **'Steps per day (average)'**
  String get dailySteps;

  /// No description provided for @dailyStepsHint.
  ///
  /// In en, this message translates to:
  /// **'Not sure? Your phone\'s health app shows it.'**
  String get dailyStepsHint;

  /// No description provided for @stepsValue.
  ///
  /// In en, this message translates to:
  /// **'{value} steps'**
  String stepsValue(String value);

  /// No description provided for @availableDays.
  ///
  /// In en, this message translates to:
  /// **'Days you can train'**
  String get availableDays;

  /// No description provided for @errPickDay.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day'**
  String get errPickDay;

  /// No description provided for @sessionLength.
  ///
  /// In en, this message translates to:
  /// **'Time per session'**
  String get sessionLength;

  /// No description provided for @minutesValue.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesValue(int count);

  /// No description provided for @weeklySummary.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}} · {minutes} min per week'**
  String weeklySummary(int days, int minutes);

  /// No description provided for @levelBeginnerInfo.
  ///
  /// In en, this message translates to:
  /// **'New to the gym, or under 6 months of regular training'**
  String get levelBeginnerInfo;

  /// No description provided for @levelIntermediateInfo.
  ///
  /// In en, this message translates to:
  /// **'6 months to 2 years of regular training'**
  String get levelIntermediateInfo;

  /// No description provided for @levelAdvancedInfo.
  ///
  /// In en, this message translates to:
  /// **'Over 2 years, you know your lifts well'**
  String get levelAdvancedInfo;

  /// No description provided for @injuries.
  ///
  /// In en, this message translates to:
  /// **'Injuries or pain'**
  String get injuries;

  /// No description provided for @injuriesInfo.
  ///
  /// In en, this message translates to:
  /// **'Select any area that hurts or limits you. Leave empty if none.'**
  String get injuriesInfo;

  /// No description provided for @severity.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get severity;

  /// No description provided for @severityMild.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get severityMild;

  /// No description provided for @severityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get severityModerate;

  /// No description provided for @severitySevere.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get severitySevere;

  /// No description provided for @injuryNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get injuryNotes;

  /// No description provided for @areaNeck.
  ///
  /// In en, this message translates to:
  /// **'Neck'**
  String get areaNeck;

  /// No description provided for @areaShoulder.
  ///
  /// In en, this message translates to:
  /// **'Shoulder'**
  String get areaShoulder;

  /// No description provided for @areaElbow.
  ///
  /// In en, this message translates to:
  /// **'Elbow'**
  String get areaElbow;

  /// No description provided for @areaWrist.
  ///
  /// In en, this message translates to:
  /// **'Wrist'**
  String get areaWrist;

  /// No description provided for @areaUpperBack.
  ///
  /// In en, this message translates to:
  /// **'Upper back'**
  String get areaUpperBack;

  /// No description provided for @areaLowerBack.
  ///
  /// In en, this message translates to:
  /// **'Lower back'**
  String get areaLowerBack;

  /// No description provided for @areaHip.
  ///
  /// In en, this message translates to:
  /// **'Hip'**
  String get areaHip;

  /// No description provided for @areaKnee.
  ///
  /// In en, this message translates to:
  /// **'Knee'**
  String get areaKnee;

  /// No description provided for @areaAnkle.
  ///
  /// In en, this message translates to:
  /// **'Ankle'**
  String get areaAnkle;

  /// No description provided for @areaOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get areaOther;

  /// No description provided for @activities.
  ///
  /// In en, this message translates to:
  /// **'Sports and cardio you enjoy'**
  String get activities;

  /// No description provided for @activitiesInfo.
  ///
  /// In en, this message translates to:
  /// **'Optional. Used to suggest cardio you will actually do.'**
  String get activitiesInfo;

  /// No description provided for @kindCardio.
  ///
  /// In en, this message translates to:
  /// **'Cardio'**
  String get kindCardio;

  /// No description provided for @kindSport.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get kindSport;

  /// No description provided for @activityWalking.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get activityWalking;

  /// No description provided for @activityRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get activityRunning;

  /// No description provided for @activityCycling.
  ///
  /// In en, this message translates to:
  /// **'Cycling'**
  String get activityCycling;

  /// No description provided for @activitySwimming.
  ///
  /// In en, this message translates to:
  /// **'Swimming'**
  String get activitySwimming;

  /// No description provided for @activityRowing.
  ///
  /// In en, this message translates to:
  /// **'Rowing'**
  String get activityRowing;

  /// No description provided for @activityElliptical.
  ///
  /// In en, this message translates to:
  /// **'Elliptical'**
  String get activityElliptical;

  /// No description provided for @activityJumpRope.
  ///
  /// In en, this message translates to:
  /// **'Jump rope'**
  String get activityJumpRope;

  /// No description provided for @activityHiking.
  ///
  /// In en, this message translates to:
  /// **'Hiking'**
  String get activityHiking;

  /// No description provided for @activityFootball.
  ///
  /// In en, this message translates to:
  /// **'Football'**
  String get activityFootball;

  /// No description provided for @activityBasketball.
  ///
  /// In en, this message translates to:
  /// **'Basketball'**
  String get activityBasketball;

  /// No description provided for @activityVolleyball.
  ///
  /// In en, this message translates to:
  /// **'Volleyball'**
  String get activityVolleyball;

  /// No description provided for @activityTennis.
  ///
  /// In en, this message translates to:
  /// **'Tennis'**
  String get activityTennis;

  /// No description provided for @activityMartialArts.
  ///
  /// In en, this message translates to:
  /// **'Martial arts'**
  String get activityMartialArts;

  /// No description provided for @activityDancing.
  ///
  /// In en, this message translates to:
  /// **'Dancing'**
  String get activityDancing;

  /// No description provided for @activityYoga.
  ///
  /// In en, this message translates to:
  /// **'Yoga'**
  String get activityYoga;

  /// No description provided for @movementSquat.
  ///
  /// In en, this message translates to:
  /// **'Squat'**
  String get movementSquat;

  /// No description provided for @movementBenchPress.
  ///
  /// In en, this message translates to:
  /// **'Bench press'**
  String get movementBenchPress;

  /// No description provided for @movementDeadlift.
  ///
  /// In en, this message translates to:
  /// **'Deadlift'**
  String get movementDeadlift;

  /// No description provided for @movementOverheadPress.
  ///
  /// In en, this message translates to:
  /// **'Overhead press'**
  String get movementOverheadPress;

  /// No description provided for @movementBarbellRow.
  ///
  /// In en, this message translates to:
  /// **'Barbell row'**
  String get movementBarbellRow;

  /// No description provided for @movementGobletSquat.
  ///
  /// In en, this message translates to:
  /// **'Goblet squat'**
  String get movementGobletSquat;

  /// No description provided for @movementDumbbellBenchPress.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell bench press'**
  String get movementDumbbellBenchPress;

  /// No description provided for @movementDumbbellRomanianDeadlift.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell Romanian deadlift'**
  String get movementDumbbellRomanianDeadlift;

  /// No description provided for @movementDumbbellShoulderPress.
  ///
  /// In en, this message translates to:
  /// **'Dumbbell shoulder press'**
  String get movementDumbbellShoulderPress;

  /// No description provided for @movementDumbbellRow.
  ///
  /// In en, this message translates to:
  /// **'One-arm dumbbell row'**
  String get movementDumbbellRow;

  /// No description provided for @strengthLiftsInfo.
  ///
  /// In en, this message translates to:
  /// **'Enter a recent working set for the lifts you do: a weight and the reps you can do with good form. Skip the ones you don\'t do.'**
  String get strengthLiftsInfo;

  /// No description provided for @errAtLeastOneLift.
  ///
  /// In en, this message translates to:
  /// **'Fill in at least one movement'**
  String get errAtLeastOneLift;

  /// No description provided for @errFillBoth.
  ///
  /// In en, this message translates to:
  /// **'Enter both weight and reps'**
  String get errFillBoth;

  /// No description provided for @estimatedOneRepMax.
  ///
  /// In en, this message translates to:
  /// **'Est. 1RM {value}'**
  String estimatedOneRepMax(String value);

  /// No description provided for @accessoriesInfo.
  ///
  /// In en, this message translates to:
  /// **'Accessory exercises will start at a moderate-light weight. You can mark them as too light or too heavy later.'**
  String get accessoriesInfo;

  /// No description provided for @calibrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Calibration session'**
  String get calibrationTitle;

  /// No description provided for @calibrationIntro.
  ///
  /// In en, this message translates to:
  /// **'Instead of guessing your strength, your first session is a light test of five movements. For each one: warm up, pick a weight that feels easy, do {reps} slow reps and tell us how many more you could have done.'**
  String calibrationIntro(int reps);

  /// No description provided for @calibrationSafety.
  ///
  /// In en, this message translates to:
  /// **'Never test your maximum. Stop if anything hurts.'**
  String get calibrationSafety;

  /// No description provided for @calibrationPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan my calibration session'**
  String get calibrationPlan;

  /// No description provided for @calibrationRecord.
  ///
  /// In en, this message translates to:
  /// **'Record calibration'**
  String get calibrationRecord;

  /// No description provided for @calibrationRecordInfo.
  ///
  /// In en, this message translates to:
  /// **'Fill in what you did. Skip a movement if you could not do it.'**
  String get calibrationRecordInfo;

  /// No description provided for @perDumbbell.
  ///
  /// In en, this message translates to:
  /// **'per dumbbell'**
  String get perDumbbell;

  /// No description provided for @rirQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many more reps could you have done?'**
  String get rirQuestion;

  /// No description provided for @rirTooClose.
  ///
  /// In en, this message translates to:
  /// **'That was close to your limit. The plan will start lighter.'**
  String get rirTooClose;

  /// No description provided for @calibrationSaved.
  ///
  /// In en, this message translates to:
  /// **'Calibration saved: your strength baseline is ready.'**
  String get calibrationSaved;

  /// No description provided for @calibrationDone.
  ///
  /// In en, this message translates to:
  /// **'Calibrated on {date}'**
  String calibrationDone(String date);

  /// No description provided for @tpBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your training profile'**
  String get tpBannerTitle;

  /// No description provided for @tpBannerText.
  ///
  /// In en, this message translates to:
  /// **'Two minutes of questions so the app can classify you and predict your progress.'**
  String get tpBannerText;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @calibrationBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Calibration pending'**
  String get calibrationBannerTitle;

  /// No description provided for @calibrationBannerText.
  ///
  /// In en, this message translates to:
  /// **'Do the light test session, then record how it went.'**
  String get calibrationBannerText;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get record;

  /// No description provided for @tpNotAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not completed yet'**
  String get tpNotAnswered;

  /// No description provided for @tpSaved.
  ///
  /// In en, this message translates to:
  /// **'Training profile saved'**
  String get tpSaved;

  /// No description provided for @injuryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No injuries} =1{1 injury} other{{count} injuries}}'**
  String injuryCount(int count);

  /// No description provided for @navCoach.
  ///
  /// In en, this message translates to:
  /// **'Coach'**
  String get navCoach;

  /// No description provided for @coachToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get coachToday;

  /// No description provided for @coachCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get coachCalendar;

  /// No description provided for @coachProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get coachProgress;

  /// No description provided for @coachPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get coachPlan;

  /// No description provided for @coachNeedsProfile.
  ///
  /// In en, this message translates to:
  /// **'Answer the training questionnaire so the coach can build your plan.'**
  String get coachNeedsProfile;

  /// No description provided for @coachNoPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Your personalised plan'**
  String get coachNoPlanTitle;

  /// No description provided for @coachNoPlanText.
  ///
  /// In en, this message translates to:
  /// **'The coach combines your schedule, sleep, steps, injuries, strength and goal into a science-based weekly plan with sets, reps and weights.'**
  String get coachNoPlanText;

  /// No description provided for @generatePlan.
  ///
  /// In en, this message translates to:
  /// **'Generate my plan'**
  String get generatePlan;

  /// No description provided for @regeneratePlan.
  ///
  /// In en, this message translates to:
  /// **'Generate a new plan'**
  String get regeneratePlan;

  /// No description provided for @planPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your new plan'**
  String get planPreviewTitle;

  /// No description provided for @usePlan.
  ///
  /// In en, this message translates to:
  /// **'Use this plan'**
  String get usePlan;

  /// No description provided for @replacePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your current plan?'**
  String get replacePlanTitle;

  /// No description provided for @replacePlanMessage.
  ///
  /// In en, this message translates to:
  /// **'Its routines are archived; your history, calendar and statistics are kept.'**
  String get replacePlanMessage;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @planSaved.
  ///
  /// In en, this message translates to:
  /// **'Your plan is ready. Let\'s go!'**
  String get planSaved;

  /// No description provided for @yourProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get yourProfile;

  /// No description provided for @classLabel.
  ///
  /// In en, this message translates to:
  /// **'{level} with {time} and {fatigue}'**
  String classLabel(String level, String time, String fatigue);

  /// No description provided for @timeLow.
  ///
  /// In en, this message translates to:
  /// **'little time'**
  String get timeLow;

  /// No description provided for @timeMedium.
  ///
  /// In en, this message translates to:
  /// **'some time'**
  String get timeMedium;

  /// No description provided for @timeHigh.
  ///
  /// In en, this message translates to:
  /// **'plenty of time'**
  String get timeHigh;

  /// No description provided for @fatigueLow.
  ///
  /// In en, this message translates to:
  /// **'low fatigue'**
  String get fatigueLow;

  /// No description provided for @fatigueMedium.
  ///
  /// In en, this message translates to:
  /// **'moderate fatigue'**
  String get fatigueMedium;

  /// No description provided for @fatigueHigh.
  ///
  /// In en, this message translates to:
  /// **'high fatigue'**
  String get fatigueHigh;

  /// No description provided for @splitFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get splitFullBody;

  /// No description provided for @splitUpperLower.
  ///
  /// In en, this message translates to:
  /// **'Upper / lower'**
  String get splitUpperLower;

  /// No description provided for @splitPpl.
  ///
  /// In en, this message translates to:
  /// **'Push / pull / legs'**
  String get splitPpl;

  /// No description provided for @splitPplUpperLower.
  ///
  /// In en, this message translates to:
  /// **'Push / pull / legs + upper / lower'**
  String get splitPplUpperLower;

  /// No description provided for @daysPerWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day a week} other{{count} days a week}}'**
  String daysPerWeek(int count);

  /// No description provided for @dayFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get dayFullBody;

  /// No description provided for @dayUpper.
  ///
  /// In en, this message translates to:
  /// **'Upper'**
  String get dayUpper;

  /// No description provided for @dayLower.
  ///
  /// In en, this message translates to:
  /// **'Lower'**
  String get dayLower;

  /// No description provided for @dayPush.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get dayPush;

  /// No description provided for @dayPull.
  ///
  /// In en, this message translates to:
  /// **'Pull'**
  String get dayPull;

  /// No description provided for @dayLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get dayLegs;

  /// No description provided for @bodyweight.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight'**
  String get bodyweight;

  /// No description provided for @startLight.
  ///
  /// In en, this message translates to:
  /// **'Start light'**
  String get startLight;

  /// No description provided for @restSeconds.
  ///
  /// In en, this message translates to:
  /// **'Rest {seconds} s'**
  String restSeconds(int seconds);

  /// No description provided for @cautionArea.
  ///
  /// In en, this message translates to:
  /// **'Take care: {area}'**
  String cautionArea(String area);

  /// No description provided for @classifiedByNetwork.
  ///
  /// In en, this message translates to:
  /// **'Neural network'**
  String get classifiedByNetwork;

  /// No description provided for @networkConfidence.
  ///
  /// In en, this message translates to:
  /// **'Neural network · {percent}% sure'**
  String networkConfidence(String percent);

  /// No description provided for @stepsGoal.
  ///
  /// In en, this message translates to:
  /// **'Walk {steps} steps'**
  String stepsGoal(String steps);

  /// No description provided for @yourWeek.
  ///
  /// In en, this message translates to:
  /// **'Your week'**
  String get yourWeek;

  /// No description provided for @strengthSessions.
  ///
  /// In en, this message translates to:
  /// **'Strength sessions'**
  String get strengthSessions;

  /// No description provided for @cardioSessions.
  ///
  /// In en, this message translates to:
  /// **'Cardio and sports'**
  String get cardioSessions;

  /// No description provided for @energyTitle.
  ///
  /// In en, this message translates to:
  /// **'Energy (estimate)'**
  String get energyTitle;

  /// No description provided for @maintenanceKcal.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get maintenanceKcal;

  /// No description provided for @targetKcal.
  ///
  /// In en, this message translates to:
  /// **'Suggested intake'**
  String get targetKcal;

  /// No description provided for @proteinLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get proteinLabel;

  /// No description provided for @kcalPerDay.
  ///
  /// In en, this message translates to:
  /// **'{value} kcal/day'**
  String kcalPerDay(String value);

  /// No description provided for @gramsPerDay.
  ///
  /// In en, this message translates to:
  /// **'{value} g/day'**
  String gramsPerDay(String value);

  /// No description provided for @balanceDeficit.
  ///
  /// In en, this message translates to:
  /// **'Deficit of {value} kcal/day'**
  String balanceDeficit(String value);

  /// No description provided for @balanceSurplus.
  ///
  /// In en, this message translates to:
  /// **'Surplus of {value} kcal/day'**
  String balanceSurplus(String value);

  /// No description provided for @balanceMaintain.
  ///
  /// In en, this message translates to:
  /// **'Maintenance calories'**
  String get balanceMaintain;

  /// No description provided for @whyThisPlan.
  ///
  /// In en, this message translates to:
  /// **'Why this plan'**
  String get whyThisPlan;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Estimates for healthy adults, not medical or nutritional advice. If you have a health condition, check with a professional.'**
  String get disclaimer;

  /// No description provided for @reasonFrequency.
  ///
  /// In en, this message translates to:
  /// **'{days} strength days: every muscle is trained about twice a week, which builds more muscle than once a week.'**
  String reasonFrequency(int days);

  /// No description provided for @reasonFatigueReduced.
  ///
  /// In en, this message translates to:
  /// **'One day less than you have available: with short sleep or long workdays, recovery is the limit.'**
  String get reasonFatigueReduced;

  /// No description provided for @reasonLevelCap.
  ///
  /// In en, this message translates to:
  /// **'{days} days is the right amount for your level; more would add fatigue faster than results.'**
  String reasonLevelCap(int days);

  /// No description provided for @reasonTime.
  ///
  /// In en, this message translates to:
  /// **'Short sessions: the most important exercises go first, so nothing essential is cut.'**
  String get reasonTime;

  /// No description provided for @reasonRepsStrength.
  ///
  /// In en, this message translates to:
  /// **'Heavy sets of 4–6 reps on the big lifts build strength; 8–10 on accessories.'**
  String get reasonRepsStrength;

  /// No description provided for @reasonRepsMuscle.
  ///
  /// In en, this message translates to:
  /// **'6–10 reps on compounds and 10–15 on accessories: muscle grows across a wide range of loads when sets end close to failure.'**
  String get reasonRepsMuscle;

  /// No description provided for @reasonRepsFatLoss.
  ///
  /// In en, this message translates to:
  /// **'8–15 reps with shorter rests: you keep your muscle while eating less and work more per minute.'**
  String get reasonRepsFatLoss;

  /// No description provided for @reasonRepsGeneral.
  ///
  /// In en, this message translates to:
  /// **'8–15 reps with moderate weights: safe, effective and easy to recover from.'**
  String get reasonRepsGeneral;

  /// No description provided for @reasonStartingWeights.
  ///
  /// In en, this message translates to:
  /// **'Starting weights come from your lifts, leaving 2–3 reps in reserve; accessories start medium-low. Mark them too light or too heavy and the next session adjusts.'**
  String get reasonStartingWeights;

  /// No description provided for @reasonCalibration.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t calibrated yet: start light (a weight you could lift 3 more times) and the weights you record become your baseline.'**
  String get reasonCalibration;

  /// No description provided for @reasonProgression.
  ///
  /// In en, this message translates to:
  /// **'Double progression: when you reach the top of the rep range in every set, the weight goes up one step.'**
  String get reasonProgression;

  /// No description provided for @reasonInjuryAvoided.
  ///
  /// In en, this message translates to:
  /// **'Exercises that load your {area} were replaced or removed.'**
  String reasonInjuryAvoided(String area);

  /// No description provided for @reasonInjuryCaution.
  ///
  /// In en, this message translates to:
  /// **'Mild injury ({area}): those exercises stay, marked with a warning. Stop if it hurts.'**
  String reasonInjuryCaution(String area);

  /// No description provided for @reasonSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps: from {current} to {target} a day. The benefit levels off around 8,000–10,000 a day under 60, and 6,000–8,000 from 60.'**
  String reasonSteps(String current, String target);

  /// No description provided for @reasonCardio.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min of cardio a week with the activities you enjoy; with your steps it adds up towards the 150–300 min of weekly activity adults need.'**
  String reasonCardio(int minutes);

  /// No description provided for @reasonEnergy.
  ///
  /// In en, this message translates to:
  /// **'Calories: resting expenditure (Mifflin–St Jeor) plus your steps, work and training. The weight forecast is recalculated every week as your weight changes.'**
  String get reasonEnergy;

  /// No description provided for @reasonProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein around 1.6 g per kg a day supports the muscle you build training.'**
  String get reasonProtein;

  /// No description provided for @quote0.
  ///
  /// In en, this message translates to:
  /// **'Small steps every day add up to big changes.'**
  String get quote0;

  /// No description provided for @quote1.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have to be great to start, but you have to start to be great.'**
  String get quote1;

  /// No description provided for @quote2.
  ///
  /// In en, this message translates to:
  /// **'The best workout is the one you actually do.'**
  String get quote2;

  /// No description provided for @quote3.
  ///
  /// In en, this message translates to:
  /// **'Consistency beats intensity.'**
  String get quote3;

  /// No description provided for @quote4.
  ///
  /// In en, this message translates to:
  /// **'Your future self is watching. Make them proud.'**
  String get quote4;

  /// No description provided for @quote5.
  ///
  /// In en, this message translates to:
  /// **'One more rep. One more day. One more step.'**
  String get quote5;

  /// No description provided for @quote6.
  ///
  /// In en, this message translates to:
  /// **'Progress, not perfection.'**
  String get quote6;

  /// No description provided for @quote7.
  ///
  /// In en, this message translates to:
  /// **'Strong is built one session at a time.'**
  String get quote7;

  /// No description provided for @quote8.
  ///
  /// In en, this message translates to:
  /// **'Rest when you need to, but never quit.'**
  String get quote8;

  /// No description provided for @quote9.
  ///
  /// In en, this message translates to:
  /// **'Discipline is choosing what you want most over what you want now.'**
  String get quote9;

  /// No description provided for @quote10.
  ///
  /// In en, this message translates to:
  /// **'Every expert was once a beginner.'**
  String get quote10;

  /// No description provided for @quote11.
  ///
  /// In en, this message translates to:
  /// **'Show up today. Tomorrow will thank you.'**
  String get quote11;

  /// No description provided for @quote12.
  ///
  /// In en, this message translates to:
  /// **'Motivation starts you; habit keeps you going.'**
  String get quote12;

  /// No description provided for @quote13.
  ///
  /// In en, this message translates to:
  /// **'The hardest part is walking through the door.'**
  String get quote13;

  /// No description provided for @quote14.
  ///
  /// In en, this message translates to:
  /// **'Your only competition is who you were yesterday.'**
  String get quote14;

  /// No description provided for @quote15.
  ///
  /// In en, this message translates to:
  /// **'A missed day is a pause, not the end.'**
  String get quote15;

  /// No description provided for @quote16.
  ///
  /// In en, this message translates to:
  /// **'Fall in love with the process and the results will follow.'**
  String get quote16;

  /// No description provided for @quote17.
  ///
  /// In en, this message translates to:
  /// **'Sweat now, smile later.'**
  String get quote17;

  /// No description provided for @quote18.
  ///
  /// In en, this message translates to:
  /// **'You are stronger than your excuses.'**
  String get quote18;

  /// No description provided for @quote19.
  ///
  /// In en, this message translates to:
  /// **'Today counts. Make it a good one.'**
  String get quote19;

  /// No description provided for @todaySession.
  ///
  /// In en, this message translates to:
  /// **'Today: {title}'**
  String todaySession(String title);

  /// No description provided for @restDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get restDay;

  /// No description provided for @restDayText.
  ///
  /// In en, this message translates to:
  /// **'Recovery is part of the plan. Hit your steps and come back stronger.'**
  String get restDayText;

  /// No description provided for @nextSession.
  ///
  /// In en, this message translates to:
  /// **'Next: {day} · {title}'**
  String nextSession(String day, String title);

  /// No description provided for @exercisesDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String exercisesDone(int done, int total);

  /// No description provided for @markDone.
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get markDone;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @setsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get setsLabel;

  /// No description provided for @howDidItFeel.
  ///
  /// In en, this message translates to:
  /// **'How did the weight feel?'**
  String get howDidItFeel;

  /// No description provided for @feedbackTooLight.
  ///
  /// In en, this message translates to:
  /// **'Too light'**
  String get feedbackTooLight;

  /// No description provided for @feedbackOk.
  ///
  /// In en, this message translates to:
  /// **'Just right'**
  String get feedbackOk;

  /// No description provided for @feedbackTooHeavy.
  ///
  /// In en, this message translates to:
  /// **'Too heavy'**
  String get feedbackTooHeavy;

  /// No description provided for @nextTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Reach {reps} reps in every set and the weight goes up next time.'**
  String nextTargetHint(int reps);

  /// No description provided for @startLightHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a weight you could lift 3 more times; it becomes your starting point.'**
  String get startLightHint;

  /// No description provided for @weightUpBadge.
  ///
  /// In en, this message translates to:
  /// **'More weight!'**
  String get weightUpBadge;

  /// No description provided for @cardioBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get cardioBonus;

  /// No description provided for @didntGo.
  ///
  /// In en, this message translates to:
  /// **'I didn\'t go today'**
  String get didntGo;

  /// No description provided for @didntGoTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark today as missed?'**
  String get didntGoTitle;

  /// No description provided for @didntGoMessage.
  ///
  /// In en, this message translates to:
  /// **'What you ticked today will be removed.'**
  String get didntGoMessage;

  /// No description provided for @missedToday.
  ///
  /// In en, this message translates to:
  /// **'Today is marked as missed. It happens: tomorrow is a new chance.'**
  String get missedToday;

  /// No description provided for @iDidTrain.
  ///
  /// In en, this message translates to:
  /// **'I did train'**
  String get iDidTrain;

  /// No description provided for @openWorkout.
  ///
  /// In en, this message translates to:
  /// **'Detailed log'**
  String get openWorkout;

  /// No description provided for @sessionComplete.
  ///
  /// In en, this message translates to:
  /// **'Great job! Session complete.'**
  String get sessionComplete;

  /// No description provided for @legendHappy.
  ///
  /// In en, this message translates to:
  /// **'All done or more weight'**
  String get legendHappy;

  /// No description provided for @legendNeutral.
  ///
  /// In en, this message translates to:
  /// **'Partly done'**
  String get legendNeutral;

  /// No description provided for @legendSad.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t go'**
  String get legendSad;

  /// No description provided for @legendBonus.
  ///
  /// In en, this message translates to:
  /// **'Cardio bonus'**
  String get legendBonus;

  /// No description provided for @nothingRecorded.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded'**
  String get nothingRecorded;

  /// No description provided for @plannedLabel.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get plannedLabel;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @goalTargetWeight.
  ///
  /// In en, this message translates to:
  /// **'Goal: reach {weight}'**
  String goalTargetWeight(String weight);

  /// No description provided for @goalTargetLift.
  ///
  /// In en, this message translates to:
  /// **'Goal: {lift} at {weight}'**
  String goalTargetLift(String lift, String weight);

  /// No description provided for @goalFitnessWeeks.
  ///
  /// In en, this message translates to:
  /// **'Goal: {count} active weeks'**
  String goalFitnessWeeks(int count);

  /// No description provided for @etaIfYouKeep.
  ///
  /// In en, this message translates to:
  /// **'If you keep this pace, you\'ll get there in'**
  String get etaIfYouKeep;

  /// No description provided for @etaWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{≈ 1 week} other{≈ {count} weeks}}'**
  String etaWeeks(int count);

  /// No description provided for @etaDate.
  ///
  /// In en, this message translates to:
  /// **'around {date}'**
  String etaDate(String date);

  /// No description provided for @etaReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached! Time to set a new one.'**
  String get etaReached;

  /// No description provided for @etaUnknown.
  ///
  /// In en, this message translates to:
  /// **'At this pace the goal is more than 3 years away. More steps or one more session would help.'**
  String get etaUnknown;

  /// No description provided for @etaRealPace.
  ///
  /// In en, this message translates to:
  /// **'Your weigh-ins say {pace} a week: {count} weeks'**
  String etaRealPace(String pace, int count);

  /// No description provided for @etaBasis.
  ///
  /// In en, this message translates to:
  /// **'Based on a balance of {kcal} kcal/day and your consistency of {percent} %.'**
  String etaBasis(String kcal, int percent);

  /// No description provided for @etaBasisLift.
  ///
  /// In en, this message translates to:
  /// **'Based on {source} and your consistency of {percent} %.'**
  String etaBasisLift(String source, int percent);

  /// No description provided for @etaBasisFitness.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} weeks done (2+ strength sessions and 3+ active days, the WHO minimum).'**
  String etaBasisFitness(int done, int total);

  /// No description provided for @etaNeedWeighIns.
  ///
  /// In en, this message translates to:
  /// **'Log your weight once a week to compare the plan with your real pace.'**
  String get etaNeedWeighIns;

  /// No description provided for @consistency.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get consistency;

  /// No description provided for @last4Weeks.
  ///
  /// In en, this message translates to:
  /// **'Last 4 weeks'**
  String get last4Weeks;

  /// No description provided for @streakLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session in a row} other{{count} sessions in a row}}'**
  String streakLabel(int count);

  /// No description provided for @thisWeekLabel.
  ///
  /// In en, this message translates to:
  /// **'This week: {done} of {planned} sessions'**
  String thisWeekLabel(int done, int planned);

  /// No description provided for @bodyWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get bodyWeightTitle;

  /// No description provided for @logWeight.
  ///
  /// In en, this message translates to:
  /// **'Log weight'**
  String get logWeight;

  /// No description provided for @logWeightTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s weight'**
  String get logWeightTitle;

  /// No description provided for @weightLogged.
  ///
  /// In en, this message translates to:
  /// **'Weight saved'**
  String get weightLogged;

  /// No description provided for @projectionLegend.
  ///
  /// In en, this message translates to:
  /// **'Forecast'**
  String get projectionLegend;

  /// No description provided for @loggedLegend.
  ///
  /// In en, this message translates to:
  /// **'Your weigh-ins'**
  String get loggedLegend;

  /// No description provided for @strengthForecast.
  ///
  /// In en, this message translates to:
  /// **'Strength forecast'**
  String get strengthForecast;

  /// No description provided for @inWeeks.
  ///
  /// In en, this message translates to:
  /// **'In {count} weeks'**
  String inWeeks(int count);

  /// No description provided for @fromYourHistory.
  ///
  /// In en, this message translates to:
  /// **'your own logged sets'**
  String get fromYourHistory;

  /// No description provided for @fromTypical.
  ///
  /// In en, this message translates to:
  /// **'typical progress for your level'**
  String get fromTypical;

  /// No description provided for @weeklyStatus.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get weeklyStatus;

  /// No description provided for @statusProgressing.
  ///
  /// In en, this message translates to:
  /// **'Progressing'**
  String get statusProgressing;

  /// No description provided for @statusStalled.
  ///
  /// In en, this message translates to:
  /// **'Stalled'**
  String get statusStalled;

  /// No description provided for @statusOvertraining.
  ///
  /// In en, this message translates to:
  /// **'Overtraining risk'**
  String get statusOvertraining;

  /// No description provided for @predictionsNote.
  ///
  /// In en, this message translates to:
  /// **'Predictions are population estimates shown as ranges; they get closer to you the more you log.'**
  String get predictionsNote;

  /// No description provided for @noLiftData.
  ///
  /// In en, this message translates to:
  /// **'Log a session to see your strength forecast.'**
  String get noLiftData;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
