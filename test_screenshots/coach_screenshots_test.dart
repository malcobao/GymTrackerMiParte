// Renders the coach screens with real fonts into PNG files
// (docs/screenshots). Not part of the normal suite. Run:
//   flutter test test_screenshots --update-goldens
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_tracker/application/container.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_coach_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_profile_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_training_profile_repository.dart';
import 'package:gym_tracker/application/services/contracts.dart';
import 'package:gym_tracker/application/services/plan_generator.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';
import 'package:gym_tracker/application/models/user_profile.dart';
import 'package:gym_tracker/application/presentation/app.dart';
import 'package:gym_tracker/application/models/result.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../test/helpers.dart';

Future<void> _font(String family, List<String> files) async {
  final root =
      '${Platform.environment['FLUTTER_ROOT'] ?? r'C:\src\flutter'}'
      r'\bin\cache\artifacts\material_fonts';
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = await File('$root\\$f').readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  final now = DateTime(2026, 12, 9, 9); // a Wednesday
  late Database db;

  setUpAll(() async {
    await _font('Roboto', [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
      'roboto-italic.ttf',
    ]);
    await _font('MaterialIcons', ['materialicons-regular.otf']);
    // Text without a font family uses the test font (boxes): map it too.
    for (final family in ['FlutterTest', 'Ahem']) {
      await _font(family, [
        'roboto-regular.ttf',
        'roboto-medium.ttf',
        'roboto-bold.ttf',
      ]);
    }
  });

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  Future<void> seed(bool spanish) async {
    final profile = UserProfile(
      displayName: 'Carlos',
      birthDate: DateTime(1994, 5, 10),
      sex: Sex.male,
      heightCm: 176,
      bodyWeightKg: 86,
      experienceLevel: ExperienceLevel.beginner,
      goal: Goal.fatLoss,
    );
    ok(await SqliteProfileRepository(db).saveProfile(profile));
    final tp = SqliteTrainingProfileRepository(db);
    final saved = ok(
      await tp.saveTrainingProfile(
        const TrainingProfileDraft(
          experienceLevel: ExperienceLevel.beginner,
          lifestyle: Lifestyle(
            workSchedule: WorkSchedule.day,
            occupationActivity: OccupationActivity.sedentary,
            workHoursPerWeek: 60,
            sleepHours: 6.5,
            dailySteps: 5000,
          ),
          availability: [
            AvailableDay(1, 60),
            AvailableDay(3, 60),
            AvailableDay(5, 60),
            AvailableDay(6, 90),
          ],
          injuries: [
            Injury(bodyArea: BodyArea.knee, severity: InjurySeverity.mild),
          ],
          activities: {ActivityType.tennis, ActivityType.walking},
          reportedLifts: [],
          planCalibration: true,
        ),
      ),
    );
    ok(
      await tp.completeCalibration(saved.calibration!.id, const [
        CalibrationSet(
          movement: Movement.gobletSquat,
          weightKg: 16,
          reps: 10,
          rir: 3,
        ),
        CalibrationSet(
          movement: Movement.dumbbellBenchPress,
          weightKg: 14,
          reps: 10,
          rir: 3,
        ),
        CalibrationSet(
          movement: Movement.dumbbellRomanianDeadlift,
          weightKg: 16,
          reps: 10,
          rir: 3,
        ),
        CalibrationSet(
          movement: Movement.dumbbellShoulderPress,
          weightKg: 10,
          reps: 10,
          rir: 2,
        ),
        CalibrationSet(
          movement: Movement.dumbbellRow,
          weightKg: 16,
          reps: 10,
          rir: 3,
        ),
      ], day: DateTime(2026, 11, 13)),
    );
    final t = ok(await tp.getTrainingProfile());
    final start = DateTime(2026, 11, 16);
    final input = ClassifierInput(
      profile: profile,
      training: t,
      features: {
        'minutes_per_week': t.minutesPerWeek.toDouble(),
        'days_per_week': t.daysPerWeek.toDouble(),
        'sleep_hours': 6.5,
        'work_hours_per_week': 60,
      },
    );
    final plan = PlanGenerator.generate(
      PlanInput(
        profile: profile,
        training: t,
        classification: const RuleBasedClassifier().classify(input),
        goal: const UserGoal(kind: Goal.fatLoss),
        today: start,
      ),
    );
    final coach = SqliteCoachRepository(db);
    final stored = ok(
      await coach.savePlan(
        plan,
        spanish: spanish,
        today: start,
        targetWeightKg: 77,
      ),
    );
    // Three weeks of history: mostly good, one partial, one missed.
    var w = 86.0;
    for (var d = start; d.isBefore(now); d = d.add(const Duration(days: 1))) {
      final day = stored.strengthOn(d.weekday);
      if (d.weekday == 1) {
        ok(await coach.logBodyWeight(d, w));
        w -= 0.45;
      }
      if (day == null) {
        final cardio = stored.cardioOn(d.weekday);
        if (cardio != null) ok(await coach.setCardioDone(d, cardio.id, true));
        continue;
      }
      if (d == DateTime(2026, 11, 25)) {
        ok(await coach.setSkipped(d, true));
        continue;
      }
      final today = d == DateTime(2026, 12, 9);
      final partial = d == DateTime(2026, 12, 2) || today;
      for (final (i, p) in day.exercises.indexed) {
        if (partial && i > 1) break;
        final weight = p.targetWeightKg ?? 10;
        final r = await coach.completeExercise(
          d,
          p,
          weightKg: weight,
          reps: p.repsMax,
          sets: p.sets,
        );
        if (r is Error) throw r.error;
        final refreshed = ok(await coach.activePlan())!;
        // keep targets moving with progression
        stored.days.length == refreshed.days.length;
      }
      if (!today) ok(await coach.setStepsDone(d, true));
    }
  }

  Future<void> shoot(
    WidgetTester tester,
    String name, {
    bool es = false,
  }) async {
    await expectLater(
      find.byType(GymTrackerApp),
      matchesGoldenFile('../docs/screenshots/${es ? 'es' : 'en'}_$name.png'),
    );
  }

  for (final es in [false, true]) {
    testWidgets('coach screens (${es ? 'es' : 'en'})', (tester) async {
      await tester.runAsync(() => seed(es));
      SharedPreferences.setMockInitialValues({
        'language': es ? 'es' : 'en',
        'themeMode': 'light',
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: appOverrides(db, prefs, clock: () => now),
          retry: noRetry,
          child: const GymTrackerApp(),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      await shoot(tester, '1_today', es: es);
      await tester.tap(
        find.text(
          es ? 'Remo con mancuerna a una mano' : 'One-arm dumbbell row',
        ),
      );
      await tester.pumpAndSettle();
      await shoot(tester, '5_exercise', es: es);
      await tester.tapAt(const Offset(200, 60)); // close the sheet
      await tester.pumpAndSettle();
      await tester.tap(find.text(es ? 'Calendario' : 'Calendar'));
      await tester.pumpAndSettle();
      await shoot(tester, '2_calendar', es: es);
      await tester.tap(find.text(es ? 'Progreso' : 'Progress'));
      await tester.pumpAndSettle();
      await shoot(tester, '3_progress', es: es);
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      await shoot(tester, '4_plan', es: es);
    });
  }
}
