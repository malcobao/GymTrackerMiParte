import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/helpers_db/app_exception.dart';
import 'package:gym_tracker/application/helpers_db/app_database.dart';
import 'package:gym_tracker/application/helpers_db/database_changes.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_data_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_profile_repository.dart';
import 'package:gym_tracker/application/helpers_db/sqlite_training_profile_repository.dart';
import 'package:gym_tracker/application/models/enums.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers.dart';

TrainingProfileDraft draft({
  ExperienceLevel level = ExperienceLevel.intermediate,
  List<AvailableDay> days = const [AvailableDay(1, 60), AvailableDay(4, 45)],
  List<Injury> injuries = const [
    Injury(
      bodyArea: BodyArea.knee,
      severity: InjurySeverity.mild,
      notes: 'Left knee',
    ),
  ],
  Set<ActivityType> activities = const {
    ActivityType.running,
    ActivityType.football,
  },
  List<StrengthBaseline> lifts = const [
    StrengthBaseline(
      movement: Movement.squat,
      weightKg: 100,
      reps: 5,
      source: BaselineSource.reported,
    ),
  ],
  bool planCalibration = false,
}) => TrainingProfileDraft(
  experienceLevel: level,
  lifestyle: const Lifestyle(
    workSchedule: WorkSchedule.night,
    occupationActivity: OccupationActivity.standing,
    workHoursPerWeek: 40,
    sleepHours: 6.5,
    dailySteps: 8000,
  ),
  availability: days,
  injuries: injuries,
  activities: activities,
  reportedLifts: lifts,
  planCalibration: planCalibration,
);

void main() {
  group('migration from version 1', () {
    late Directory dir;

    setUp(() async {
      sqfliteFfiInit();
      dir = await Directory.systemTemp.createTemp('gym_tracker_test');
    });
    tearDown(() => dir.delete(recursive: true));

    Future<List<String?>> schemaOf(Database db) async => [
      for (final row in await db.rawQuery(
        "SELECT sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' "
        'ORDER BY name',
      ))
        row['sql'] as String?,
    ];

    test('keeps every existing row and adds the new tables', () async {
      final path = '${dir.path}/v1.db';
      final factory = databaseFactoryFfiNoIsolate;
      // A database exactly as version 1 of the app created it, with data.
      final v1 = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: (db, _) async {
            for (final statement in AppDatabase.schemaV1) {
              await db.execute(statement);
            }
          },
        ),
      );
      ok(await SqliteProfileRepository(v1).saveProfile(sampleProfile()));
      ok(await SqliteDataRepository(v1).loadSampleData(spanish: false));
      final before = {
        for (final t in ['profile', 'routines', 'exercises', 'workout_sets'])
          t: await v1.query(t),
      };
      await v1.close();

      final upgraded = await AppDatabase.open(factory, path);
      addTearDown(upgraded.close);
      expect(await upgraded.getVersion(), AppDatabase.version);
      for (final MapEntry(key: table, value: rows) in before.entries) {
        // Later versions may add nullable columns: compare the old ones.
        final after = await upgraded.query(table);
        expect(
          [
            for (final (i, r) in after.indexed)
              {for (final k in rows[i].keys) k: r[k]},
          ],
          rows,
          reason: table,
        );
      }
      final training = ok(
        await SqliteTrainingProfileRepository(upgraded).getTrainingProfile(),
      );
      expect(training.isAnswered, isFalse);
      expect(await upgraded.query('activity_types'), hasLength(15));
      expect(await upgraded.query('movements'), hasLength(10));

      // An upgraded database and a fresh install have the same schema.
      final fresh = await openTestDatabase();
      addTearDown(fresh.close);
      expect(await schemaOf(upgraded), await schemaOf(fresh));
    });
  });

  group('training profile', () {
    late Database db;
    late DatabaseChanges changes;
    var notified = 0;
    late SqliteTrainingProfileRepository repo;
    late SqliteProfileRepository profiles;

    setUp(() async {
      db = await openTestDatabase();
      changes = DatabaseChanges(() => notified++);
      repo = SqliteTrainingProfileRepository(db, changes);
      profiles = SqliteProfileRepository(db, changes);
      ok(await profiles.saveProfile(sampleProfile()));
    });
    tearDown(() => db.close());

    test('starts empty and not answered', () async {
      final p = ok(await repo.getTrainingProfile());
      expect(p.isAnswered, isFalse);
      expect(p.isComplete, isFalse);
    });

    test('saves every answer in one go and reads it back', () async {
      notified = 0;
      final p = ok(await repo.saveTrainingProfile(draft()));
      expect(notified, 1);
      expect(p.lifestyle!.workSchedule, WorkSchedule.night);
      expect(p.lifestyle!.sleepHours, 6.5);
      expect(p.availability, const [AvailableDay(1, 60), AvailableDay(4, 45)]);
      expect(p.minutesPerWeek, 105);
      expect(p.injuries.single.notes, 'Left knee');
      expect(p.activities, {ActivityType.running, ActivityType.football});
      expect(p.baselines.single.movement, Movement.squat);
      expect(p.isComplete, isTrue);
      // The experience level lives in `profile` and was updated too.
      expect(
        ok(await profiles.getProfile())!.experienceLevel,
        ExperienceLevel.intermediate,
      );
    });

    test('saving again replaces the lists instead of adding to them', () async {
      ok(await repo.saveTrainingProfile(draft()));
      final p = ok(
        await repo.saveTrainingProfile(
          draft(
            days: const [AvailableDay(7, 30)],
            injuries: const [],
            activities: const {ActivityType.yoga},
            lifts: const [
              StrengthBaseline(
                movement: Movement.benchPress,
                weightKg: 70,
                reps: 8,
                source: BaselineSource.reported,
              ),
            ],
          ),
        ),
      );
      expect(p.availability, const [AvailableDay(7, 30)]);
      expect(p.injuries, isEmpty);
      expect(p.activities, {ActivityType.yoga});
      expect(p.baselines.map((b) => b.movement), [Movement.benchPress]);
      expect(await db.query('lifestyle'), hasLength(1));
    });

    test('a failed save changes nothing (one transaction)', () async {
      ok(await repo.saveTrainingProfile(draft()));
      final error = err(
        await repo.saveTrainingProfile(
          draft(days: const [AvailableDay(2, 5)]), // under 15 minutes
        ),
      );
      expect(error, isA<InvalidDataException>());
      final p = ok(await repo.getTrainingProfile());
      expect(p.availability, const [AvailableDay(1, 60), AvailableDay(4, 45)]);
    });

    test('CHECK and FOREIGN KEY constraints protect the new tables', () async {
      final bad = [
        () => db.insert('lifestyle', {
          'profile_id': 1,
          'work_schedule': 'day',
          'occupation_activity': 'sedentary',
          'work_hours_per_week': 40,
          'sleep_hours': 20, // too much sleep
          'daily_steps': 5000,
        }),
        () => db.insert('training_availability', {
          'profile_id': 1,
          'weekday': 8,
          'minutes': 60,
        }),
        () => db.insert('injuries', {
          'profile_id': 1,
          'body_area': 'tail',
          'severity': 'mild',
        }),
        () => db.insert('preferred_activities', {
          'profile_id': 1,
          'activity_code': 'quidditch', // not in activity_types
        }),
        () => db.insert('strength_baselines', {
          'profile_id': 1,
          'movement_code': 'squat',
          'weight_kg': 100,
          'reps': 5,
          'source': 'guessed',
        }),
        () => db.insert('calibration_sessions', {
          'profile_id': 1,
          'status': 'completed', // completed without a date
        }),
        () => db.insert('training_availability', {
          'profile_id': 2, // no such profile
          'weekday': 1,
          'minutes': 60,
        }),
      ];
      for (final insert in bad) {
        await expectLater(insert(), throwsA(isA<DatabaseException>()));
      }
    });

    test('beginners plan one calibration and record it with RIR', () async {
      final planned = ok(
        await repo.saveTrainingProfile(
          draft(
            level: ExperienceLevel.beginner,
            lifts: const [],
            planCalibration: true,
          ),
        ),
      );
      expect(planned.calibrationPending, isTrue);
      expect(planned.isComplete, isTrue);
      // Saving again does not plan a second session.
      ok(
        await repo.saveTrainingProfile(
          draft(
            level: ExperienceLevel.beginner,
            lifts: const [],
            planCalibration: true,
          ),
        ),
      );
      expect(await db.query('calibration_sessions'), hasLength(1));

      final id = planned.calibration!.id;
      final done = ok(
        await repo.completeCalibration(id, const [
          CalibrationSet(
            movement: Movement.gobletSquat,
            weightKg: 16,
            reps: 10,
            rir: 3,
          ),
          CalibrationSet(
            movement: Movement.dumbbellRow,
            weightKg: 14,
            reps: 10,
            rir: 4,
          ),
        ], day: DateTime(2026, 12, 1)),
      );
      expect(done.calibrationPending, isFalse);
      expect(done.calibration!.completedOn, DateTime(2026, 12, 1));
      expect(done.calibration!.sets, hasLength(2));
      final goblet = done.baselineFor(Movement.gobletSquat)!;
      expect(goblet.source, BaselineSource.calibration);
      expect(goblet.rir, 3);
      // Reps in reserve count: 16 kg × (1 + 13 / 30).
      expect(goblet.estimatedOneRepMaxKg, closeTo(22.93, 0.01));

      // A session can be completed only once.
      expect(
        err(await repo.completeCalibration(id, const [], day: DateTime(2026))),
        isA<NotFoundException>(),
      );
    });

    test('typed lifts are replaced, measured ones are kept', () async {
      final planned = ok(
        await repo.saveTrainingProfile(
          draft(level: ExperienceLevel.beginner, planCalibration: true),
        ),
      );
      ok(
        await repo.completeCalibration(planned.calibration!.id, const [
          CalibrationSet(
            movement: Movement.dumbbellRow,
            weightKg: 14,
            reps: 10,
            rir: 4,
          ),
        ], day: DateTime(2026, 12, 1)),
      );
      final p = ok(await repo.saveTrainingProfile(draft(lifts: const [])));
      expect(p.baselines.map((b) => b.movement), [Movement.dumbbellRow]);
    });

    test('feedback on a baseline is stored', () async {
      ok(await repo.saveTrainingProfile(draft()));
      ok(await repo.setFeedback(Movement.squat, LoadFeedback.tooHeavy));
      final p = ok(await repo.getTrainingProfile());
      expect(p.baselineFor(Movement.squat)!.feedback, LoadFeedback.tooHeavy);
      expect(
        err(await repo.setFeedback(Movement.deadlift, LoadFeedback.ok)),
        isA<NotFoundException>(),
      );
    });

    test('"delete all data" removes the user data but keeps lookups', () async {
      ok(await repo.saveTrainingProfile(draft(planCalibration: true)));
      ok(await SqliteDataRepository(db, changes).deleteAllData());
      for (final table in [
        'lifestyle',
        'training_availability',
        'injuries',
        'preferred_activities',
        'strength_baselines',
        'calibration_sessions',
      ]) {
        expect(await db.query(table), isEmpty, reason: table);
      }
      expect(await db.query('activity_types'), hasLength(15));
      expect(await db.query('movements'), hasLength(10));
    });

    test('the Dart enums match the lookup tables', () async {
      final activities = await db.query('activity_types');
      expect(
        {for (final a in activities) a['code']: (a['kind'], a['met'])},
        {for (final a in ActivityType.values) a.dbValue: (a.kind.name, a.met)},
      );
      final movements = await db.query('movements');
      expect(
        {for (final m in movements) m['code']: m['kind']},
        {for (final m in Movement.values) m.dbValue: m.kind.name},
      );
    });
  });
}
