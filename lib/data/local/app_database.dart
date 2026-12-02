import 'package:sqflite/sqflite.dart';

/// The local SQLite database, created on first launch and upgraded in place
/// by numbered migrations (see [migrations]); upgrades never drop user data.
///
/// ```text
///  version 1 (training log)
///  profile 1 ──< routines 1 ──< exercises 1 ──< workout_sets
///
///  version 2 (user data for the AI features)
///  profile 1 ──1 lifestyle
///  profile 1 ──< training_availability          (one row per weekday)
///  profile 1 ──< injuries                       (one row per body area)
///  profile 1 ──< preferred_activities >── 1 activity_types   (lookup)
///  profile 1 ──< strength_baselines   >── 1 movements        (lookup)
///  profile 1 ──< calibration_sessions 1 ──< calibration_sets >── movements
///
///  version 3 (coach: plan, daily tracking, progress)
///  exercise_catalog 1 ──< exercise_load_references >── movements
///  exercise_catalog 1 ──< exercise_contraindications
///  profile 1 ──< training_plans 1 ──< plan_days 1 ──< plan_exercises
///                training_plans 1 ──< plan_reasons
///                plan_days >── routines, plan_exercises >── exercises
///  profile 1 ──< daily_checkins 1 ──< checkin_items 1 ──< workout_sets
///  profile 1 ──< body_weight_logs
/// ```
///
/// Referential integrity is enforced by SQLite itself (`PRAGMA foreign_keys`):
/// * deleting a routine deletes its exercises (`ON DELETE CASCADE`), but
/// * an exercise with logged sets cannot be deleted (`ON DELETE RESTRICT`),
///   so a routine whose exercises have history cannot be deleted either.
///   The app then offers to archive it, or to delete the history explicitly.
abstract final class AppDatabase {
  static const fileName = 'gym_tracker.db';
  static const version = 3;

  /// Opens (and on first use creates) the database at [path] with [factory].
  /// Tests pass `inMemoryDatabasePath` and the FFI factory.
  static Future<Database> open(DatabaseFactory factory, String path) =>
      factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: version,
          // Foreign keys are off by default in SQLite: turn them on for every
          // connection, before anything else runs.
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          // A new install runs every migration in order, so a fresh database
          // and an upgraded one always end up with the same schema.
          onCreate: (db, version) => _migrate(db, 0, version),
          onUpgrade: _migrate,
        ),
      );

  /// Runs the migrations after [from] up to [to], inside the transaction
  /// sqflite opens for onCreate / onUpgrade: if anything fails, the database
  /// stays exactly as it was.
  static Future<void> _migrate(Database db, int from, int to) async {
    final batch = db.batch();
    for (var v = from + 1; v <= to; v++) {
      for (final statement in migrations[v]!) {
        batch.execute(statement);
      }
    }
    await batch.commit(noResult: true);
  }

  /// Every schema change, by the version it introduces. Never edit a released
  /// migration: add a new version instead. (Also in docs/DATABASE.md.)
  static const migrations = <int, List<String>>{
    1: schemaV1,
    2: schemaV2,
    3: schemaV3,
  };

  /// Version 1: the training log.
  static const schemaV1 = [
    // 1. The single user of the app (personal use): always id = 1.
    '''
CREATE TABLE profile (
  id               INTEGER PRIMARY KEY CHECK (id = 1),
  display_name     TEXT    NOT NULL CHECK (length(trim(display_name)) BETWEEN 1 AND 50),
  birth_date       TEXT    NOT NULL CHECK (birth_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  sex              TEXT    NOT NULL CHECK (sex IN ('male', 'female', 'unspecified')),
  height_cm        REAL    NOT NULL CHECK (height_cm BETWEEN 50 AND 272),
  body_weight_kg   REAL    NOT NULL CHECK (body_weight_kg BETWEEN 20 AND 400),
  experience_level TEXT    NOT NULL CHECK (experience_level IN ('beginner', 'intermediate', 'advanced')),
  goal             TEXT    NOT NULL CHECK (goal IN ('strength', 'muscle_gain', 'fat_loss', 'general_fitness')),
  weight_unit      TEXT    NOT NULL DEFAULT 'kg' CHECK (weight_unit IN ('kg', 'lb')),
  created_at       TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at       TEXT    NOT NULL DEFAULT (datetime('now'))
)''',
    // 2. Training plans. Archived routines (archived_at set) are hidden but
    //    keep their history.
    '''
CREATE TABLE routines (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id  INTEGER NOT NULL DEFAULT 1
              REFERENCES profile (id) ON UPDATE CASCADE ON DELETE RESTRICT,
  name        TEXT    NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 60),
  description TEXT    CHECK (description IS NULL OR length(description) <= 500),
  archived_at TEXT,
  created_at  TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at  TEXT    NOT NULL DEFAULT (datetime('now'))
)''',
    // Two active routines cannot share a name (case-insensitive).
    '''
CREATE UNIQUE INDEX routines_active_name_uq
  ON routines (profile_id, name COLLATE NOCASE) WHERE archived_at IS NULL''',
    // 3. Exercises of a routine, in the order given by position.
    '''
CREATE TABLE exercises (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  routine_id   INTEGER NOT NULL
               REFERENCES routines (id) ON UPDATE CASCADE ON DELETE CASCADE,
  name         TEXT    NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 60),
  muscle_group TEXT    CHECK (muscle_group IS NULL OR muscle_group IN
                 ('chest', 'back', 'shoulders', 'biceps', 'triceps', 'legs',
                  'glutes', 'core', 'full_body', 'other')),
  target_sets  INTEGER CHECK (target_sets IS NULL OR target_sets BETWEEN 1 AND 20),
  target_reps  INTEGER CHECK (target_reps IS NULL OR target_reps BETWEEN 1 AND 100),
  position     INTEGER NOT NULL CHECK (position >= 1),
  archived_at  TEXT,
  created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at   TEXT    NOT NULL DEFAULT (datetime('now'))
)''',
    'CREATE INDEX exercises_routine_idx ON exercises (routine_id, position)',
    '''
CREATE UNIQUE INDEX exercises_active_name_uq
  ON exercises (routine_id, name COLLATE NOCASE) WHERE archived_at IS NULL''',
    // 4. Every set lifted. RESTRICT: history is never deleted by accident.
    '''
CREATE TABLE workout_sets (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  exercise_id  INTEGER NOT NULL
               REFERENCES exercises (id) ON UPDATE CASCADE ON DELETE RESTRICT,
  performed_on TEXT    NOT NULL CHECK (performed_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  set_number   INTEGER NOT NULL CHECK (set_number >= 1),
  weight_kg    REAL    NOT NULL CHECK (weight_kg BETWEEN 0 AND 1000),
  reps         INTEGER NOT NULL CHECK (reps BETWEEN 1 AND 200),
  created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
  UNIQUE (exercise_id, performed_on, set_number)
)''',
    '''
CREATE INDEX workout_sets_date_idx ON workout_sets (performed_on)''',
  ];

  /// Version 2: what the AI features need to know about the user. Only new
  /// tables, so upgrading keeps every existing row untouched. Everything here
  /// belongs to the profile and is deleted with it (ON DELETE CASCADE).
  static const schemaV2 = [
    // Lookup: cardio activities and sports. `met` is the approximate energy
    // cost (metabolic equivalent) the prediction step can use.
    '''
CREATE TABLE activity_types (
  code TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('cardio', 'sport')),
  met  REAL NOT NULL CHECK (met BETWEEN 1 AND 20)
) WITHOUT ROWID''',
    '''
INSERT INTO activity_types (code, kind, met) VALUES
  ('walking', 'cardio', 3.5), ('running', 'cardio', 9.8),
  ('cycling', 'cardio', 7.5), ('swimming', 'cardio', 7.0),
  ('rowing', 'cardio', 7.0), ('elliptical', 'cardio', 5.0),
  ('jump_rope', 'cardio', 11.0), ('hiking', 'cardio', 6.0),
  ('football', 'sport', 7.0), ('basketball', 'sport', 6.5),
  ('volleyball', 'sport', 4.0), ('tennis', 'sport', 7.3),
  ('martial_arts', 'sport', 10.3), ('dancing', 'sport', 5.0),
  ('yoga', 'sport', 2.5)''',
    // Lookup: movements used to measure strength. `pattern` links each
    // barbell lift to the lighter dumbbell movement beginners calibrate with.
    '''
CREATE TABLE movements (
  code    TEXT PRIMARY KEY,
  kind    TEXT NOT NULL CHECK (kind IN ('compound', 'calibration')),
  pattern TEXT NOT NULL CHECK (pattern IN
            ('squat', 'hinge', 'horizontal_push', 'vertical_push', 'horizontal_pull'))
) WITHOUT ROWID''',
    '''
INSERT INTO movements (code, kind, pattern) VALUES
  ('squat', 'compound', 'squat'),
  ('bench_press', 'compound', 'horizontal_push'),
  ('deadlift', 'compound', 'hinge'),
  ('overhead_press', 'compound', 'vertical_push'),
  ('barbell_row', 'compound', 'horizontal_pull'),
  ('goblet_squat', 'calibration', 'squat'),
  ('dumbbell_bench_press', 'calibration', 'horizontal_push'),
  ('dumbbell_romanian_deadlift', 'calibration', 'hinge'),
  ('dumbbell_shoulder_press', 'calibration', 'vertical_push'),
  ('dumbbell_row', 'calibration', 'horizontal_pull')''',
    // 1:1 with profile: work, sleep and everyday movement.
    '''
CREATE TABLE lifestyle (
  profile_id          INTEGER PRIMARY KEY
                      REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  work_schedule       TEXT    NOT NULL CHECK (work_schedule IN
                        ('day', 'night', 'rotating', 'flexible', 'none')),
  occupation_activity TEXT    NOT NULL CHECK (occupation_activity IN
                        ('sedentary', 'standing', 'physical')),
  work_hours_per_week INTEGER NOT NULL CHECK (work_hours_per_week BETWEEN 0 AND 100),
  sleep_hours         REAL    NOT NULL CHECK (sleep_hours BETWEEN 3 AND 14),
  daily_steps         INTEGER NOT NULL CHECK (daily_steps BETWEEN 0 AND 60000),
  created_at          TEXT    NOT NULL DEFAULT (datetime('now')),
  updated_at          TEXT    NOT NULL DEFAULT (datetime('now'))
)''',
    // Which weekdays the user can train (1 = Monday … 7 = Sunday) and for how
    // long. One row per day, so each day can have its own duration.
    '''
CREATE TABLE training_availability (
  profile_id INTEGER NOT NULL
             REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  weekday    INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7),
  minutes    INTEGER NOT NULL CHECK (minutes BETWEEN 15 AND 240),
  PRIMARY KEY (profile_id, weekday)
) WITHOUT ROWID''',
    // Current injuries or pain, one per body area.
    '''
CREATE TABLE injuries (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id INTEGER NOT NULL
             REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  body_area  TEXT    NOT NULL CHECK (body_area IN
               ('neck', 'shoulder', 'elbow', 'wrist', 'upper_back',
                'lower_back', 'hip', 'knee', 'ankle', 'other')),
  severity   TEXT    NOT NULL CHECK (severity IN ('mild', 'moderate', 'severe')),
  notes      TEXT    CHECK (notes IS NULL OR length(notes) <= 200),
  created_at TEXT    NOT NULL DEFAULT (datetime('now')),
  UNIQUE (profile_id, body_area)
)''',
    // Many-to-many: the activities the user enjoys or already does.
    '''
CREATE TABLE preferred_activities (
  profile_id    INTEGER NOT NULL
                REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  activity_code TEXT    NOT NULL
                REFERENCES activity_types (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  PRIMARY KEY (profile_id, activity_code)
) WITHOUT ROWID''',
    // The best known working weight per movement. `source` says where it
    // came from: typed by the user, measured in a calibration session, or
    // estimated by the app (accessories, step 4). `feedback` is the user's
    // "too light / too heavy" once they have used it.
    '''
CREATE TABLE strength_baselines (
  profile_id    INTEGER NOT NULL
                REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  movement_code TEXT    NOT NULL
                REFERENCES movements (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  weight_kg     REAL    NOT NULL CHECK (weight_kg BETWEEN 0 AND 1000),
  reps          INTEGER NOT NULL CHECK (reps BETWEEN 1 AND 20),
  rir           INTEGER CHECK (rir IS NULL OR rir BETWEEN 0 AND 5),
  source        TEXT    NOT NULL CHECK (source IN ('reported', 'calibration', 'estimated')),
  feedback      TEXT    CHECK (feedback IS NULL OR feedback IN ('too_light', 'ok', 'too_heavy')),
  updated_at    TEXT    NOT NULL DEFAULT (datetime('now')),
  PRIMARY KEY (profile_id, movement_code)
) WITHOUT ROWID''',
    // A light test session for beginners: planned, then completed with one
    // measured set per movement.
    '''
CREATE TABLE calibration_sessions (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id   INTEGER NOT NULL
               REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  status       TEXT    NOT NULL DEFAULT 'planned'
               CHECK (status IN ('planned', 'completed')),
  completed_on TEXT    CHECK (completed_on IS NULL OR
                 completed_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  created_at   TEXT    NOT NULL DEFAULT (datetime('now')),
  CHECK ((status = 'completed') = (completed_on IS NOT NULL))
)''',
    // At most one planned session at a time.
    "CREATE UNIQUE INDEX calibration_sessions_planned_uq "
        "ON calibration_sessions (profile_id) WHERE status = 'planned'",
    // What the user lifted in the calibration session and how hard it felt:
    // reps in reserve (RIR, "how many more could you have done"; 5 = 5+).
    '''
CREATE TABLE calibration_sets (
  session_id    INTEGER NOT NULL
                REFERENCES calibration_sessions (id) ON UPDATE CASCADE ON DELETE CASCADE,
  movement_code TEXT    NOT NULL
                REFERENCES movements (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  weight_kg     REAL    NOT NULL CHECK (weight_kg BETWEEN 0 AND 1000),
  reps          INTEGER NOT NULL CHECK (reps BETWEEN 1 AND 20),
  rir           INTEGER NOT NULL CHECK (rir BETWEEN 0 AND 5),
  PRIMARY KEY (session_id, movement_code)
) WITHOUT ROWID''',
  ];

  /// Version 3: the coach (plan, daily tracking, progress). New tables plus
  /// one nullable column in `workout_sets`, so every existing row is kept.
  static const schemaV3 = [
    // Lookup: exercises the plan generator can prescribe.
    '''
CREATE TABLE exercise_catalog (
  code         TEXT PRIMARY KEY,
  slot         TEXT NOT NULL CHECK (slot IN
                ('squat', 'hinge', 'lunge', 'knee_flexion', 'knee_extension', 'calves',
                'horizontal_push', 'incline_push', 'vertical_push', 'lateral_raise',
                'triceps', 'horizontal_pull', 'vertical_pull', 'rear_delt', 'biceps', 'core')),
  muscle_group TEXT NOT NULL CHECK (muscle_group IN
                ('chest', 'back', 'shoulders', 'biceps', 'triceps', 'legs',
                'glutes', 'core', 'full_body', 'other')),
  equipment    TEXT NOT NULL CHECK (equipment IN
                ('barbell', 'dumbbell', 'machine', 'cable', 'bodyweight')),
  kind         TEXT NOT NULL CHECK (kind IN ('compound', 'accessory')),
  increment_kg REAL NOT NULL CHECK (increment_kg BETWEEN 0 AND 10)
) WITHOUT ROWID''',
    '''
INSERT INTO exercise_catalog (code, slot, muscle_group, equipment, kind, increment_kg) VALUES
  ('back_squat', 'squat', 'legs', 'barbell', 'compound', 2.5),
  ('goblet_squat', 'squat', 'legs', 'dumbbell', 'compound', 2.0),
  ('leg_press', 'squat', 'legs', 'machine', 'compound', 5.0),
  ('deadlift', 'hinge', 'back', 'barbell', 'compound', 2.5),
  ('romanian_deadlift', 'hinge', 'legs', 'barbell', 'accessory', 2.5),
  ('dumbbell_rdl', 'hinge', 'legs', 'dumbbell', 'compound', 2.0),
  ('hip_thrust', 'hinge', 'glutes', 'barbell', 'accessory', 2.5),
  ('split_squat', 'lunge', 'legs', 'dumbbell', 'accessory', 1.0),
  ('leg_curl', 'knee_flexion', 'legs', 'machine', 'accessory', 2.5),
  ('leg_extension', 'knee_extension', 'legs', 'machine', 'accessory', 2.5),
  ('calf_raise', 'calves', 'legs', 'machine', 'accessory', 5.0),
  ('bench_press', 'horizontal_push', 'chest', 'barbell', 'compound', 2.5),
  ('dumbbell_bench_press', 'horizontal_push', 'chest', 'dumbbell', 'compound', 2.0),
  ('push_up', 'horizontal_push', 'chest', 'bodyweight', 'accessory', 0.0),
  ('incline_dumbbell_press', 'incline_push', 'chest', 'dumbbell', 'accessory', 2.0),
  ('overhead_press', 'vertical_push', 'shoulders', 'barbell', 'compound', 2.5),
  ('dumbbell_shoulder_press', 'vertical_push', 'shoulders', 'dumbbell', 'compound', 2.0),
  ('lateral_raise', 'lateral_raise', 'shoulders', 'dumbbell', 'accessory', 1.0),
  ('triceps_pushdown', 'triceps', 'triceps', 'cable', 'accessory', 2.5),
  ('barbell_row', 'horizontal_pull', 'back', 'barbell', 'compound', 2.5),
  ('dumbbell_row', 'horizontal_pull', 'back', 'dumbbell', 'compound', 2.0),
  ('seated_cable_row', 'horizontal_pull', 'back', 'cable', 'accessory', 2.5),
  ('lat_pulldown', 'vertical_pull', 'back', 'cable', 'compound', 2.5),
  ('face_pull', 'rear_delt', 'shoulders', 'cable', 'accessory', 2.5),
  ('biceps_curl', 'biceps', 'biceps', 'dumbbell', 'accessory', 1.0),
  ('dead_bug', 'core', 'core', 'bodyweight', 'accessory', 0.0)''',
    // How to estimate a starting weight: 1RM ≈ ratio × 1RM of a baseline
    // movement, trying the references in priority order.
    '''
CREATE TABLE exercise_load_references (
  exercise_code TEXT    NOT NULL
                REFERENCES exercise_catalog (code) ON UPDATE CASCADE ON DELETE CASCADE,
  movement_code TEXT    NOT NULL
                REFERENCES movements (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  priority      INTEGER NOT NULL CHECK (priority >= 1),
  ratio         REAL    NOT NULL CHECK (ratio > 0 AND ratio <= 5),
  PRIMARY KEY (exercise_code, movement_code),
  UNIQUE (exercise_code, priority)
) WITHOUT ROWID''',
    '''
INSERT INTO exercise_load_references (exercise_code, movement_code, priority, ratio) VALUES
  ('back_squat', 'squat', 1, 1.0),
  ('goblet_squat', 'goblet_squat', 1, 1.0),
  ('goblet_squat', 'squat', 2, 0.3),
  ('leg_press', 'squat', 1, 1.3),
  ('leg_press', 'goblet_squat', 2, 3.0),
  ('deadlift', 'deadlift', 1, 1.0),
  ('romanian_deadlift', 'deadlift', 1, 0.6),
  ('dumbbell_rdl', 'dumbbell_romanian_deadlift', 1, 1.0),
  ('dumbbell_rdl', 'deadlift', 2, 0.25),
  ('hip_thrust', 'deadlift', 1, 0.7),
  ('hip_thrust', 'dumbbell_romanian_deadlift', 2, 2.0),
  ('split_squat', 'squat', 1, 0.15),
  ('split_squat', 'goblet_squat', 2, 0.5),
  ('leg_curl', 'deadlift', 1, 0.25),
  ('leg_curl', 'dumbbell_romanian_deadlift', 2, 1.0),
  ('leg_extension', 'squat', 1, 0.3),
  ('leg_extension', 'goblet_squat', 2, 1.0),
  ('calf_raise', 'squat', 1, 0.5),
  ('calf_raise', 'goblet_squat', 2, 1.5),
  ('bench_press', 'bench_press', 1, 1.0),
  ('dumbbell_bench_press', 'dumbbell_bench_press', 1, 1.0),
  ('dumbbell_bench_press', 'bench_press', 2, 0.35),
  ('incline_dumbbell_press', 'bench_press', 1, 0.3),
  ('incline_dumbbell_press', 'dumbbell_bench_press', 2, 0.8),
  ('overhead_press', 'overhead_press', 1, 1.0),
  ('dumbbell_shoulder_press', 'dumbbell_shoulder_press', 1, 1.0),
  ('dumbbell_shoulder_press', 'overhead_press', 2, 0.35),
  ('lateral_raise', 'overhead_press', 1, 0.15),
  ('lateral_raise', 'dumbbell_shoulder_press', 2, 0.4),
  ('triceps_pushdown', 'bench_press', 1, 0.3),
  ('triceps_pushdown', 'dumbbell_bench_press', 2, 0.9),
  ('barbell_row', 'barbell_row', 1, 1.0),
  ('dumbbell_row', 'dumbbell_row', 1, 1.0),
  ('dumbbell_row', 'barbell_row', 2, 0.4),
  ('seated_cable_row', 'barbell_row', 1, 0.8),
  ('seated_cable_row', 'dumbbell_row', 2, 1.6),
  ('lat_pulldown', 'barbell_row', 1, 0.8),
  ('lat_pulldown', 'dumbbell_row', 2, 1.6),
  ('face_pull', 'barbell_row', 1, 0.3),
  ('face_pull', 'dumbbell_row', 2, 0.6),
  ('biceps_curl', 'barbell_row', 1, 0.15),
  ('biceps_curl', 'dumbbell_row', 2, 0.45)''',
    // Body areas each exercise loads (avoided or flagged when injured).
    '''
CREATE TABLE exercise_contraindications (
  exercise_code TEXT NOT NULL
                REFERENCES exercise_catalog (code) ON UPDATE CASCADE ON DELETE CASCADE,
  body_area     TEXT NOT NULL CHECK (body_area IN
                  ('neck', 'shoulder', 'elbow', 'wrist', 'upper_back',
                'lower_back', 'hip', 'knee', 'ankle', 'other')),
  PRIMARY KEY (exercise_code, body_area)
) WITHOUT ROWID''',
    '''
INSERT INTO exercise_contraindications (exercise_code, body_area) VALUES
  ('back_squat', 'knee'),
  ('back_squat', 'lower_back'),
  ('goblet_squat', 'knee'),
  ('leg_press', 'knee'),
  ('deadlift', 'lower_back'),
  ('romanian_deadlift', 'lower_back'),
  ('dumbbell_rdl', 'lower_back'),
  ('hip_thrust', 'hip'),
  ('split_squat', 'knee'),
  ('leg_curl', 'knee'),
  ('leg_extension', 'knee'),
  ('calf_raise', 'ankle'),
  ('bench_press', 'shoulder'),
  ('bench_press', 'elbow'),
  ('bench_press', 'wrist'),
  ('dumbbell_bench_press', 'shoulder'),
  ('dumbbell_bench_press', 'wrist'),
  ('push_up', 'shoulder'),
  ('push_up', 'wrist'),
  ('incline_dumbbell_press', 'shoulder'),
  ('overhead_press', 'shoulder'),
  ('overhead_press', 'lower_back'),
  ('dumbbell_shoulder_press', 'shoulder'),
  ('lateral_raise', 'shoulder'),
  ('triceps_pushdown', 'elbow'),
  ('barbell_row', 'lower_back'),
  ('lat_pulldown', 'shoulder'),
  ('lat_pulldown', 'elbow'),
  ('biceps_curl', 'elbow'),
  ('biceps_curl', 'wrist')''',
    // A generated plan. Old plans are archived (history and calendar keep
    // working); only one is active. Energy numbers are a snapshot of the
    // prediction made when the plan was generated.
    '''
CREATE TABLE training_plans (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id         INTEGER NOT NULL
                     REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  status             TEXT    NOT NULL DEFAULT 'active'
                     CHECK (status IN ('active', 'archived')),
  goal               TEXT    NOT NULL CHECK (goal IN
                       ('strength', 'muscle_gain', 'fat_loss', 'general_fitness')),
  split              TEXT    NOT NULL CHECK (split IN
                       ('full_body', 'upper_lower', 'push_pull_legs', 'ppl_upper_lower')),
  classification     TEXT    NOT NULL CHECK (length(classification) BETWEEN 3 AND 60),
  classifier         TEXT    NOT NULL DEFAULT 'rules'
                     CHECK (length(classifier) BETWEEN 1 AND 40),
  daily_steps_target INTEGER NOT NULL CHECK (daily_steps_target BETWEEN 0 AND 60000),
  bmr_kcal           REAL    NOT NULL CHECK (bmr_kcal BETWEEN 500 AND 5000),
  maintenance_kcal   REAL    NOT NULL CHECK (maintenance_kcal BETWEEN 800 AND 8000),
  target_kcal        REAL    NOT NULL CHECK (target_kcal BETWEEN 800 AND 8000),
  protein_g          INTEGER NOT NULL CHECK (protein_g BETWEEN 20 AND 500),
  start_weight_kg    REAL    NOT NULL CHECK (start_weight_kg BETWEEN 20 AND 400),
  target_weight_kg   REAL    CHECK (target_weight_kg IS NULL OR target_weight_kg BETWEEN 20 AND 400),
  starts_on          TEXT    NOT NULL CHECK (starts_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  archived_on        TEXT    CHECK (archived_on IS NULL OR archived_on GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  created_at         TEXT    NOT NULL DEFAULT (datetime('now')),
  CHECK ((status = 'archived') = (archived_on IS NOT NULL))
)''',
    "CREATE UNIQUE INDEX training_plans_active_uq "
        "ON training_plans (profile_id) WHERE status = 'active'",
    // The weekly schedule: a strength session (linked to a routine, so the
    // existing workout, statistics and reports screens work with it) or a
    // cardio session.
    '''
CREATE TABLE plan_days (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  plan_id       INTEGER NOT NULL
                REFERENCES training_plans (id) ON UPDATE CASCADE ON DELETE CASCADE,
  weekday       INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7),
  kind          TEXT    NOT NULL CHECK (kind IN ('strength', 'cardio')),
  day_type      TEXT    CHECK (day_type IS NULL OR day_type IN
                  ('full_body_a', 'full_body_b', 'upper', 'lower', 'push', 'pull', 'legs')),
  routine_id    INTEGER REFERENCES routines (id) ON UPDATE CASCADE ON DELETE SET NULL,
  activity_code TEXT    REFERENCES activity_types (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  minutes       INTEGER CHECK (minutes IS NULL OR minutes BETWEEN 5 AND 240),
  UNIQUE (plan_id, weekday, kind),
  CHECK ((kind = 'strength' AND day_type IS NOT NULL AND activity_code IS NULL)
      OR (kind = 'cardio' AND day_type IS NULL AND activity_code IS NOT NULL
          AND minutes IS NOT NULL))
)''',
    // Why the plan is the way it is, in order (shown with its sources).
    // `args` holds the few values the sentence needs, as JSON.
    '''
CREATE TABLE plan_reasons (
  plan_id  INTEGER NOT NULL
           REFERENCES training_plans (id) ON UPDATE CASCADE ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position >= 1),
  code     TEXT    NOT NULL CHECK (code IN
             ('frequency', 'fatigue_reduced', 'level_cap', 'time_short_sessions',
                'reps_for_goal', 'progression', 'starting_weights', 'calibration_pending',
                'injury_avoided', 'injury_caution', 'steps', 'cardio', 'energy', 'protein')),
  args     TEXT    NOT NULL DEFAULT '{}' CHECK (length(args) <= 500),
  PRIMARY KEY (plan_id, position)
) WITHOUT ROWID''',
    'CREATE INDEX plan_days_routine_idx ON plan_days (routine_id)',
    // What to do in each strength session; `target_weight_kg` moves with
    // the user's results (progression and "too light / too heavy").
    '''
CREATE TABLE plan_exercises (
  id               INTEGER PRIMARY KEY AUTOINCREMENT,
  plan_day_id      INTEGER NOT NULL
                   REFERENCES plan_days (id) ON UPDATE CASCADE ON DELETE CASCADE,
  exercise_id      INTEGER NOT NULL
                   REFERENCES exercises (id) ON UPDATE CASCADE ON DELETE CASCADE,
  catalog_code     TEXT    NOT NULL
                   REFERENCES exercise_catalog (code) ON UPDATE CASCADE ON DELETE RESTRICT,
  position         INTEGER NOT NULL CHECK (position >= 1),
  sets             INTEGER NOT NULL CHECK (sets BETWEEN 1 AND 10),
  reps_min         INTEGER NOT NULL CHECK (reps_min BETWEEN 1 AND 50),
  reps_max         INTEGER NOT NULL CHECK (reps_max BETWEEN reps_min AND 50),
  rest_seconds     INTEGER NOT NULL CHECK (rest_seconds BETWEEN 15 AND 600),
  target_weight_kg REAL    CHECK (target_weight_kg IS NULL OR target_weight_kg BETWEEN 0 AND 1000),
  caution_area     TEXT    CHECK (caution_area IS NULL OR caution_area IN
                     ('neck', 'shoulder', 'elbow', 'wrist', 'upper_back',
                'lower_back', 'hip', 'knee', 'ankle', 'other')),
  UNIQUE (plan_day_id, position)
)''',
    'CREATE INDEX plan_exercises_exercise_idx ON plan_exercises (exercise_id)',
    // One row per day the user opened the checklist or said "I didn't go".
    '''
CREATE TABLE daily_checkins (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id INTEGER NOT NULL
             REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  day        TEXT    NOT NULL CHECK (day GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  skipped    INTEGER NOT NULL DEFAULT 0 CHECK (skipped IN (0, 1)),
  steps_done INTEGER NOT NULL DEFAULT 0 CHECK (steps_done IN (0, 1)),
  created_at TEXT    NOT NULL DEFAULT (datetime('now')),
  UNIQUE (profile_id, day),
  CHECK (NOT (skipped = 1 AND steps_done = 1))
)''',
    // A ticked item of the checklist: an exercise (with what was lifted) or
    // a cardio session.
    '''
CREATE TABLE checkin_items (
  id                 INTEGER PRIMARY KEY AUTOINCREMENT,
  checkin_id         INTEGER NOT NULL
                     REFERENCES daily_checkins (id) ON UPDATE CASCADE ON DELETE CASCADE,
  plan_exercise_id   INTEGER REFERENCES plan_exercises (id) ON UPDATE CASCADE ON DELETE CASCADE,
  plan_day_id        INTEGER REFERENCES plan_days (id) ON UPDATE CASCADE ON DELETE CASCADE,
  sets_done          INTEGER CHECK (sets_done IS NULL OR sets_done BETWEEN 1 AND 10),
  reps               INTEGER CHECK (reps IS NULL OR reps BETWEEN 1 AND 50),
  weight_kg          REAL    CHECK (weight_kg IS NULL OR weight_kg BETWEEN 0 AND 1000),
  previous_target_kg REAL    CHECK (previous_target_kg IS NULL OR previous_target_kg BETWEEN 0 AND 1000),
  feedback           TEXT    CHECK (feedback IS NULL OR feedback IN ('too_light', 'ok', 'too_heavy')),
  weight_up          INTEGER NOT NULL DEFAULT 0 CHECK (weight_up IN (0, 1)),
  created_at         TEXT    NOT NULL DEFAULT (datetime('now')),
  CHECK ((plan_exercise_id IS NULL) <> (plan_day_id IS NULL)),
  CHECK (plan_exercise_id IS NULL
      OR (sets_done IS NOT NULL AND reps IS NOT NULL AND weight_kg IS NOT NULL)),
  UNIQUE (checkin_id, plan_exercise_id),
  UNIQUE (checkin_id, plan_day_id)
)''',
    'CREATE INDEX checkin_items_plan_exercise_idx ON checkin_items (plan_exercise_id)',
    // Body weight over time: the real data the weight prediction learns from.
    '''
CREATE TABLE body_weight_logs (
  profile_id INTEGER NOT NULL
             REFERENCES profile (id) ON UPDATE CASCADE ON DELETE CASCADE,
  day        TEXT    NOT NULL CHECK (day GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'),
  weight_kg  REAL    NOT NULL CHECK (weight_kg BETWEEN 20 AND 400),
  PRIMARY KEY (profile_id, day)
) WITHOUT ROWID''',
    // Sets logged from the checklist point to their item; unticking the item
    // deletes them (CASCADE). Sets logged by hand keep NULL.
    'ALTER TABLE workout_sets ADD COLUMN checkin_item_id INTEGER '
        'REFERENCES checkin_items (id) ON UPDATE CASCADE ON DELETE CASCADE',
    'CREATE INDEX workout_sets_checkin_item_idx ON workout_sets (checkin_item_id)',
  ];
}
