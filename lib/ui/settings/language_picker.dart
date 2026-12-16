import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/labels.dart';
import '../core/state/settings_provider.dart';

/// Name of a language in that same language, as language pickers usually do.
String languageName(String? code, AppLocalizations l10n) => switch (code) {
  'en' => 'English',
  'es' => 'Español',
  _ => l10n.languageSystem,
};

/// App-bar button to switch language (used on the onboarding screen, before
/// Settings is reachable).
class LanguageMenuButton extends ConsumerWidget {
  const LanguageMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(settingsProvider.select((s) => s.languageCode));
    final l10n = context.l10n;
    return PopupMenuButton<String?>(
      tooltip: l10n.language,
      icon: const Icon(Icons.translate),
      initialValue: language,
      onSelected: ref.read(settingsProvider.notifier).setLanguage,
      itemBuilder: (context) => [
        for (final code in [null, ...SettingsNotifier.supportedLanguages])
          PopupMenuItem(value: code, child: Text(languageName(code, l10n))),
      ],
    );
  }
}
