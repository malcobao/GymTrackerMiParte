import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/errors/app_exception.dart';
import '../../domain/models/exercise.dart';
import '../../routing/routes.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'exercise_dialog.dart';
import 'routine_detail_providers.dart';

enum _Action { edit, archive, restore, delete }

/// The exercises of one routine: add, edit, reorder (drag), archive,
/// restore, delete; start today's workout.
class RoutineDetailScreen extends ConsumerStatefulWidget {
  const RoutineDetailScreen({required this.routineId, super.key});

  final int routineId;

  @override
  ConsumerState<RoutineDetailScreen> createState() =>
      _RoutineDetailScreenState();
}

class _RoutineDetailScreenState extends ConsumerState<RoutineDetailScreen> {
  int get _id => widget.routineId;

  /// The actions of this routine's screen (family argument = routine id).
  RoutineDetailNotifier get vm => ref.read(routineDetailProvider(_id).notifier);

  List<String> get _takenNames => ref.read(activeExerciseNamesProvider(_id));

  Future<void> _add() async {
    final l10n = context.l10n;
    final draft = await showExerciseDialog(context, takenNames: _takenNames);
    if (draft == null || !mounted) return;
    _report(await vm.add(draft), l10n.exerciseAdded);
  }

  Future<void> _edit(Exercise exercise) async {
    final l10n = context.l10n;
    final draft = await showExerciseDialog(
      context,
      existing: exercise,
      takenNames: _takenNames,
    );
    if (draft == null || !mounted) return;
    _report(await vm.update(exercise.id, draft), l10n.exerciseUpdated);
  }

  Future<void> _delete(Exercise exercise) async {
    final l10n = context.l10n;
    final ok = await confirmAction(
      context,
      title: l10n.deleteTitle(exercise.name),
      message: l10n.deleteExerciseMessage,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final error = await vm.delete(exercise.id);
    if (error is InUseException && mounted) {
      final choice = await askInUse(
        context,
        name: exercise.name,
        setCount: error.setCount,
      );
      if (!mounted) return;
      switch (choice) {
        case InUseChoice.archive:
          _report(await vm.archive(exercise.id), l10n.exerciseArchived);
        case InUseChoice.deleteEverything:
          _report(
            await vm.delete(exercise.id, withHistory: true),
            l10n.exerciseDeleted,
          );
        case null:
          return;
      }
      return;
    }
    _report(error, l10n.exerciseDeleted);
  }

  Future<void> _onAction(_Action action, Exercise exercise) async {
    final l10n = context.l10n;
    switch (action) {
      case _Action.edit:
        await _edit(exercise);
      case _Action.archive:
        _report(await vm.archive(exercise.id), l10n.exerciseArchived);
      case _Action.restore:
        _report(await vm.restore(exercise.id), l10n.exerciseRestored);
      case _Action.delete:
        await _delete(exercise);
    }
  }

  void _report(Exception? error, String success) {
    if (!mounted) return;
    showMessage(context, error == null ? success : context.l10n.error(error));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showArchived = ref.watch(routineDetailProvider(_id));
    final query = (routineId: _id, archived: showArchived);
    final routineName = ref.watch(routineProvider(_id)).value?.name;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          showArchived ? l10n.archivedExercises : (routineName ?? l10n.routine),
        ),
        actions: [
          IconButton(
            tooltip: l10n.archivedExercises,
            isSelected: showArchived,
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2),
            onPressed: vm.toggleArchived,
          ),
          if (!showArchived)
            IconButton(
              tooltip: l10n.addExercise,
              icon: const Icon(Icons.add),
              onPressed: _add,
            ),
        ],
      ),
      body: StateSwitcher(
        value: ref.watch(exercisesProvider(query)),
        onRetry: () => ref.invalidate(exercisesProvider(query)),
        empty: showArchived
            ? EmptyView(message: l10n.noArchivedExercises)
            : EmptyView(
                message: l10n.noExercises,
                icon: Icons.fitness_center,
                actionLabel: l10n.addExercise,
                onAction: _add,
              ),
        loaded: (exercises) => Column(
          children: [
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.only(top: AppTheme.space2),
                buildDefaultDragHandles: false,
                itemCount: exercises.length,
                onReorderItem: (from, to) async {
                  final error = await ref
                      .read(exercisesProvider(query).notifier)
                      .move(from, to);
                  if (error != null) _report(error, '');
                },
                itemBuilder: (context, i) => FadeSlideIn(
                  key: ValueKey(exercises[i].id),
                  index: i,
                  child: _ExerciseTile(
                    index: i,
                    exercise: exercises[i],
                    onTap: exercises[i].archived
                        ? null
                        : () => _edit(exercises[i]),
                    onProgress: () => context.push(
                      Routes.progress(exercises[i].id),
                      extra: exercises[i].name,
                    ),
                    onAction: (a) => _onAction(a, exercises[i]),
                  ),
                ),
              ),
            ),
            if (!showArchived)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.space4),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.startWorkout),
                      onPressed: () => context.push(Routes.workout(_id)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({
    required this.index,
    required this.exercise,
    required this.onTap,
    required this.onProgress,
    required this.onAction,
  });

  final int index;
  final Exercise exercise;
  final VoidCallback? onTap;
  final VoidCallback onProgress;
  final ValueChanged<_Action> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final details = [
      if (exercise.muscleGroup != null) l10n.muscle(exercise.muscleGroup),
      ?l10n.target(exercise),
    ].join(' · ');
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(
          exercise.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: details.isEmpty ? null : Text(details),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.progressTooltip,
              icon: const Icon(Icons.show_chart),
              onPressed: onProgress,
            ),
            PopupMenuButton<_Action>(
              tooltip: l10n.moreOptions,
              onSelected: onAction,
              itemBuilder: (context) => [
                if (!exercise.archived) ...[
                  PopupMenuItem(value: _Action.edit, child: Text(l10n.edit)),
                  PopupMenuItem(
                    value: _Action.archive,
                    child: Text(l10n.archive),
                  ),
                ] else
                  PopupMenuItem(
                    value: _Action.restore,
                    child: Text(l10n.restore),
                  ),
                PopupMenuItem(value: _Action.delete, child: Text(l10n.delete)),
              ],
            ),
            // Drag here to change the order (saved in `position`).
            if (!exercise.archived)
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.drag_handle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
