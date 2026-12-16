import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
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
import '../domain/ai/fatigue_network.dart';
import '../domain/coach/contracts.dart';
import '../utils/result.dart';

// ===========================================================================
// Dependency injection with Riverpod.
//
// Every dependency of the app is a provider declared here. A widget or a
// notifier asks for one with `ref.watch(...)` / `ref.read(...)` and never
// builds it itself, so tests (and the integration of steps 2 and 3) replace
// any of them with `overrides` instead of changing code. See [appOverrides].
// ===========================================================================

/// Returns "now"; injected so tests can fix the date.
typedef Clock = DateTime Function();

// ------------------------------------------------------------ infrastructure

/// The open SQLite database. It is opened in `main()` before the app starts
/// (it is asynchronous) and handed in with an override, so every other
/// provider can use it synchronously.
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('Override databaseProvider in main()'),
);

/// Device preferences (language, theme, accent colour), also opened in
/// `main()` and handed in with an override.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('Override sharedPreferencesProvider in main()'),
);

final clockProvider = Provider<Clock>((ref) => DateTime.now);

/// A counter that goes up after every successful write to the database.
///
/// Every provider that reads data does `ref.watch(databaseRevisionProvider)`,
/// so Riverpod re-runs it automatically after any write: the routine list,
/// statistics, reports and the coach are always up to date without screens
/// having to listen to anything (replaces the old ChangeNotifier observer).
final databaseRevisionProvider = NotifierProvider<DatabaseRevision, int>(
  DatabaseRevision.new,
);

class DatabaseRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// What the repositories call after a write: it bumps the revision.
final databaseChangesProvider = Provider<DatabaseChanges>(
  (ref) =>
      DatabaseChanges(() => ref.read(databaseRevisionProvider.notifier).bump()),
);

// -------------------------------------------------------------- repositories
// The UI only knows the abstract types; the SQLite classes are chosen here.

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SqliteProfileRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => SqliteRoutineRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => SqliteWorkoutRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

final trainingProfileRepositoryProvider = Provider<TrainingProfileRepository>(
  (ref) => SqliteTrainingProfileRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

final coachRepositoryProvider = Provider<CoachRepository>(
  (ref) => SqliteCoachRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

final dataRepositoryProvider = Provider<DataRepository>(
  (ref) => SqliteDataRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);

// ------------------------------------------------- AI seams (steps 2 and 3)
// Integration points for the other repository: override these three to plug
// in the goals onboarding, the decision tree and the weekly classifier. See
// docs/INTEGRATION.md.

/// The trained neural network (falls back to the expert rules when the
/// lifestyle answers are missing). Override with `RuleBasedClassifier()` to
/// compare.
final userClassifierProvider = Provider<UserClassifier>(
  (ref) => const NeuralClassifier(),
);

final goalSourceProvider = Provider<GoalSource>(
  (ref) => const ProfileGoalSource(),
);

final weeklyStatusClassifierProvider = Provider<WeeklyStatusClassifier?>(
  (ref) => null,
);

// ---------------------------------------------------------------- the wiring

/// The overrides that start the app: the opened database and preferences,
/// plus optional replacements (a fixed clock in tests, the real AI parts
/// once steps 2 and 3 are merged).
List<Override> appOverrides(
  Database db,
  SharedPreferences prefs, {
  Clock? clock,
  UserClassifier? classifier,
  GoalSource? goals,
  WeeklyStatusClassifier? weeklyStatus,
}) => [
  databaseProvider.overrideWithValue(db),
  sharedPreferencesProvider.overrideWithValue(prefs),
  if (clock != null) clockProvider.overrideWithValue(clock),
  if (classifier != null) userClassifierProvider.overrideWithValue(classifier),
  if (goals != null) goalSourceProvider.overrideWithValue(goals),
  if (weeklyStatus != null)
    weeklyStatusClassifierProvider.overrideWithValue(weeklyStatus),
];

/// Failed reads are not retried automatically: the database is local, so a
/// retry would fail the same way. Screens show the error with a Retry button
/// instead (Riverpod 3 retries by default, so the app turns it off).
Duration? noRetry(int retryCount, Object error) => null;

extension ResultUnwrap<T> on Result<T> {
  /// The value, or throws the error so Riverpod turns it into `AsyncError`.
  T unwrap() => switch (this) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
}

/// Null when [result] is `Ok`, otherwise its error: what an action returns
/// to the screen, which shows a message for it.
Exception? errorOf(Result<Object?> result) => switch (result) {
  Ok() => null,
  Error(:final error) => error,
};

/// "A write is running": disables buttons meanwhile. Reused by the screens
/// whose actions live in an AsyncNotifier (whose own state is the data).
class BusyNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Runs [action] with the flag on.
  Future<T> run<T>(Future<T> Function() action) async {
    state = true;
    try {
      return await action();
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
