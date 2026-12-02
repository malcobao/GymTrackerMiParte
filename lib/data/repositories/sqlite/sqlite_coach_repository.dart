import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../domain/coach/contracts.dart';
import '../../../domain/coach/plan.dart';
import '../../../domain/coach/predictions.dart';
import '../../../domain/coach/stored_plan.dart';
import '../../../domain/models/enums.dart';
import '../../../domain/models/training_enums.dart';
import '../../../domain/models/user_profile.dart';
import '../../../domain/progress_calculator.dart';
import '../../../utils/result.dart';
import '../../errors/app_exception.dart';
import '../../local/database_changes.dart';
import '../coach_repository.dart';
import 'guard.dart';

class SqliteCoachRepository implements CoachRepository {
  SqliteCoachRepository(this._db, [this._changes]);

  final Database _db;
  final DatabaseChanges? _changes;

  static const _me = UserProfile.singletonId;

  // ------------------------------------------------------------------ plans

  @override
  Future<Result<StoredPlan?>> activePlan() => guard(() async {
    final rows = await _db.query(
      'training_plans',
      where: "profile_id = ? AND status = 'active'",
      whereArgs: [_me],
    );
    return rows.isEmpty ? null : _readPlan(_db, rows.first);
  });

  @override
  Future<Result<List<StoredPlan>>> allPlans() => guard(() async {
    final rows = await _db.query(
      'training_plans',
      where: 'profile_id = ?',
      whereArgs: [_me],
      orderBy: 'id DESC',
    );
    return [for (final r in rows) await _readPlan(_db, r)];
  });

  Future<StoredPlan> _readPlan(
    DatabaseExecutor db,
    Map<String, Object?> row,
  ) async {
    final id = row['id']! as int;
    final days = await db.query(
      'plan_days',
      where: 'plan_id = ?',
      whereArgs: [id],
      orderBy: 'weekday, kind DESC',
    );
    final prescriptions = await db.rawQuery(
      'SELECT pe.*, e.name AS exercise_name FROM plan_exercises pe '
      'JOIN exercises e ON e.id = pe.exercise_id '
      'JOIN plan_days d ON d.id = pe.plan_day_id '
      'WHERE d.plan_id = ? ORDER BY pe.plan_day_id, pe.position',
      [id],
    );
    final reasons = await db.query(
      'plan_reasons',
      where: 'plan_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    );
    final byDay = <int, List<StoredPrescription>>{};
    for (final p in prescriptions) {
      byDay
          .putIfAbsent(p['plan_day_id']! as int, () => [])
          .add(StoredPrescription.fromRow(p));
    }
    return StoredPlan(
      id: id,
      goal: Goal.fromDb(row['goal']! as String),
      split: TrainingSplit.fromDb(row['split']! as String),
      classification: UserClassification.fromCode(
        row['classification']! as String,
        source: row['classifier']! as String,
      ),
      dailyStepsTarget: row['daily_steps_target']! as int,
      bmrKcal: (row['bmr_kcal']! as num).toDouble(),
      maintenanceKcal: (row['maintenance_kcal']! as num).toDouble(),
      targetKcal: (row['target_kcal']! as num).toDouble(),
      proteinGrams: row['protein_g']! as int,
      startWeightKg: (row['start_weight_kg']! as num).toDouble(),
      targetWeightKg: (row['target_weight_kg'] as num?)?.toDouble(),
      startsOn: DateTime.parse(row['starts_on']! as String),
      archivedOn: switch (row['archived_on']) {
        final String d => DateTime.parse(d),
        _ => null,
      },
      reasons: [
        for (final r in reasons)
          PlanReason(
            ReasonCode.fromDb(r['code']! as String),
            (jsonDecode(r['args']! as String) as Map<String, Object?>)
                .cast<String, Object>(),
          ),
      ],
      days: [
        for (final d in days)
          StoredDay(
            id: d['id']! as int,
            weekday: d['weekday']! as int,
            isStrength: d['kind'] == 'strength',
            type: switch (d['day_type']) {
              final String t => DayType.fromDb(t),
              _ => null,
            },
            routineId: d['routine_id'] as int?,
            activity: switch (d['activity_code']) {
              final String a => ActivityType.fromDb(a),
              _ => null,
            },
            minutes: d['minutes'] as int?,
            exercises: byDay[d['id']! as int] ?? const [],
          ),
      ],
    );
  }

  @override
  Future<Result<StoredPlan>> savePlan(
    GeneratedPlan plan, {
    required bool spanish,
    required DateTime today,
    double? targetWeightKg,
  }) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      final day = dateOnly(today);
      final profile = await txn.query(
        'profile',
        where: 'id = ?',
        whereArgs: [_me],
      );
      if (profile.isEmpty) throw const NotFoundException();

      // 1. Archive the previous plan and hide its routines (history kept).
      final old = await txn.query(
        'training_plans',
        columns: ['id'],
        where: "profile_id = ? AND status = 'active'",
        whereArgs: [_me],
      );
      for (final o in old) {
        await txn.rawUpdate(
          'UPDATE routines SET archived_at = ?, updated_at = ? '
          'WHERE archived_at IS NULL AND id IN '
          '(SELECT routine_id FROM plan_days WHERE plan_id = ?)',
          [nowText(), nowText(), o['id']],
        );
        await txn.update(
          'training_plans',
          {'status': 'archived', 'archived_on': day},
          where: 'id = ?',
          whereArgs: [o['id']],
        );
      }

      // 2. The plan.
      final planId = await txn.insert('training_plans', {
        'profile_id': _me,
        'goal': plan.goal.dbValue,
        'split': plan.split.dbValue,
        'classification': plan.classification.code,
        'classifier': plan.classification.source,
        'daily_steps_target': plan.dailyStepsTarget,
        'bmr_kcal': plan.energy.bmr,
        'maintenance_kcal': plan.energy.maintenance,
        'target_kcal': plan.energy.targetIntake,
        'protein_g': plan.energy.proteinGrams.round(),
        'start_weight_kg': profile.first['body_weight_kg'],
        'target_weight_kg': targetWeightKg,
        'starts_on': day,
      });

      // 3. Strength days: a routine each, then the prescriptions.
      for (final d in plan.days) {
        final name = await _freeRoutineName(
          txn,
          'Coach · ${dayTitle(d, spanish: spanish)}',
        );
        final routineId = await txn.insert('routines', {
          'profile_id': _me,
          'name': name,
          'description': spanish
              ? 'Rutina generada por el coach'
              : 'Routine generated by the coach',
        });
        final dayId = await txn.insert('plan_days', {
          'plan_id': planId,
          'weekday': d.weekday,
          'kind': 'strength',
          'day_type': d.type.dbValue,
          'routine_id': routineId,
        });
        for (final (i, p) in d.exercises.indexed) {
          final exerciseId = await txn.insert('exercises', {
            'routine_id': routineId,
            'name': p.exercise.name(spanish: spanish),
            'muscle_group': p.exercise.muscleGroup.dbValue,
            'target_sets': p.sets,
            'target_reps': p.repsMin,
            'position': i + 1,
          });
          await txn.insert('plan_exercises', {
            'plan_day_id': dayId,
            'exercise_id': exerciseId,
            'catalog_code': p.exercise.dbValue,
            'position': i + 1,
            'sets': p.sets,
            'reps_min': p.repsMin,
            'reps_max': p.repsMax,
            'rest_seconds': p.restSeconds,
            'target_weight_kg': p.weightKg,
            'caution_area': p.caution?.dbValue,
          });
        }
      }
      for (final (i, r) in plan.reasons.indexed) {
        await txn.insert('plan_reasons', {
          'plan_id': planId,
          'position': i + 1,
          'code': r.code.dbValue,
          'args': jsonEncode(r.args),
        });
      }
      // 4. Cardio days.
      for (final c in plan.cardio) {
        await txn.insert('plan_days', {
          'plan_id': planId,
          'weekday': c.weekday,
          'kind': 'cardio',
          'activity_code': c.activity.dbValue,
          'minutes': c.minutes,
        });
      }
      final row = await txn.query(
        'training_plans',
        where: 'id = ?',
        whereArgs: [planId],
      );
      return _readPlan(txn, row.first);
    }),
  );

  /// "Full body A", "Torso B"…
  static String dayTitle(PlannedDay d, {required bool spanish}) {
    final repeated = switch (d.type) {
      DayType.fullBodyA || DayType.fullBodyB => false,
      _ => true,
    };
    final base = switch (d.type) {
      DayType.fullBodyA => spanish ? 'Cuerpo completo A' : 'Full body A',
      DayType.fullBodyB => spanish ? 'Cuerpo completo B' : 'Full body B',
      DayType.upper => spanish ? 'Torso' : 'Upper',
      DayType.lower => spanish ? 'Pierna' : 'Lower',
      DayType.push => spanish ? 'Empuje' : 'Push',
      DayType.pull => spanish ? 'Tirón' : 'Pull',
      DayType.legs => spanish ? 'Piernas' : 'Legs',
    };
    return repeated ? '$base ${d.letter}' : base;
  }

  Future<String> _freeRoutineName(DatabaseExecutor db, String base) async {
    for (var n = 1; ; n++) {
      final name = n == 1 ? base : '$base ($n)';
      final rows = await db.rawQuery(
        'SELECT 1 FROM routines WHERE profile_id = ? AND archived_at IS NULL '
        'AND name = ? COLLATE NOCASE',
        [_me, name],
      );
      if (rows.isEmpty) return name;
    }
  }

  // -------------------------------------------------------------- check-ins

  @override
  Future<Result<DayLog>> dayLog(DateTime day) => guard(() async {
    final logs = await _logs(_db, day, day);
    return logs.isEmpty ? DayLog(day: dayOf(day)) : logs.first;
  });

  @override
  Future<Result<List<DayLog>>> logsBetween(DateTime from, DateTime to) =>
      guard(() => _logs(_db, from, to));

  Future<List<DayLog>> _logs(
    DatabaseExecutor db,
    DateTime from,
    DateTime to,
  ) async {
    final checkins = await db.query(
      'daily_checkins',
      where: 'profile_id = ? AND day BETWEEN ? AND ?',
      whereArgs: [_me, dateOnly(from), dateOnly(to)],
      orderBy: 'day',
    );
    if (checkins.isEmpty) return [];
    final items = await db.rawQuery(
      'SELECT i.* FROM checkin_items i '
      'JOIN daily_checkins c ON c.id = i.checkin_id '
      'WHERE c.profile_id = ? AND c.day BETWEEN ? AND ? ORDER BY i.id',
      [_me, dateOnly(from), dateOnly(to)],
    );
    final byCheckin = <int, List<ItemLog>>{};
    for (final i in items) {
      byCheckin
          .putIfAbsent(i['checkin_id']! as int, () => [])
          .add(ItemLog.fromRow(i));
    }
    return [
      for (final c in checkins)
        DayLog(
          day: DateTime.parse(c['day']! as String),
          skipped: c['skipped'] == 1,
          stepsDone: c['steps_done'] == 1,
          items: byCheckin[c['id']! as int] ?? const [],
        ),
    ];
  }

  /// The check-in row of [day], created if needed; un-skips the day.
  Future<int> _checkin(DatabaseExecutor db, DateTime day) async {
    final d = dateOnly(day);
    await db.insert('daily_checkins', {
      'profile_id': _me,
      'day': d,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.update(
      'daily_checkins',
      {'skipped': 0},
      where: 'profile_id = ? AND day = ?',
      whereArgs: [_me, d],
    );
    final rows = await db.query(
      'daily_checkins',
      columns: ['id'],
      where: 'profile_id = ? AND day = ?',
      whereArgs: [_me, d],
    );
    return rows.first['id']! as int;
  }

  @override
  Future<Result<void>> completeExercise(
    DateTime day,
    StoredPrescription prescription, {
    required double weightKg,
    required int reps,
    required int sets,
    LoadFeedback? feedback,
  }) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      await _undo(txn, day, prescription.id);
      final current = await txn.query(
        'plan_exercises',
        columns: ['target_weight_kg'],
        where: 'id = ?',
        whereArgs: [prescription.id],
      );
      if (current.isEmpty) throw const NotFoundException();
      final target = (current.first['target_weight_kg'] as num?)?.toDouble();
      final d = dateOnly(day);

      // "Lifted more": heavier than the top set of the last session.
      final last = await txn.rawQuery(
        'SELECT MAX(weight_kg) AS w FROM workout_sets WHERE exercise_id = ? '
        'AND performed_on = (SELECT MAX(performed_on) FROM workout_sets '
        'WHERE exercise_id = ? AND performed_on < ?)',
        [prescription.exerciseId, prescription.exerciseId, d],
      );
      final previous = (last.first['w'] as num?)?.toDouble();
      final weightUp = previous != null && weightKg > previous;

      final checkinId = await _checkin(txn, day);
      final itemId = await txn.insert('checkin_items', {
        'checkin_id': checkinId,
        'plan_exercise_id': prescription.id,
        'sets_done': sets,
        'reps': reps,
        'weight_kg': weightKg,
        'previous_target_kg': target,
        'feedback': feedback?.dbValue,
        'weight_up': weightUp ? 1 : 0,
      });
      final next =
          (await txn.rawQuery(
                'SELECT COALESCE(MAX(set_number), 0) AS n FROM workout_sets '
                'WHERE exercise_id = ? AND performed_on = ?',
                [prescription.exerciseId, d],
              )).first['n']!
              as int;
      for (var s = 1; s <= sets; s++) {
        await txn.insert('workout_sets', {
          'exercise_id': prescription.exerciseId,
          'performed_on': d,
          'set_number': next + s,
          'weight_kg': weightKg,
          'reps': reps,
          'checkin_item_id': itemId,
        });
      }
      await txn.update(
        'plan_exercises',
        {
          'target_weight_kg': Progression.nextWeight(
            current: target,
            used: weightKg,
            repsDone: reps,
            repsMax: prescription.repsMax,
            incrementKg: prescription.exercise.incrementKg,
            feedback: feedback,
          ),
        },
        where: 'id = ?',
        whereArgs: [prescription.id],
      );
    }),
  );

  @override
  Future<Result<void>> undoExercise(DateTime day, int planExerciseId) =>
      guardWrite(
        _changes,
        () => _db.transaction((txn) => _undo(txn, day, planExerciseId)),
      );

  Future<void> _undo(
    DatabaseExecutor db,
    DateTime day,
    int planExerciseId,
  ) async {
    final rows = await db.rawQuery(
      'SELECT i.id, i.previous_target_kg FROM checkin_items i '
      'JOIN daily_checkins c ON c.id = i.checkin_id '
      'WHERE c.profile_id = ? AND c.day = ? AND i.plan_exercise_id = ?',
      [_me, dateOnly(day), planExerciseId],
    );
    if (rows.isEmpty) return;
    await db.update(
      'plan_exercises',
      {'target_weight_kg': rows.first['previous_target_kg']},
      where: 'id = ?',
      whereArgs: [planExerciseId],
    );
    // Its logged sets go with it (ON DELETE CASCADE).
    await db.delete(
      'checkin_items',
      where: 'id = ?',
      whereArgs: [rows.first['id']],
    );
  }

  @override
  Future<Result<void>> setCardioDone(DateTime day, int planDayId, bool done) =>
      guardWrite(
        _changes,
        () => _db.transaction((txn) async {
          final checkinId = await _checkin(txn, day);
          if (done) {
            await txn.insert('checkin_items', {
              'checkin_id': checkinId,
              'plan_day_id': planDayId,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          } else {
            await txn.delete(
              'checkin_items',
              where: 'checkin_id = ? AND plan_day_id = ?',
              whereArgs: [checkinId, planDayId],
            );
          }
        }),
      );

  @override
  Future<Result<void>> setStepsDone(DateTime day, bool done) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      final checkinId = await _checkin(txn, day);
      await txn.update(
        'daily_checkins',
        {'steps_done': done ? 1 : 0},
        where: 'id = ?',
        whereArgs: [checkinId],
      );
    }),
  );

  @override
  Future<Result<void>> setSkipped(DateTime day, bool skipped) => guardWrite(
    _changes,
    () => _db.transaction((txn) async {
      final checkinId = await _checkin(txn, day);
      if (!skipped) return;
      final items = await txn.query(
        'checkin_items',
        columns: ['plan_exercise_id'],
        where: 'checkin_id = ? AND plan_exercise_id IS NOT NULL',
        whereArgs: [checkinId],
      );
      for (final i in items) {
        await _undo(txn, day, i['plan_exercise_id']! as int);
      }
      await txn.delete(
        'checkin_items',
        where: 'checkin_id = ?',
        whereArgs: [checkinId],
      );
      await txn.update(
        'daily_checkins',
        {'skipped': 1, 'steps_done': 0},
        where: 'id = ?',
        whereArgs: [checkinId],
      );
    }),
  );

  // ------------------------------------------------------------ body weight

  @override
  Future<Result<void>> logBodyWeight(DateTime day, double weightKg) =>
      guardWrite(
        _changes,
        () => _db.transaction((txn) async {
          final d = dateOnly(day);
          await txn.insert('body_weight_logs', {
            'profile_id': _me,
            'day': d,
            'weight_kg': weightKg,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
          final latest = await txn.rawQuery(
            'SELECT MAX(day) AS d FROM body_weight_logs WHERE profile_id = ?',
            [_me],
          );
          if (latest.first['d'] == d) {
            await txn.update(
              'profile',
              {'body_weight_kg': weightKg, 'updated_at': nowText()},
              where: 'id = ?',
              whereArgs: [_me],
            );
          }
        }),
      );

  @override
  Future<Result<List<(DateTime, double)>>> bodyWeights() => guard(() async {
    final rows = await _db.query(
      'body_weight_logs',
      where: 'profile_id = ?',
      whereArgs: [_me],
      orderBy: 'day',
    );
    return [
      for (final r in rows)
        (
          DateTime.parse(r['day']! as String),
          (r['weight_kg']! as num).toDouble(),
        ),
    ];
  });

  @override
  Future<Result<List<(DateTime, double)>>> oneRepMaxHistory(int exerciseId) =>
      guard(() async {
        final rows = await _db.query(
          'workout_sets',
          columns: ['performed_on', 'weight_kg', 'reps'],
          where: 'exercise_id = ?',
          whereArgs: [exerciseId],
          orderBy: 'performed_on',
        );
        final best = <String, double>{};
        for (final r in rows) {
          final e1rm = ProgressCalculator.estimatedOneRepMax(
            (r['weight_kg']! as num).toDouble(),
            r['reps']! as int,
          );
          final d = r['performed_on']! as String;
          if (e1rm > (best[d] ?? 0)) best[d] = e1rm;
        }
        return [for (final e in best.entries) (DateTime.parse(e.key), e.value)];
      });
}
