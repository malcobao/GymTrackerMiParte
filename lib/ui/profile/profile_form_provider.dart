import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/models/user_profile.dart';
import '../../utils/result.dart';
import '../core/state/session_provider.dart';

/// Saves the profile (CREATE on onboarding, UPDATE afterwards). Its state is
/// "saving", which disables the button while the write runs.
final profileFormProvider =
    NotifierProvider.autoDispose<ProfileFormNotifier, bool>(
      ProfileFormNotifier.new,
    );

class ProfileFormNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Returns null on success or the error to show.
  Future<Exception?> save(UserProfile profile) async {
    state = true;
    // Read before the await: on onboarding the router leaves this screen as
    // soon as the profile exists, which disposes this notifier.
    final session = ref.read(sessionProvider.notifier);
    final result = await ref
        .read(profileRepositoryProvider)
        .saveProfile(profile);
    if (ref.mounted) state = false;
    switch (result) {
      case Ok(:final value):
        session.profileChanged(value); // the router reacts to this
        return null;
      case Error(:final error):
        return error;
    }
  }
}
