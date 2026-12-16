import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/helpers_db/app_database.dart';
import 'package:gym_tracker/application/helpers_db/database_changes.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_coach_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_data_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_profile_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_training_profile_repository.dart';
import 'package:gym_tracker/application/services/contracts.dart';
import 'package:gym_tracker/application/services/exercise_catalog.dart';
import 'package:gym_tracker/application/models/plan.dart';
import 'package:gym_tracker/application/services/plan_generator.dart';
import 'package:gym_tracker/application/models/stored_plan.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../services/plan_generator_test.dart' show intermediateLifts, training;
import '../helpers.dart';

GeneratedPlan generated({Goal goal = Goal.muscleGain}) {
  final t = training(days: [1, 3, 5, 6], baselines: intermediateLifts);
  final p = sampleProfile();
  return PlanGenerator.generate(
    PlanInput(
      profile: p,
      training: t,
      classification: const UserClassification(
        experience: ExperienceLevel.intermediate,
        timeAvailability: Level3.high,
        fatigue: Level3.low,
      ),
      goal: UserGoal(kind: goal),
      today: DateTime(2026, 12, 2),
    ),
  );
}

void main() {
  group('migration from version 2', () {
    test('keeps every row and adds the coach tables', () async {
      sqfliteFfiInit();
      final dir = await Directory.systemTemp.createTemp('gym_v2');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/v2.db';
      final factory = databaseFactoryFfiNoIsolate;
      final v2 = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            for (final s in [
              ...AppDatabase.schemaV1,
              ...AppDatabase.schemaV2,
            ]) {
              await db.execute(s);
            }
          },
        ),
      );
      ok(await SqliteProfileRepository(v2).saveProfile(sampleProfile()));
      ok(await SqliteDataRepository(v2).loadSampleData(spanish: false));
      final before = {
        for (final t in ['profile', 'routines', 'exercises', 'workout_sets'])
          t: await v2.query(t),
      };
      await v2.close();

      final db = await AppDatabase.open(factory, path);
      addTearDown(db.close);
      expect(await db.getVersion(), 3);
      for (final MapEntry(key: t, value: rows) in before.entries) {
        final after = await db.query(t);
        expect(after.length, rows.length, reason: t);
        if (t != 'workout_sets') expect(after, rows, reason: t);
      }
      // The new column exists and is empty for old sets.
      final sets = await db.query('workout_sets', limit: 1);
      expect(sets.first.containsKey('checkin_item_id'), isTrue);
      expect(sets.first['checkin_item_id'], isNull);
      expect(
        await db.query('exercise_catalog'),
        hasLength(CatalogExercise.values.length),
      );
    });
  });

  group('coach repository', () {
    late Database db;
    late SqliteCoachRepository coach;
    late DatabaseChanges changes;
    var notified = 0;
    final day = DateTime(2026, 12, 7); // a Monday

    setUp(() async {
      db = await openTestDatabase();
      changes = DatabaseChanges(() => notified++);
      coach = SqliteCoachRepository(db, changes);
      ok(await SqliteProfileRepository(db).saveProfile(sampleProfile()));
    });
    tearDown(() => db.close());

    test('the catalog tables match the Dart catalog', () async {
      final refs = await db.query(
        'exercise_load_references',
        orderBy: 'exercise_code, priority',
      );
      expect(
        refs,
        hasLength(
          CatalogExercise.values.fold<int>(
            0,
            (s, e) => s + e.loadReferences.length,
          ),
        ),
      );
      for (final e in CatalogExercise.values) {
        final mine = refs
            .where((r) => r['exercise_code'] == e.dbValue)
            .toList();
        expect(
          [for (final r in mine) (r['movement_code'], r['ratio'])],
          [for (final r in e.loadReferences) (r.movement.dbValue, r.ratio)],
          reason: e.dbValue,
        );
        final contra = await db.query(
          'exercise_contraindications',
          where: 'exercise_code = ?',
          whereArgs: [e.dbValue],
        );
        expect(
          contra.map((c) => c['body_area']).toSet(),
          e.contraindications.map((a) => a.dbValue).toSet(),
        );
        final row = (await db.query(
          'exercise_catalog',
          where: 'code = ?',
          whereArgs: [e.dbValue],
        )).single;
        expect(row['equipment'], e.equipment.name);
        expect(row['muscle_group'], e.muscleGroup.dbValue);
      }
    });

    test('saving a plan creates its routines and prescriptions', () async {
      notified = 0;
      final g = generated();
      final saved = ok(
        await coach.savePlan(g, spanish: true, today: DateTime(2026, 12, 2)),
      );
      expect(notified, 1);
      expect(saved.isActive, isTrue);
      expect(saved.strengthDaysPerWeek, g.days.length);
      expect(saved.cardioDays, hasLength(g.cardio.length));
      final routines = await db.query('routines', orderBy: 'id');
      expect(routines, hasLength(g.days.length));
      expect(routines.first['name'], startsWith('Coach · '));
      final monday = saved.strengthOn(1)!;
      expect(monday.exercises.first.exerciseName, isNotEmpty);
      expect(
        monday.exercises.map((e) => e.sets),
        g.days.first.exercises.map((e) => e.sets),
      );
    });

    test('a new plan archives the old one and its routines', () async {
      ok(
        await coach.savePlan(
          generated(),
          spanish: false,
          today: DateTime(2026, 12, 2),
        ),
      );
      final second = ok(
        await coach.savePlan(
          generated(goal: Goal.fatLoss),
          spanish: false,
          today: DateTime(2026, 12, 9),
        ),
      );
      final plans = ok(await coach.allPlans());
      expect(plans, hasLength(2));
      expect(plans.where((p) => p.isActive).single.id, second.id);
      final old = plans.last;
      expect(old.archivedOn, DateTime(2026, 12, 9));
      expect(old.appliesOn(DateTime(2026, 12, 8)), isTrue);
      expect(old.appliesOn(DateTime(2026, 12, 9)), isFalse);
      final active = await db.query('routines', where: 'archived_at IS NULL');
      expect(active, hasLength(second.strengthDaysPerWeek));
    });

    test('ticking an exercise logs its sets and moves the target', () async {
      final plan = ok(
        await coach.savePlan(
          generated(),
          spanish: false,
          today: DateTime(2026, 12, 2),
        ),
      );
      final p = plan.strengthOn(1)!.exercises.first;
      ok(
        await coach.completeExercise(
          day,
          p,
          weightKg: p.targetWeightKg!,
          reps: p.repsMax,
          sets: p.sets,
        ),
      );
      final sets = await db.query(
        'workout_sets',
        where: 'exercise_id = ?',
        whereArgs: [p.exerciseId],
      );
      expect(sets, hasLength(p.sets));
      expect(sets.first['checkin_item_id'], isNotNull);
      final log = ok(await coach.dayLog(day));
      expect(log.exerciseItem(p.id)!.reps, p.repsMax);
      // Top of the range reached → one increment more next time.
      var again = ok(await coach.activePlan())!.strengthOn(1)!.exercises.first;
      expect(again.targetWeightKg, p.targetWeightKg! + p.exercise.incrementKg);

      // Ticking again replaces (no duplicate sets, target from the original).
      ok(
        await coach.completeExercise(
          day,
          again,
          weightKg: p.targetWeightKg!,
          reps: p.repsMin,
          sets: p.sets,
          feedback: LoadFeedback.tooHeavy,
        ),
      );
      expect(
        await db.query(
          'workout_sets',
          where: 'exercise_id = ?',
          whereArgs: [p.exerciseId],
        ),
        hasLength(p.sets),
      );
      again = ok(await coach.activePlan())!.strengthOn(1)!.exercises.first;
      expect(again.targetWeightKg, lessThan(p.targetWeightKg!));

      // Unticking deletes the sets (CASCADE) and restores the target.
      ok(await coach.undoExercise(day, p.id));
      expect(
        await db.query(
          'workout_sets',
          where: 'exercise_id = ?',
          whereArgs: [p.exerciseId],
        ),
        isEmpty,
      );
      again = ok(await coach.activePlan())!.strengthOn(1)!.exercises.first;
      expect(again.targetWeightKg, p.targetWeightKg);
    });

    test('more weight than last time is remembered', () async {
      final plan = ok(
        await coach.savePlan(
          generated(),
          spanish: false,
          today: DateTime(2026, 12, 2),
        ),
      );
      final p = plan.strengthOn(1)!.exercises.first;
      ok(await coach.completeExercise(day, p, weightKg: 60, reps: 6, sets: 3));
      final nextWeek = day.add(const Duration(days: 7));
      ok(
        await coach.completeExercise(
          nextWeek,
          p,
          weightKg: 62.5,
          reps: 6,
          sets: 3,
        ),
      );
      expect(ok(await coach.dayLog(day)).anyWeightUp, isFalse);
      expect(ok(await coach.dayLog(nextWeek)).anyWeightUp, isTrue);
      final history = ok(await coach.oneRepMaxHistory(p.exerciseId));
      expect(history, hasLength(2));
      expect(history.last.$2, greaterThan(history.first.$2));
    });

    test('"I didn\'t go" clears the day; cardio and steps are ticks', () async {
      final plan = ok(
        await coach.savePlan(
          generated(),
          spanish: false,
          today: DateTime(2026, 12, 2),
        ),
      );
      final p = plan.strengthOn(1)!.exercises.first;
      ok(await coach.completeExercise(day, p, weightKg: 60, reps: 6, sets: 3));
      ok(await coach.setStepsDone(day, true));
      ok(await coach.setSkipped(day, true));
      var log = ok(await coach.dayLog(day));
      expect(log.skipped, isTrue);
      expect(log.items, isEmpty);
      expect(log.stepsDone, isFalse);
      expect(await db.query('workout_sets'), isEmpty);

      final cardio = plan.cardioDays.first;
      final cardioDay = day.add(Duration(days: cardio.weekday - 1));
      ok(await coach.setCardioDone(cardioDay, cardio.id, true));
      ok(await coach.setCardioDone(cardioDay, cardio.id, true)); // idempotent
      log = ok(await coach.dayLog(cardioDay));
      expect(log.cardioDone(cardio.id), isTrue);
      expect(log.items, hasLength(1));
      ok(await coach.setCardioDone(cardioDay, cardio.id, false));
      expect(ok(await coach.dayLog(cardioDay)).items, isEmpty);

      final logs = ok(
        await coach.logsBetween(day, day.add(const Duration(days: 6))),
      );
      expect(logs.map((l) => l.day).toSet(), {day, cardioDay});
    });

    test('body weight: the latest entry becomes the profile weight', () async {
      ok(await coach.logBodyWeight(DateTime(2026, 12, 1), 75));
      ok(await coach.logBodyWeight(DateTime(2026, 12, 8), 74.2));
      ok(await coach.logBodyWeight(DateTime(2026, 11, 20), 76)); // older
      final profile = (await db.query('profile')).single;
      expect(profile['body_weight_kg'], 74.2);
      expect(ok(await coach.bodyWeights()).map((w) => w.$2), [76, 75, 74.2]);
    });

    test('CHECK constraints protect the new tables', () async {
      final bad = [
        () => db.insert('body_weight_logs', {
          'profile_id': 1,
          'day': '2026-12-01',
          'weight_kg': 5,
        }),
        () =>
            db.insert('daily_checkins', {'profile_id': 1, 'day': '01/12/2026'}),
        () => db.insert('daily_checkins', {
          'profile_id': 1,
          'day': '2026-12-01',
          'skipped': 1,
          'steps_done': 1,
        }),
        () => db.insert('training_plans', {
          'profile_id': 1,
          'goal': 'fat_loss',
          'split': 'bro_split',
          'classification': 'beginner|low|high',
          'daily_steps_target': 8000,
          'bmr_kcal': 1700,
          'maintenance_kcal': 2400,
          'target_kcal': 1900,
          'protein_g': 120,
          'start_weight_kg': 75,
          'starts_on': '2026-12-01',
        }),
      ];
      for (final insert in bad) {
        await expectLater(insert(), throwsA(isA<DatabaseException>()));
      }
    });

    test('only one active plan (partial UNIQUE index)', () async {
      ok(
        await coach.savePlan(
          generated(),
          spanish: false,
          today: DateTime(2026, 12, 2),
        ),
      );
      final row = Map.of((await db.query('training_plans')).single)
        ..remove('id');
      await expectLater(
        db.insert('training_plans', Map.of(row)),
        throwsA(isA<DatabaseException>()),
      );
    });

    test(
      '"delete all data" also removes plans, check-ins and weights',
      () async {
        final plan = ok(
          await coach.savePlan(
            generated(),
            spanish: false,
            today: DateTime(2026, 12, 2),
          ),
        );
        final p = plan.strengthOn(1)!.exercises.first;
        ok(
          await coach.completeExercise(day, p, weightKg: 60, reps: 6, sets: 3),
        );
        ok(await coach.logBodyWeight(day, 74));
        ok(await SqliteDataRepository(db).deleteAllData());
        for (final t in [
          'training_plans',
          'plan_days',
          'plan_exercises',
          'daily_checkins',
          'checkin_items',
          'body_weight_logs',
          'routines',
        ]) {
          expect(await db.query(t), isEmpty, reason: t);
        }
        expect(await db.query('exercise_catalog'), isNotEmpty);
      },
    );

    test('works with the training profile repository data', () async {
      final tp = SqliteTrainingProfileRepository(db);
      ok(
        await tp.saveTrainingProfile(
          const TrainingProfileDraft(
            experienceLevel: ExperienceLevel.intermediate,
            lifestyle: Lifestyle(
              workSchedule: WorkSchedule.day,
              occupationActivity: OccupationActivity.sedentary,
              workHoursPerWeek: 40,
              sleepHours: 7,
              dailySteps: 6000,
            ),
            availability: [AvailableDay(1, 60), AvailableDay(4, 60)],
            injuries: [],
            activities: {},
            reportedLifts: intermediateLifts,
            planCalibration: false,
          ),
        ),
      );
      final t = ok(await tp.getTrainingProfile());
      final g = PlanGenerator.generate(
        PlanInput(
          profile: sampleProfile(),
          training: t,
          classification: const UserClassification(
            experience: ExperienceLevel.intermediate,
            timeAvailability: Level3.medium,
            fatigue: Level3.low,
          ),
          goal: const UserGoal(kind: Goal.strength),
          today: DateTime(2026, 12, 2),
        ),
      );
      final saved = ok(
        await coach.savePlan(g, spanish: false, today: DateTime(2026, 12, 2)),
      );
      expect(saved.days.where((d) => d.isStrength).map((d) => d.weekday), [
        1,
        4,
      ]);
      expect(saved.split, TrainingSplit.fullBody);
      expect(StoredDay, isNotNull);
    });
  });
}
