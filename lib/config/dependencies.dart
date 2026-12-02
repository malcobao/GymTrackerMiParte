import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../data/local/database_changes.dart';
import '../data/repositories/coach_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/routine_repository.dart';
import '../data/repositories/sqlite/sqlite_coach_repository.dart';
import '../data/repositories/sqlite/sqlite_data_repository.dart';
import '../data/repositories/sqlite/sqlite_profile_repository.dart';
import '../data/repositories/sqlite/sqlite_routine_repository.dart';
import '../data/repositories/sqlite/sqlite_training_profile_repository.dart';
import '../data/repositories/sqlite/sqlite_workout_repository.dart';
import '../data/repositories/training_profile_repository.dart';
import '../data/repositories/workout_repository.dart';
import '../domain/coach/contracts.dart';
import '../ui/coach/coach_view_model.dart';
import '../ui/core/view_models/session_controller.dart';
import '../ui/core/view_models/settings_controller.dart';
import '../ui/core/view_models/training_profile_controller.dart';

/// The one place that decides which implementation backs each repository
/// (dependency injection). Screens only know the abstract repositories, so
/// tests can build the same tree on an in-memory database.
///
/// Integration point for steps 2 and 3 (other repository): pass the goals
/// onboarding as [goals], the decision tree as [classifier] and, if built,
/// the weekly-status classifier as [weeklyStatus]. See docs/INTEGRATION.md.
List<SingleChildWidget> appProviders(
  Database db,
  SharedPreferences prefs, {
  DatabaseChanges? changes,
  Clock? clock,
  UserClassifier classifier = const RuleBasedClassifier(),
  GoalSource goals = const ProfileGoalSource(),
  WeeklyStatusClassifier? weeklyStatus,
}) {
  final notifier = changes ?? DatabaseChanges();
  return [
    ChangeNotifierProvider.value(value: notifier),
    Provider<ProfileRepository>(
      create: (_) => SqliteProfileRepository(db, notifier),
    ),
    Provider<RoutineRepository>(
      create: (_) => SqliteRoutineRepository(db, notifier),
    ),
    Provider<WorkoutRepository>(
      create: (_) => SqliteWorkoutRepository(db, notifier),
    ),
    Provider<TrainingProfileRepository>(
      create: (_) => SqliteTrainingProfileRepository(db, notifier),
    ),
    Provider<CoachRepository>(
      create: (_) => SqliteCoachRepository(db, notifier),
    ),
    Provider<DataRepository>(create: (_) => SqliteDataRepository(db, notifier)),
    ChangeNotifierProvider(create: (_) => SettingsController(prefs)),
    ChangeNotifierProvider(
      create: (context) =>
          SessionController(context.read<ProfileRepository>())..load(),
    ),
    ChangeNotifierProvider(
      create: (context) => TrainingProfileController(
        context.read<TrainingProfileRepository>(),
        notifier,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (context) => CoachViewModel(
        coach: context.read<CoachRepository>(),
        session: context.read<SessionController>(),
        trainingProfile: context.read<TrainingProfileController>(),
        classifier: classifier,
        goals: goals,
        weeklyStatus: weeklyStatus,
        changes: notifier,
        clock: clock ?? DateTime.now,
      )..load(),
    ),
  ];
}
