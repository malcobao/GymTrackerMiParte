import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/container.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_profile_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_training_profile_repository.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';
import 'package:gym_tracker/application/presentation/app.dart';
import 'package:gym_tracker/application/presentation/pages/progress_view.dart';
import 'package:gym_tracker/application/presentation/pages/today_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../services/plan_generator_test.dart' show intermediateLifts;
import '../helpers.dart';

/// The coach end to end: plan → checklist → calendar → progress, on an
/// in-memory database, with the date fixed to Monday 7 December 2026.
void main() {
  late Database db;
  final monday = DateTime(2026, 12, 7, 9);

  setUp(() async {
    db = await openTestDatabase();
  });
  tearDown(() => db.close());

  Future<void> pump(
    WidgetTester tester, {
    String language = 'en',
    bool withTrainingProfile = true,
  }) async {
    SharedPreferences.setMockInitialValues({'language': language});
    final prefs = await SharedPreferences.getInstance();
    ok(await SqliteProfileRepository(db).saveProfile(sampleProfile()));
    if (withTrainingProfile) {
      ok(
        await SqliteTrainingProfileRepository(db).saveTrainingProfile(
          const TrainingProfileDraft(
            experienceLevel: ExperienceLevel.intermediate,
            lifestyle: Lifestyle(
              workSchedule: WorkSchedule.day,
              occupationActivity: OccupationActivity.sedentary,
              workHoursPerWeek: 40,
              sleepHours: 7.5,
              dailySteps: 6000,
            ),
            availability: [
              AvailableDay(1, 60),
              AvailableDay(3, 60),
              AvailableDay(5, 60),
              AvailableDay(6, 60),
            ],
            injuries: [],
            activities: {ActivityType.tennis},
            reportedLifts: intermediateLifts,
            planCalibration: false,
          ),
        ),
      );
    }
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: appOverrides(db, prefs, clock: () => monday),
        retry: noRetry,
        child: const GymTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('without the questionnaire the coach asks for it first', (
    tester,
  ) async {
    await pump(tester, withTrainingProfile: false);
    expect(
      find.textContaining('Answer the training questionnaire'),
      findsOneWidget,
    );
  });

  testWidgets('generate, accept, tick, miss a day, see calendar and progress', (
    tester,
  ) async {
    await pump(tester);
    // The app opens on the coach; no plan yet.
    expect(find.text('Your personalised plan'), findsOneWidget);
    await tester.tap(find.text('Generate my plan'));
    await tester.pumpAndSettle();

    // Preview: the profile class (step 3) and the plan (step 4).
    expect(find.text('Your new plan'), findsOneWidget);
    expect(
      find.text('Intermediate with some time and low fatigue'),
      findsOneWidget,
    );
    // The fatigue comes from the neural network, with its confidence.
    expect(find.textContaining('Neural network ·'), findsOneWidget);
    expect(find.text('Why this plan'), findsNothing); // further down
    await tester.tap(find.text('Use this plan'));
    await tester.pumpAndSettle();
    expect(await db.query('training_plans'), hasLength(1));
    await tester.pump(const Duration(seconds: 5)); // snack bar goes away
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);

    // Today (Monday): the first strength session, nothing done yet.
    expect(find.textContaining('Today: '), findsOneWidget);
    expect(find.textContaining(RegExp(r'^0 of \d+ done$')), findsOneWidget);

    // Tick the first exercise through its sheet, saying it felt heavy.
    // Monday is "Upper A" (four days: upper/lower), starting with the bench.
    expect(find.text('Today: Upper A'), findsOneWidget);
    await tester.tap(find.text('Bench press'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Too heavy'));
    await tester.tap(find.text('Mark as done'));
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^1 of \d+ done$')), findsOneWidget);
    final sets = await db.query('workout_sets');
    expect(sets, isNotEmpty);
    expect(sets.first['checkin_item_id'], isNotNull);

    // The calendar shows today as "partly done".
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.sentiment_neutral), findsWidgets);

    // "I didn't go": confirm, the day turns sad and the sets are removed.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text("I didn't go today"),
      200,
      scrollable: find
          .descendant(
            of: find.byType(TodayView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("I didn't go today"));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, "I didn't go today"));
    await tester.pumpAndSettle();
    expect(find.textContaining('marked as missed'), findsOneWidget);
    expect(await db.query('workout_sets'), isEmpty);

    // Progress: the goal forecast is shown.
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Goal: reach'), findsOneWidget);
    expect(find.text('Consistency'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Strength forecast'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProgressView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Strength forecast'), findsOneWidget);
    // Bench press 70 × 8 → 1RM 88.7 kg, from the typed lift.
    expect(find.text('Est. 1RM 88.7 kg'), findsOneWidget);
  });

  testWidgets('the plan is explained in Spanish', (tester) async {
    await pump(tester, language: 'es');
    await tester.tap(find.text('Generar mi plan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Intermedio con tiempo moderado y poco cansancio'),
      findsOneWidget,
    );
    await tester.tap(find.text('Usar este plan'));
    await tester.pumpAndSettle();
    // The tab bar scrolls when the labels are wide (the test font is):
    // select the Plan tab through its controller.
    DefaultTabController.of(tester.element(find.byType(TabBarView))).index = 3;
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Por qué este plan'),
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    expect(find.text('Por qué este plan'), findsOneWidget);
    // The routines created for the plan appear in the Routines tab.
    await tester.tap(find.text('Rutinas'));
    await tester.pumpAndSettle();
    expect(find.text('Coach · Torso A'), findsOneWidget);
    expect(find.text('Coach · Pierna B'), findsOneWidget);
  });
}
