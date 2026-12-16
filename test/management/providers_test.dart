import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/container.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/management/session_provider.dart';
import 'package:gym_tracker/application/management/settings_provider.dart';
import 'package:gym_tracker/application/management/routine_list_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers.dart';

/// The Riverpod layer without widgets: a [ProviderContainer] is the same
/// thing as the app's ProviderScope, so providers are tested directly.
void main() {
  late Database db;
  late ProviderContainer container;

  setUp(() async {
    db = await openTestDatabase();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    container = ProviderContainer(
      overrides: appOverrides(db, prefs),
      retry: noRetry,
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('without a profile the router is sent to onboarding', () async {
    expect(container.read(sessionStatusProvider), SessionStatus.loading);
    expect(await container.read(sessionProvider.future), isNull);
    expect(
      container.read(sessionStatusProvider),
      SessionStatus.needsOnboarding,
    );
  });

  test('saving the profile makes the session ready', () async {
    await container.read(sessionProvider.future);
    container.read(sessionProvider.notifier).profileChanged(sampleProfile());
    expect(container.read(sessionStatusProvider), SessionStatus.ready);
    expect(container.read(weightUnitProvider), WeightUnit.kg);
  });

  test('a write bumps the revision and the list re-reads by itself', () async {
    // Keep the autoDispose providers alive during the test.
    final sub = container.listen(routinesProvider(false), (_, _) {});
    addTearDown(sub.close);
    ok(
      await container
          .read(profileRepositoryProvider)
          .saveProfile(sampleProfile()),
    );
    expect(await container.read(routinesProvider(false).future), isEmpty);
    final before = container.read(databaseRevisionProvider);

    final error = await container
        .read(routineListProvider.notifier)
        .create('Push', null);
    expect(error, isNull);
    expect(container.read(databaseRevisionProvider), before + 1);
    // No manual reload: the provider ran again because it watches the
    // revision.
    final routines = await container.read(routinesProvider(false).future);
    expect([for (final r in routines) r.name], ['Push']);
    expect(container.read(activeRoutineNamesProvider), ['Push']);
  });

  test('a duplicate name comes back as an error, not an exception', () async {
    ok(
      await container
          .read(profileRepositoryProvider)
          .saveProfile(sampleProfile()),
    );
    final list = container.read(routineListProvider.notifier);
    expect(await list.create('Push', null), isNull);
    expect(await list.create('Push', null), isNotNull);
  });

  test('settings are immutable values saved to preferences', () async {
    final notifier = container.read(settingsProvider.notifier);
    final before = container.read(settingsProvider);
    await notifier.setThemeMode(ThemeMode.dark);
    await notifier.setLanguage('es');
    final after = container.read(settingsProvider);
    expect(identical(before, after), isFalse);
    expect(after.themeMode, ThemeMode.dark);
    expect(after.locale, const Locale('es'));
    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getString('language'), 'es');
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('the toggle is per screen state (archived list)', () {
    expect(container.read(routineListProvider), isFalse);
    container.read(routineListProvider.notifier).toggleArchived();
    expect(container.read(routineListProvider), isTrue);
  });
}
