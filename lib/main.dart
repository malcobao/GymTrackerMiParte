import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/providers.dart';
import 'data/local/open_database.dart';
import 'routing/router.dart';
import 'ui/core/app_theme.dart';
import 'ui/core/labels.dart';
import 'ui/core/state/session_provider.dart';
import 'ui/core/state/settings_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final db = await openAppDatabase();
  runApp(
    // The ProviderScope holds the state of every provider of the app.
    ProviderScope(
      overrides: appOverrides(db, prefs),
      retry: noRetry,
      child: const GymTrackerApp(),
    ),
  );
}

/// Root widget: theme, language and router, all read from providers.
class GymTrackerApp extends ConsumerWidget {
  const GymTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(settings.accent, Brightness.light),
      darkTheme: AppTheme.build(settings.accent, Brightness.dark),
      themeMode: settings.themeMode,
      themeAnimationDuration: AppTheme.medium,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      // Every page (and dialog) below can format weights in the user's unit.
      builder: (context, child) =>
          WeightUnitScope(unit: ref.watch(weightUnitProvider), child: child!),
    );
  }
}
