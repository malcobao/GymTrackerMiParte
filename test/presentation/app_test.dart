import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/container.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_data_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_profile_repository.dart';
import 'package:gym_tracker/application/presentation/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers.dart';

/// End-to-end widget tests: the real app (router, providers, screens,
/// repositories) on an in-memory SQLite database.
void main() {
  late Database db;

  setUp(() async {
    db = await openTestDatabase();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    bool withProfile = true,
    bool withSampleData = false,
    String language = 'en',
    bool onRoutines = true,
    DateTime? now,
  }) async {
    SharedPreferences.setMockInitialValues({'language': language});
    final prefs = await SharedPreferences.getInstance();
    if (withProfile) {
      ok(await SqliteProfileRepository(db).saveProfile(sampleProfile()));
    }
    if (withSampleData) {
      ok(await SqliteDataRepository(db).loadSampleData(spanish: false));
    }
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: appOverrides(
          db,
          prefs,
          clock: now == null ? null : () => now,
        ),
        retry: noRetry,
        child: const GymTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    // The app opens on the Coach tab; most tests are about the routines.
    final routinesTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(language == 'es' ? 'Rutinas' : 'Routines'),
    );
    if (onRoutines && routinesTab.evaluate().isNotEmpty) {
      await tester.tap(routinesTab);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('first launch: onboarding validates live, then opens the app', (
    tester,
  ) async {
    await pumpApp(tester, withProfile: false);
    expect(find.text('Tell us about you'), findsOneWidget);

    // Real-time validation: an out-of-range height is flagged while typing,
    // untouched fields are not.
    await tester.enterText(find.widgetWithText(TextFormField, 'Height'), '999');
    await tester.pump();
    expect(find.text('Must be between 50 and 272'), findsOneWidget);
    expect(find.text('This field is required'), findsNothing);

    await tester.tap(find.text('Start training'));
    await tester.pump();
    expect(find.text('This field is required'), findsWidgets);
    expect(await db.query('profile'), isEmpty);
  });

  testWidgets('the whole app follows the chosen language', (tester) async {
    await pumpApp(tester, language: 'es');
    expect(find.text('Mis rutinas'), findsOneWidget);
    expect(find.text('Estadísticas'), findsOneWidget);
    expect(find.text('Reportes'), findsOneWidget);
    expect(find.text('Ajustes'), findsOneWidget);
  });

  testWidgets('routines: create, and duplicates are rejected while typing', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.textContaining('No routines yet'), findsOneWidget);

    await tester.tap(find.text('Create routine'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Push day');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(find.text('Push day'), findsOneWidget);
    expect(await db.query('routines'), hasLength(1));
    await tester.pump(const Duration(seconds: 5)); // snack bar goes away
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'push DAY');
    await tester.pump();
    expect(find.text('That name already exists'), findsOneWidget);
  });

  testWidgets('deleting a routine with history offers to archive it', (
    tester,
  ) async {
    await pumpApp(tester, withSampleData: true);
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    // The database refused (ON DELETE RESTRICT); nothing was deleted.
    expect(find.textContaining('has history'), findsOneWidget);
    expect(await db.query('routines'), hasLength(3));

    await tester.tap(find.widgetWithText(FilledButton, 'Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Routine archived'), findsOneWidget);
    final archived = await db.query(
      'routines',
      where: 'archived_at IS NOT NULL',
    );
    expect(archived, hasLength(1));
  });

  testWidgets('statistics: KPIs and charts with their parameters', (
    tester,
  ) async {
    await pumpApp(tester, withSampleData: true);
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Training days'), findsOneWidget);
    expect(find.text('Week streak'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Top exercises'), 300);
    expect(find.text('Progress over time'), findsOneWidget);
    expect(find.text('Distribution by muscle group'), findsOneWidget);
    expect(find.text('Training days by weekday'), findsOneWidget);
  });

  testWidgets('reports: the report type changes the columns', (tester) async {
    await pumpApp(tester, withSampleData: true);
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Best est. 1RM'), findsWidgets); // by exercise
    await tester.tap(find.text('Set log'));
    await tester.pumpAndSettle();
    expect(find.text('Set'), findsWidgets);
    expect(find.text('Total'), findsWidgets);
  });

  testWidgets('workout: live validation, then a logged set is saved', (
    tester,
  ) async {
    await pumpApp(tester, withSampleData: true);
    final before = (await db.query('workout_sets')).length;
    // Tap the start of the title: the floating button may cover its centre
    // now that the training-profile reminder sits above the list.
    await tester.tapAt(
      tester.getTopLeft(find.text('Push day')) + const Offset(8, 8),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("Start today's workout"));
    await tester.pumpAndSettle();

    final card = find.ancestor(
      of: find.text('Bench press'),
      matching: find.byType(Card),
    );
    final weight = find.descendant(
      of: card,
      matching: find.widgetWithText(TextFormField, 'Weight'),
    );
    final reps = find.descendant(
      of: card,
      matching: find.widgetWithText(TextFormField, 'Reps'),
    );
    await tester.enterText(reps, '500');
    await tester.pump();
    expect(find.text('Must be between 1 and 200'), findsOneWidget);

    await tester.enterText(weight, '72,5');
    await tester.enterText(reps, '6');
    await tester.tap(find.descendant(of: card, matching: find.text('Log set')));
    await tester.pumpAndSettle();
    // Sample data may already hold today's sets (on Mondays): any number.
    expect(find.textContaining(RegExp(r'^Set \d+ logged$')), findsOneWidget);
    final sets = await db.query('workout_sets');
    expect(sets.length, before + 1);
    expect(sets.last['weight_kg'], 72.5);
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'training profile: a beginner answers, plans and records a calibration',
    (tester) async {
      await pumpApp(tester); // sample profile: beginner
      expect(find.text('Complete your training profile'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Start'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 4'), findsOneWidget);

      // Step 1: both choices are required.
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required'), findsOneWidget);
      await tester.tap(find.text('Night shift'));
      await tapVisible(tester, find.text('Sitting'));
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();

      // Step 2: at least one day.
      expect(find.text('Step 2 of 4'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();
      expect(find.text('Choose at least one day'), findsOneWidget);
      await tester.tap(find.text('Mon'));
      await tester.tap(find.text('Thu'));
      await tester.pumpAndSettle();
      expect(find.text('2 days · 120 min per week'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();

      // Step 3: an injury with its severity.
      await tapVisible(tester, find.text('Knee'));
      await tapVisible(tester, find.text('Moderate'));
      await tester.tap(find.widgetWithText(FilledButton, 'Next'));
      await tester.pumpAndSettle();

      // Step 4: beginners get the calibration plan instead of lift inputs.
      expect(find.text('Calibration session'), findsOneWidget);
      expect(find.text('Goblet squat'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
      await tester.pumpAndSettle();

      expect(find.text('My routines'), findsOneWidget);
      expect(find.text('Calibration pending'), findsOneWidget);
      expect((await db.query('lifestyle')).single['work_schedule'], 'night');
      expect(await db.query('training_availability'), hasLength(2));
      expect((await db.query('injuries')).single['severity'], 'moderate');
      expect(await db.query('calibration_sessions'), hasLength(1));

      // Record the calibration: weight and reps in reserve.
      await tester.tap(find.widgetWithText(FilledButton, 'Record'));
      await tester.pumpAndSettle();
      final card = find.ancestor(
        of: find.text('Goblet squat'),
        matching: find.byType(Card),
      );
      await tester.enterText(
        find.descendant(
          of: card,
          matching: find.widgetWithText(TextFormField, 'Weight'),
        ),
        '12',
      );
      await tester.tap(find.descendant(of: card, matching: find.text('1')));
      await tester.pumpAndSettle();
      expect(find.textContaining('close to your limit'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5)); // snack bar goes away
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

      expect(find.text('Calibration pending'), findsNothing);
      final baseline = (await db.query('strength_baselines')).single;
      expect(baseline['movement_code'], 'goblet_squat');
      expect(baseline['rir'], 1);
      expect(baseline['source'], 'calibration');
    },
  );

  testWidgets('training profile: intermediate users type their lifts', (
    tester,
  ) async {
    await pumpApp(tester, language: 'es');
    await tester.tap(find.widgetWithText(FilledButton, 'Empezar'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil de entrenamiento'), findsOneWidget);
    await tester.tap(find.text('De día'));
    await tapVisible(tester, find.text('De pie o caminando'));
    await tester.tap(find.widgetWithText(FilledButton, 'Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('lun'));
    await tester.tap(find.widgetWithText(FilledButton, 'Siguiente'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Intermedio'));
    await tester.tap(find.widgetWithText(FilledButton, 'Siguiente'));
    await tester.pumpAndSettle();

    // At least one lift is required; a half-typed lift is not accepted.
    await tester.tap(find.widgetWithText(FilledButton, 'Terminar'));
    await tester.pumpAndSettle();
    expect(find.text('Completa al menos un movimiento'), findsOneWidget);
    final squat = find.ancestor(
      of: find.text('Sentadilla'),
      matching: find.byType(Card),
    );
    await tester.enterText(
      find.descendant(
        of: squat,
        matching: find.widgetWithText(TextFormField, 'Peso'),
      ),
      '100',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Terminar'));
    await tester.pumpAndSettle();
    expect(find.text('Ingresa peso y repeticiones'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: squat,
        matching: find.widgetWithText(TextFormField, 'Reps'),
      ),
      '5',
    );
    await tester.pumpAndSettle();
    expect(find.text('1RM est. 116,7 kg'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Terminar'));
    await tester.pumpAndSettle();

    expect(find.text('Completa tu perfil de entrenamiento'), findsNothing);
    final lift = (await db.query('strength_baselines')).single;
    expect(lift['weight_kg'], 100);
    expect(lift['source'], 'reported');
    expect(
      (await db.query('profile')).single['experience_level'],
      'intermediate',
    );
  });
}
