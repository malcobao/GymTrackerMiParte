import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../data/repositories/routine_repository.dart';
import '../../domain/models/routine.dart';

/// The routines, active (`false`) or archived (`true`): a [family], one
/// cached list per argument. It re-reads the `routines` table after every
/// write to the database (it watches [databaseRevisionProvider]).
final routinesProvider = FutureProvider.autoDispose.family<List<Routine>, bool>(
  (ref, archived) async {
    ref.watch(databaseRevisionProvider);
    final repository = ref.watch(routineRepositoryProvider);
    return (await repository.listRoutines(archived: archived)).unwrap();
  },
);

/// Names of active routines: a new or renamed routine may not reuse one
/// (checked while typing, and again by the database's unique index).
final activeRoutineNamesProvider = Provider.autoDispose<List<String>>(
  (ref) => [
    for (final r in ref.watch(routinesProvider(false)).value ?? <Routine>[])
      r.name,
  ],
);

/// The routine list screen: its state is whether archived routines are
/// shown; its methods are the CRUD of the `routines` table. Every action
/// returns null on success or the error to show. There is no "reload" after
/// a write: the revision bump makes [routinesProvider] read again by itself.
final routineListProvider =
    NotifierProvider.autoDispose<RoutineListNotifier, bool>(
      RoutineListNotifier.new,
    );

class RoutineListNotifier extends Notifier<bool> {
  @override
  bool build() => false; // showArchived

  void toggleArchived() => state = !state;

  Future<Exception?> create(String name, String? description) async =>
      errorOf(await _repo.createRoutine(name, description: description));

  Future<Exception?> update(int id, String name, String? description) async =>
      errorOf(
        await _repo.updateRoutine(id, name: name, description: description),
      );

  Future<Exception?> archive(int id) async =>
      errorOf(await _repo.archiveRoutine(id));

  Future<Exception?> restore(int id) async =>
      errorOf(await _repo.restoreRoutine(id));

  Future<Exception?> delete(int id, {bool withHistory = false}) async =>
      errorOf(await _repo.deleteRoutine(id, withHistory: withHistory));

  RoutineRepository get _repo => ref.read(routineRepositoryProvider);
}
