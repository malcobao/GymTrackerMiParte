import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../app_theme.dart';

/// App preferences (language, theme, accent colour): an immutable value.
/// They are device settings, not training data, so they live in
/// shared_preferences and not in the database.
@immutable
class AppSettings {
  const AppSettings({
    this.languageCode,
    this.themeMode = ThemeMode.system,
    this.accentIndex = 0,
  });

  /// 'en', 'es', or null to follow the device.
  final String? languageCode;
  final ThemeMode themeMode;
  final int accentIndex;

  Locale? get locale => languageCode == null ? null : Locale(languageCode!);
  Color get accent => AppTheme.accents[accentIndex];

  AppSettings copyWith({
    String? Function()? languageCode,
    ThemeMode? themeMode,
    int? accentIndex,
  }) => AppSettings(
    languageCode: languageCode == null ? this.languageCode : languageCode(),
    themeMode: themeMode ?? this.themeMode,
    accentIndex: accentIndex ?? this.accentIndex,
  );
}

/// The preferences and how to change them. The state is replaced (never
/// mutated), so every widget that watches it rebuilds.
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  static const _languageKey = 'language';
  static const _themeKey = 'theme_mode';
  static const _accentKey = 'accent';

  /// Languages the app is translated to.
  static const supportedLanguages = ['en', 'es'];

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      languageCode: prefs.getString(_languageKey),
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == prefs.getString(_themeKey),
        orElse: () => ThemeMode.system,
      ),
      accentIndex: (prefs.getInt(_accentKey) ?? 0).clamp(
        0,
        AppTheme.accents.length - 1,
      ),
    );
  }

  Future<void> setLanguage(String? code) async {
    assert(code == null || supportedLanguages.contains(code));
    state = state.copyWith(languageCode: () => code);
    final prefs = ref.read(sharedPreferencesProvider);
    code == null
        ? await prefs.remove(_languageKey)
        : await prefs.setString(_languageKey, code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(sharedPreferencesProvider).setString(_themeKey, mode.name);
  }

  Future<void> setAccent(int index) async {
    state = state.copyWith(accentIndex: index);
    await ref.read(sharedPreferencesProvider).setInt(_accentKey, index);
  }
}
