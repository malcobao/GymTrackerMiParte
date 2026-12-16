import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/exercise.dart';
import '../../domain/models/workout_set.dart';
import '../../utils/result.dart';

/// One exercise of today's workout and the sets already logged for it.
typedef WorkoutItem = ({Exercise exercise, List<WorkoutSet> sets});

/// Which workout: a routine on a day (a record, compared by value).
typedef WorkoutQuery = ({int routineId, DateTime day});

/// The exercises of a routine with the sets logged on that day. Read again
/// after every write (it watches [databaseRevisionProvider]).
final workoutItemsProvider = FutureProvider.autoDispose
    .family<List<WorkoutItem>, WorkoutQuery>((ref, query) async {
      ref.watch(databaseRevisionProvider);
      final routines = ref.watch(routineRepositoryProvider);
      final workouts = ref.watch(workoutRepositoryProvider);
      final exercises = (await routines.listExercises(query.routineId))
          .unwrap();
      if (exercises.isEmpty) return const [];
      final sets = (await workouts.listSetsOn([
        for (final e in exercises) e.id,
      ], query.day)).unwrap();
      return [
        for (final e in exercises)
          (
            exercise: e,
            sets: [
              for (final s in sets)
                if (s.exerciseId == e.id) s,
            ],
          ),
      ];
    });

/// The CRUD of `workout_sets` for one workout. Its state is "saving", which
/// disables the buttons while a write runs. Weights are always kilograms
/// here; the screen converts from the user's unit.
final workoutProvider = NotifierProvider.autoDispose
    .family<WorkoutNotifier, bool, WorkoutQuery>(WorkoutNotifier.new);

class WorkoutNotifier extends Notifier<bool> {
  WorkoutNotifier(this.query);

  final WorkoutQuery query;

  @override
  bool build() => false; // saving

  /// CREATE a set. Returns the logged set or the error.
  Future<Result<WorkoutSet>> logSet(
    int exerciseId,
    double weightKg,
    int reps,
  ) => _busy(
    () => _repo.logSet(
      exerciseId: exerciseId,
      day: query.day,
      weightKg: weightKg,
      reps: reps,
    ),
  );

  /// UPDATE a set.
  Future<Result<void>> updateSet(int setId, double weightKg, int reps) =>
      _busy(() => _repo.updateSet(setId, weightKg: weightKg, reps: reps));

  /// DELETE a set (later sets are renumbered by the repository).
  Future<Result<void>> deleteSet(int setId) =>
      _busy(() => _repo.deleteSet(setId));

  WorkoutRepository get _repo => ref.read(workoutRepositoryProvider);

  Future<Result<T>> _busy<T>(Future<Result<T>> Function() action) async {
    state = true;
    final result = await action();
    if (ref.mounted) state = false; // the screen may have been closed
    return result;
  }
}
