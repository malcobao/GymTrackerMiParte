import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/enums.dart';
import '../../utils/result.dart';
import '../core/state/session_provider.dart';

/// Row counts of the original tables, refreshed after every write.
final tableCountsProvider = FutureProvider.autoDispose<TableCounts>((
  ref,
) async {
  ref.watch(databaseRevisionProvider);
  return (await ref.watch(dataRepositoryProvider).counts()).unwrap();
});

/// Database tools and the weight unit (stored in the `profile` table). Its
/// state is "busy", which disables the buttons while a long write runs.
final settingsActionsProvider =
    NotifierProvider.autoDispose<SettingsActionsNotifier, bool>(
      SettingsActionsNotifier.new,
    );

class SettingsActionsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<Exception?> setUnit(WeightUnit unit) async {
    final profile = ref.read(profileProvider);
    if (profile == null || profile.weightUnit == unit) return null;
    final session = ref.read(sessionProvider.notifier);
    final result = await ref
        .read(profileRepositoryProvider)
        .saveProfile(profile.copyWith(weightUnit: unit));
    switch (result) {
      case Ok(:final value):
        session.profileChanged(value);
        return null;
      case Error(:final error):
        return error;
    }
  }

  Future<Exception?> loadSampleData({required bool spanish}) => _run(
    () => ref.read(dataRepositoryProvider).loadSampleData(spanish: spanish),
  );

  /// Deletes everything; the router then shows onboarding again.
  Future<Exception?> deleteAllData() async {
    final session = ref.read(sessionProvider.notifier);
    final error = await _run(ref.read(dataRepositoryProvider).deleteAllData);
    if (error == null) session.profileChanged(null);
    return error;
  }

  Future<Exception?> _run(Future<Result<void>> Function() action) async {
    state = true;
    final result = await action();
    if (ref.mounted) state = false;
    return errorOf(result);
  }
}
