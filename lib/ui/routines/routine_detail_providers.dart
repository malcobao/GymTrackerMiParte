import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../data/repositories/routine_repository.dart';
import '../../domain/models/exercise.dart';
import '../../domain/models/routine.dart';

/// One routine (for the title of its screen).
final routineProvider = FutureProvider.autoDispose.family<Routine, int>((
  ref,
  routineId,
) async {
  ref.watch(databaseRevisionProvider);
  return (await ref.watch(routineRepositoryProvider).getRoutine(routineId))
      .unwrap();
});

/// Which exercises to list: a record, so two equal queries share the same
/// provider instance (records compare by value).
typedef ExerciseQuery = ({int routineId, bool archived});

/// The exercises of a routine. An [AsyncNotifier] (not a plain
/// FutureProvider) because reordering changes the list on screen at once,
/// before the database confirms it (optimistic update).
final exercisesProvider = AsyncNotifierProvider.autoDispose
    .family<ExerciseListNotifier, List<Exercise>, ExerciseQuery>(
      ExerciseListNotifier.new,
    );

class ExerciseListNotifier extends AsyncNotifier<List<Exercise>> {
  ExerciseListNotifier(this.query);

  final ExerciseQuery query;

  @override
  Future<List<Exercise>> build() async {
    ref.watch(databaseRevisionProvider);
    final repository = ref.watch(routineRepositoryProvider);
    return (await repository.listExercises(
      query.routineId,
      archived: query.archived,
    )).unwrap();
  }

  /// Moves an exercise as reported by `ReorderableListView.onReorderItem`.
  /// The new order shows at once and is saved in the background; on failure
  /// the saved order is read again.
  Future<Exception?> move(int oldIndex, int newIndex) async {
    final list = [...?state.value];
    list.insert(newIndex, list.removeAt(oldIndex));
    state = AsyncData(list);
    final error = errorOf(
      await ref.read(routineRepositoryProvider).reorderExercises(
        query.routineId,
        [for (final e in list) e.id],
      ),
    );
    if (error != null) ref.invalidateSelf();
    return error;
  }
}

/// Active exercise names of a routine: a new one may not reuse them.
final activeExerciseNamesProvider = Provider.autoDispose
    .family<List<String>, int>(
      (ref, routineId) => [
        for (final e
            in ref
                    .watch(
                      exercisesProvider((
                        routineId: routineId,
                        archived: false,
                      )),
                    )
                    .value ??
                <Exercise>[])
          e.name,
      ],
    );

/// The routine screen: whether archived exercises are shown, and the CRUD
/// of the `exercises` table. One instance per routine (family argument).
final routineDetailProvider = NotifierProvider.autoDispose
    .family<RoutineDetailNotifier, bool, int>(RoutineDetailNotifier.new);

class RoutineDetailNotifier extends Notifier<bool> {
  RoutineDetailNotifier(this.routineId);

  final int routineId;

  @override
  bool build() => false; // showArchived

  void toggleArchived() => state = !state;

  Future<Exception?> add(ExerciseDraft draft) async =>
      errorOf(await _repo.addExercise(routineId, draft));

  Future<Exception?> update(int id, ExerciseDraft draft) async =>
      errorOf(await _repo.updateExercise(id, draft));

  Future<Exception?> archive(int id) async =>
      errorOf(await _repo.archiveExercise(id));

  Future<Exception?> restore(int id) async =>
      errorOf(await _repo.restoreExercise(id));

  Future<Exception?> delete(int id, {bool withHistory = false}) async =>
      errorOf(await _repo.deleteExercise(id, withHistory: withHistory));

  RoutineRepository get _repo => ref.read(routineRepositoryProvider);
}
