import 'package:sqflite/sqflite.dart';

import '../models/training_enums.dart';
import '../models/training_profile.dart';
import '../models/user_profile.dart';
import '../models/result.dart';
import 'app_exception.dart';
import 'database_changes.dart';
import 'training_profile_repository.dart';
import 'guard.dart';

class SqliteTrainingProfileRepository implements TrainingProfileRepository {
  SqliteTrainingProfileRepository(this._db, [this._changes]);

  final Database _db;
  final DatabaseChanges? _changes;

  static const _me = UserProfile.singletonId;

  /// READ: one query per table (each is a handful of rows).
  @override
  Future<Result<TrainingProfile>> getTrainingProfile() =>
      guard(() => _read(_db));

  Future<TrainingProfile> _read(DatabaseExecutor db) async {
    final mine = [_me];
    final lifestyle = await db.query(
      'lifestyle',
      where: 'profile_id = ?',
      whereArgs: mine,
    );
    final days = await db.query(
      'training_availability',
      where: 'profile_id = ?',
      whereArgs: mine,
      orderBy: 'weekday',
    );
    final injuries = await db.query(
      'injuries',
      where: 'profile_id = ?',
      whereArgs: mine,
      orderBy: 'id',
    );
    final activities = await db.query(
      'preferred_activities',
      where: 'profile_id = ?',
      whereArgs: mine,
    );
    final baselines = await db.query(
      'strength_baselines',
      where: 'profile_id = ?',
      whereArgs: mine,
    );
    final sessions = await db.query(
      'calibration_sessions',
      where: 'profile_id = ?',
      whereArgs: mine,
      orderBy: 'id DESC',
      limit: 1,
    );
    CalibrationSession? calibration;
    if (sessions.isNotEmpty) {
      final s = sessions.first;
      final id = s['id']! as int;
      final sets = await db.query(
        'calibration_sets',
        where: 'session_id = ?',
        whereArgs: [id],
      );
      calibration = CalibrationSession(
        id: id,
        status: CalibrationStatus.fromDb(s['status']! as String),
        completedOn: switch (s['completed_on']) {
          final String d => DateTime.parse(d),
          _ => null,
        },
        sets: sets.map(CalibrationSet.fromRow).toList(),
      );
    }
    return TrainingProfile(
      lifestyle: lifestyle.isEmpty ? null : Lifestyle.fromRow(lifestyle.first),
      availability: [
        for (final d in days)
          AvailableDay(d['weekday']! as int, d['minutes']! as int),
      ],
      injuries: injuries.map(Injury.fromRow).toList(),
      activities: {
        for (final a in activities)
          ActivityType.fromDb(a['activity_code']! as String),
      },
      // In the order of [Movement] (squat, bench press, deadlift, …).
      baselines: baselines.map(StrengthBaseline.fromRow).toList()
        ..sort((a, b) => a.movement.index.compareTo(b.movement.index)),
      calibration: calibration,
    );
  }

  /// CREATE / UPDATE everything in one transaction. Lists are replaced
  /// (delete, then insert), which is simple and correct for a few rows.
  @override
  Future<Result<TrainingProfile>> saveTrainingProfile(
    TrainingProfileDraft draft,
  ) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      final mine = [_me];
      final updated = await txn.update(
        'profile',
        {
          'experience_level': draft.experienceLevel.dbValue,
          'updated_at': nowText(),
        },
        where: 'id = ?',
        whereArgs: mine,
      );
      if (updated == 0) throw const NotFoundException();

      // lifestyle: 1:1, upsert keeping created_at.
      final row = draft.lifestyle.toRow(_me);
      final changed = await txn.update(
        'lifestyle',
        {...row, 'updated_at': nowText()}..remove('profile_id'),
        where: 'profile_id = ?',
        whereArgs: mine,
      );
      if (changed == 0) await txn.insert('lifestyle', row);

      await txn.delete(
        'training_availability',
        where: 'profile_id = ?',
        whereArgs: mine,
      );
      for (final d in draft.availability) {
        await txn.insert('training_availability', {
          'profile_id': _me,
          'weekday': d.weekday,
          'minutes': d.minutes,
        });
      }

      await txn.delete('injuries', where: 'profile_id = ?', whereArgs: mine);
      for (final injury in draft.injuries) {
        await txn.insert('injuries', injury.toRow(_me));
      }

      await txn.delete(
        'preferred_activities',
        where: 'profile_id = ?',
        whereArgs: mine,
      );
      for (final a in draft.activities) {
        await txn.insert('preferred_activities', {
          'profile_id': _me,
          'activity_code': a.dbValue,
        });
      }

      // Typed lifts are replaced; measured and estimated ones are kept.
      await txn.delete(
        'strength_baselines',
        where: 'profile_id = ? AND source = ?',
        whereArgs: [_me, BaselineSource.reported.dbValue],
      );
      for (final lift in draft.reportedLifts) {
        await txn.insert(
          'strength_baselines',
          StrengthBaseline(
            movement: lift.movement,
            weightKg: lift.weightKg,
            reps: lift.reps,
            source: BaselineSource.reported,
          ).toRow(_me),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      if (draft.planCalibration) {
        // The partial UNIQUE index allows only one planned session.
        await txn.insert('calibration_sessions', {
          'profile_id': _me,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      } else {
        await txn.delete(
          'calibration_sessions',
          where: 'profile_id = ? AND status = ?',
          whereArgs: [_me, CalibrationStatus.planned.dbValue],
        );
      }
      return _read(txn);
    }),
  );

  @override
  Future<Result<TrainingProfile>> completeCalibration(
    int sessionId,
    List<CalibrationSet> sets, {
    required DateTime day,
  }) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      final updated = await txn.update(
        'calibration_sessions',
        {
          'status': CalibrationStatus.completed.dbValue,
          'completed_on': dateOnly(day),
        },
        where: 'id = ? AND profile_id = ? AND status = ?',
        whereArgs: [sessionId, _me, CalibrationStatus.planned.dbValue],
      );
      if (updated == 0) throw const NotFoundException();
      for (final set in sets) {
        await txn.insert('calibration_sets', set.toRow(sessionId));
        await txn.insert('strength_baselines', {
          ...StrengthBaseline(
            movement: set.movement,
            weightKg: set.weightKg,
            reps: set.reps,
            rir: set.rir,
            source: BaselineSource.calibration,
          ).toRow(_me),
          'updated_at': nowText(),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return _read(txn);
    }),
  );

  @override
  Future<Result<void>> setFeedback(Movement movement, LoadFeedback? feedback) =>
      guardWrite(_changes, () async {
        final updated = await _db.update(
          'strength_baselines',
          {'feedback': feedback?.dbValue, 'updated_at': nowText()},
          where: 'profile_id = ? AND movement_code = ?',
          whereArgs: [_me, movement.dbValue],
        );
        if (updated == 0) throw const NotFoundException();
      });
}
