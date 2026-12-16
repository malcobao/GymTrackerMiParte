# Local database

Everything is stored on the device in one SQLite file (`gym_tracker.db`):
a file in the app's private folder on Android/iOS, and IndexedDB (SQLite
compiled to WebAssembly) in the browser. The schema lives in
[`lib/application/helpers_db/app_database.dart`](../lib/application/helpers_db/local/app_database.dart).

## Training log (version 1)

```text
profile (1) ──< routines (N)        one owner, many training plans
routines (1) ──< exercises (N)       a plan has ordered exercises
exercises (1) ──< workout_sets (N)   every set lifted for an exercise
```

| Table | What one row is | Key columns |
| --- | --- | --- |
| `profile` | The app's owner (personal use: one row, `id = 1`) | name, birth date, sex, height, body weight (kg), experience, goal, weight unit |
| `routines` | A training plan, e.g. "Push day" | `profile_id` → profile, name, description, `archived_at` |
| `exercises` | One exercise of one routine | `routine_id` → routines, name, muscle group, target sets/reps, `position`, `archived_at` |
| `workout_sets` | One set actually lifted | `exercise_id` → exercises, `performed_on` (date), `set_number`, `weight_kg`, `reps` |

Calculated, never stored: age, BMI, volume (weight × reps), estimated 1RM
(Epley), every statistic and report. App preferences (language, theme,
accent colour) are device settings kept in shared_preferences.

## User data for the AI features (version 2)

Everything the classification and prediction steps need to know about the
user, beyond the basic profile (age, sex, height, weight, experience and
goal are already in `profile`). Collected by the training-profile
questionnaire (`application/presentation/pages/training_profile_screen.dart`).

```text
profile (1) ──1 lifestyle                       work, sleep, steps
profile (1) ──< training_availability (N)       one row per weekday
profile (1) ──< injuries (N)                    one row per body area
profile (1) ──< preferred_activities >── activity_types   (lookup, M:N)
profile (1) ──< strength_baselines   >── movements        (lookup)
profile (1) ──< calibration_sessions (1) ──< calibration_sets >── movements
```

| Table | What one row is | Key columns |
| --- | --- | --- |
| `activity_types` | Lookup (15 seeded rows): a cardio activity or sport | `code` PK, `kind` (cardio/sport), `met` (approx. energy cost) |
| `movements` | Lookup (10 seeded rows): a lift used to measure strength | `code` PK, `kind` (compound/calibration), `pattern` (squat, hinge, horizontal/vertical push, horizontal pull) |
| `lifestyle` | The user's day (1:1 with profile) | `profile_id` PK/FK, work schedule, occupation activity, work hours/week, sleep hours, daily steps |
| `training_availability` | A weekday the user can train | PK (`profile_id`, `weekday` 1–7), `minutes` 15–240 |
| `injuries` | A current injury or pain | `profile_id` FK, `body_area`, `severity`, `notes`; UNIQUE (`profile_id`, `body_area`) |
| `preferred_activities` | Profile ↔ activity (many-to-many) | PK (`profile_id`, `activity_code` → `activity_types`) |
| `strength_baselines` | Best known working set per movement | PK (`profile_id`, `movement_code` → `movements`), weight, reps, `rir`, `source` (reported/calibration/estimated), `feedback` (too_light/ok/too_heavy) |
| `calibration_sessions` | A beginner's light test session | `profile_id` FK, `status` (planned/completed), `completed_on`; at most one planned (partial UNIQUE index) |
| `calibration_sets` | One measured set of a calibration | PK (`session_id`, `movement_code`), weight, reps, `rir` 0–5 |

Why it is shaped this way:

* **Normalized**: lists are child tables (days, injuries, activities,
  baselines), never comma-separated text, so each value has a CHECK or a
  FOREIGN KEY. Activities and movements are lookup tables so a code can't be
  misspelled and they carry data the AI steps use (`met`, `pattern`).
* **Availability per weekday** (not "3 days × 60 min"): the routine
  generator can place sessions on real days, and each day can later have
  its own duration without a schema change.
* **Raw observations vs. estimates**: `calibration_sets` keeps what the
  beginner actually lifted; `strength_baselines` keeps the current best
  estimate per movement (from the user, a calibration, or the app). Typed
  lifts are replaced on each save; measured ones are kept.
* **Strength without testing a maximum**: estimated 1RM = Epley on
  `reps + rir` (reps in reserve count as reps the user could have done).
* **Answered vs. empty**: the questionnaire saves everything in one
  transaction, so a `lifestyle` row means every answer is final (no injury
  rows = "no injuries").
* Everything belongs to the profile (`ON DELETE CASCADE`), so "Delete all
  data" removes it too; lookup tables stay.

`application/services/user_features.dart` turns the profile and these tables into a
map of numbers (age, BMI, weekly minutes, sleep, shift work, injury
severity, relative strength per lift…), the input of the classification and
prediction steps.

**Extension points** (not built here): the goals onboarding adds its own
table(s) next to these and a step to `TrainingStep` in the questionnaire;
the routine generator writes `source = 'estimated'` baselines for accessory
exercises and reads `feedback`.

## Coach: plan, daily tracking and progress (version 3)

```text
exercise_catalog (1) ──< exercise_load_references >── movements   (lookup, 26 exercises)
exercise_catalog (1) ──< exercise_contraindications                (body areas it loads)
profile (1) ──< training_plans (1) ──< plan_days (1) ──< plan_exercises
                training_plans (1) ──< plan_reasons
                plan_days >── routines        plan_exercises >── exercises, exercise_catalog
profile (1) ──< daily_checkins (1) ──< checkin_items (1) ──< workout_sets
profile (1) ──< body_weight_logs
```

| Table | What one row is | Key columns |
| --- | --- | --- |
| `exercise_catalog` | Lookup: an exercise the generator can prescribe | `code` PK, slot (squat, hinge, horizontal push…), muscle group, equipment, kind, `increment_kg` |
| `exercise_load_references` | How to estimate its starting weight | PK (`exercise_code`, `movement_code`), `priority`, `ratio` (1RM ≈ ratio × 1RM of the baseline movement) |
| `exercise_contraindications` | A body area the exercise loads | PK (`exercise_code`, `body_area`) |
| `training_plans` | A generated plan; one active, old ones archived | goal, split, classification (+ classifier), daily steps target, BMR / maintenance / target kcal, protein, start and target weight, `starts_on`, `archived_on` |
| `plan_reasons` | Why the plan is the way it is (shown with sources) | PK (`plan_id`, `position`), `code`, `args` (JSON) |
| `plan_days` | A strength or cardio day of the week | `plan_id`, `weekday`, kind, day type, `routine_id` → routines (strength), activity + minutes (cardio) |
| `plan_exercises` | A prescription | `plan_day_id`, `exercise_id` → exercises, catalog code, sets, reps min–max, rest, `target_weight_kg` (moves with progression), caution area |
| `daily_checkins` | A day the user ticked something or said "I didn't go" | UNIQUE (`profile_id`, `day`), `skipped`, `steps_done` |
| `checkin_items` | A ticked exercise (what was lifted, how it felt) or cardio | `checkin_id`, `plan_exercise_id` **or** `plan_day_id`, sets, reps, weight, feedback, `weight_up`, `previous_target_kg` |
| `body_weight_logs` | A weigh-in | PK (`profile_id`, `day`), `weight_kg` |

`workout_sets` gets a nullable `checkin_item_id` (→ `checkin_items`, ON DELETE
CASCADE): sets logged from the checklist point to their item, so unticking it
removes exactly those sets. Sets logged by hand keep NULL.

Why it is shaped this way:

* **The plan reuses the original tables.** Each strength day is a real
  routine with real exercises, and ticking an exercise writes real
  `workout_sets`. The existing workout screen, statistics and reports work
  with the plan without any change.
* **Plans are archived, never deleted**, so the calendar of past weeks keeps
  the plan that applied on each day (`starts_on` / `archived_on`).
* **What was prescribed vs. what was done**: `plan_exercises` holds the
  target (it moves: double progression and "too light / too heavy");
  `checkin_items` holds what happened, including the previous target so an
  untick restores it exactly.
* **Faces are calculated, not stored** (`DayOutcome` in `application/services/predictions.dart`).
* Catalog, references and contraindications are lookup tables (not code
  only), so the database can explain every recommendation; a test checks
  they match the Dart catalog.

## Migrations

`AppDatabase.migrations` maps each version to its SQL. A new install runs
them all in order; an existing database runs only the missing ones
(`onUpgrade`), inside one transaction, so a failed upgrade changes nothing.
Version 2 only adds tables, so every existing row is kept (tested against a
real version-1 database file, and the upgraded schema is compared with a
fresh install).

## Integrity rules (enforced by SQLite itself)

| Rule | How |
| --- | --- |
| Foreign keys are checked | `PRAGMA foreign_keys = ON` on every connection (`onConfigure`) |
| A set must belong to an existing exercise, an exercise to an existing routine | `REFERENCES … ` on every child column, `NOT NULL` |
| Deleting a routine deletes its exercises | `exercises.routine_id … ON DELETE CASCADE` |
| History is never deleted by accident | `workout_sets.exercise_id … ON DELETE RESTRICT`: deleting an exercise (or a routine whose exercises) has sets fails |
| Valid values | `CHECK` on every column: name length 1–60, height 50–272 cm, body weight 20–400 kg, weight 0–1000 kg, reps 1–200, target sets 1–20, target reps 1–100, enum values, date format; v2: sleep 3–14 h, steps 0–60,000, work 0–100 h/week, 15–240 min per day, weekday 1–7, baseline reps 1–20, RIR 0–5 |
| One profile | `CHECK (id = 1)` |
| No duplicate names | `UNIQUE` index on `(profile_id, name COLLATE NOCASE) WHERE archived_at IS NULL` (and per routine for exercises) |
| No duplicate set numbers | `UNIQUE (exercise_id, performed_on, set_number)` |

The forms check the same limits on every keystroke (real-time validation,
[`lib/application/services/validation.dart`](../lib/application/services/validation.dart)); the database
is the final authority. Database errors are translated into friendly,
translated messages ([`lib/application/helpers_db/app_exception.dart`](../lib/application/helpers_db/errors/app_exception.dart)).

### Deleting with referential integrity

1. The user taps *Delete* and confirms.
2. The repository runs `DELETE`. If sets depend on the row, SQLite refuses
   (`FOREIGN KEY constraint failed`) and nothing changes.
3. The app counts the dependent sets and offers: **Archive** (hide it, keep
   the history; can be restored) or **Delete everything** (one transaction:
   delete the sets, then the row).

## Where each CRUD operation lives

UI → view model → repository (abstract) → SQLite implementation (SQL).

| Table | Create | Read | Update | Delete |
| --- | --- | --- | --- | --- |
| `profile` | `SqliteProfileRepository.saveProfile` (first time) | `getProfile` | `saveProfile` (afterwards; weight unit from Settings) | `SqliteDataRepository.deleteAllData` |
| `routines` | `SqliteRoutineRepository.createRoutine` | `listRoutines`, `getRoutine` | `updateRoutine`, `archiveRoutine`, `restoreRoutine` | `deleteRoutine` (`withHistory`) |
| `exercises` | `addExercise` | `listExercises`, `listAllExercises` (JOIN) | `updateExercise`, `reorderExercises`, `archiveExercise`, `restoreExercise` | `deleteExercise` (`withHistory`) |
| `workout_sets` | `SqliteWorkoutRepository.logSet` | `listSetsOn`, `listSetsForExercise`, `records` (3-table JOIN with filters) | `updateSet` | `deleteSet` (renumbers the rest) |

Screens that trigger them: `application/presentation/pages/profile_form_screen.dart`,
`application/presentation/pages/routine_list_screen.dart`, `application/presentation/pages/routine_detail_screen.dart`,
`application/presentation/pages/workout_screen.dart`, `application/presentation/pages/settings_screen.dart`.

## Statistics and reports

Both start from one parameterised query, `SqliteWorkoutRepository.records`
(`workout_sets JOIN exercises JOIN routines WHERE …`), and compute in pure
Dart so every number is unit-tested.

**Statistics** (`application/services/statistics.dart`, screen `application/presentation/pages/statistics_screen.dart`). Global
parameters: period (7/30/90 days, 12 months, all, custom range), routine,
exercise, muscle group.

1. KPIs: training days, sets, reps, total volume, average volume per session,
   average sets per session, best estimated 1RM (and exercise), week streak.
2. Progress over time — bar chart; parameters: metric (volume/sets/reps),
   grouping (day/week/month).
3. Estimated 1RM progress — line chart; parameter: exercise.
4. Distribution by muscle group — donut chart; parameter: metric.
5. Training days by weekday — bar chart.
6. Top exercises — ranking bars; parameters: rank by (volume/best 1RM), size
   (3/5/10).

**Reports** (`application/services/reports.dart`, screen `application/presentation/pages/reports_screen.dart`). Parameters: report
type, period, routine, exercise, muscle group, grouping (by period), sort
column and direction (also by tapping a column header). Every report has a
totals row (except records) and can be copied as CSV.

| Report | One row per | Columns |
| --- | --- | --- |
| Set log | set | date, routine, exercise, muscle group, set, weight, reps, volume |
| Summary by exercise | exercise | exercise, routine, muscle group, days, sets, reps, volume, top weight, best 1RM |
| Summary by period | day / week / month | period, days, sets, reps, volume, top weight |
| Personal records | exercise | exercise, muscle group, top weight + date, best 1RM + date |
