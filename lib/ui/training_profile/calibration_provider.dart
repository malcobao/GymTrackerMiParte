import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/models/training_profile.dart';
import '../core/state/training_profile_provider.dart';

/// Saves a beginner's calibration session. Its state is "saving".
/// The typed weights stay in the screen (text fields are ephemeral UI
/// state); the business action lives here.
final calibrationProvider =
    NotifierProvider.autoDispose<CalibrationNotifier, bool>(
      CalibrationNotifier.new,
    );

class CalibrationNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Returns null on success or the error to show. Does nothing when no
  /// calibration is planned.
  Future<Exception?> save(List<CalibrationSet> sets) async {
    final session = ref.read(trainingProfileProvider).value?.calibration;
    if (session == null || !session.isPlanned) return null;
    state = true;
    final result = await ref
        .read(trainingProfileRepositoryProvider)
        .completeCalibration(session.id, sets, day: ref.read(clockProvider)());
    if (ref.mounted) state = false;
    // trainingProfileProvider re-reads by itself (database revision).
    return errorOf(result);
  }
}
