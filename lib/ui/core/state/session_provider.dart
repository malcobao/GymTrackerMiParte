import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/user_profile.dart';

enum SessionStatus { loading, needsOnboarding, ready, error }

/// The user's profile (personal app: no accounts or login). `null` means
/// there is no profile yet, so the router shows onboarding.
///
/// An [AsyncNotifier]: while the profile is read the state is
/// `AsyncLoading`, then `AsyncData(profile)` or `AsyncError`.
final sessionProvider = AsyncNotifierProvider<SessionNotifier, UserProfile?>(
  SessionNotifier.new,
);

class SessionNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async =>
      (await ref.watch(profileRepositoryProvider).getProfile()).unwrap();

  /// Reads the profile again (e.g. "Retry" after a storage error, or after
  /// the coach logged a new body weight).
  Future<void> reload() async {
    ref.invalidateSelf(); // runs build() again
    try {
      await future;
    } on Object {
      // The error is already in `state` (AsyncError); the router shows it.
    }
  }

  /// Called after the profile was saved (or after all data was deleted).
  void profileChanged(UserProfile? profile) => state = AsyncData(profile);
}

/// Where the router has to go, derived from [sessionProvider]. A derived
/// provider only notifies when its value changes, so the router is not
/// refreshed when, say, the profile's weight changes.
final sessionStatusProvider = Provider<SessionStatus>((ref) {
  final session = ref.watch(sessionProvider);
  if (session.hasValue) {
    return session.value == null
        ? SessionStatus.needsOnboarding
        : SessionStatus.ready;
  }
  return session.hasError ? SessionStatus.error : SessionStatus.loading;
});

/// The saved profile, or null while loading / before onboarding.
final profileProvider = Provider<UserProfile?>(
  (ref) => ref.watch(sessionProvider).value,
);

/// The unit every weight is shown in. `select` makes widgets that only need
/// the unit rebuild only when the unit changes.
final weightUnitProvider = Provider<WeightUnit>(
  (ref) =>
      ref.watch(profileProvider.select((p) => p?.weightUnit)) ?? WeightUnit.kg,
);
