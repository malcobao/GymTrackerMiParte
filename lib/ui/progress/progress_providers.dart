import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/progress_calculator.dart';

/// The history of one exercise, one entry per training day. A read-only
/// screen, so a [FutureProvider] is enough (no notifier, no actions).
final exerciseProgressProvider = FutureProvider.autoDispose
    .family<List<DailyProgress>, int>((ref, exerciseId) async {
      ref.watch(databaseRevisionProvider);
      final sets =
          (await ref
                  .watch(workoutRepositoryProvider)
                  .listSetsForExercise(exerciseId))
              .unwrap();
      return ProgressCalculator.byDay(sets);
    });
