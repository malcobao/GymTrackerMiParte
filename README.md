# Gym Tracker

A personal gym tracker built with Flutter. Everything is stored **locally**
on the device (SQLite), works offline and needs no account. English and
Spanish.

- **Routines**: create, edit, archive/restore, delete; exercises with muscle
  group and targets, drag to reorder.
- **Workout**: log every set (weight × reps), edit or delete a set.
- **Statistics**: 8 KPIs and 5 animated charts, all filterable (period,
  routine, exercise, muscle group) and configurable (metric, grouping,
  ranking).
- **Reports**: set log, summary by exercise, summary by period, personal
  records; filters, grouping, sorting, totals, copy as CSV.
- **Settings**: profile, language, light/dark theme, accent colour, kg/lb,
  database row counts, load sample data, delete all data.
- **Coach** (AI): a personalised weekly plan with sets, reps and weights
  (and why, with scientific sources), a daily checklist with "too light /
  too heavy" and "I didn't go", a calendar of faces, and live predictions
  ("at this pace you reach your goal in ~N weeks"), with a motivational
  phrase each time the app opens.
- **Training profile** (data for the AI features): work schedule, sleep,
  daily steps, training days and minutes, experience, injuries, preferred
  sports/cardio, and strength (typed lifts, or a calibration session for
  beginners).

| Today | Calendar | Progress | Plan |
| --- | --- | --- | --- |
| ![](docs/screenshots/en_1_today.png) | ![](docs/screenshots/en_2_calendar.png) | ![](docs/screenshots/en_3_progress.png) | ![](docs/screenshots/en_4_plan.png) |

How the goals onboarding and the classifier (built in the other repository)
plug in: [`docs/INTEGRATION.md`](docs/INTEGRATION.md).

Database design, integrity rules and where each CRUD operation lives:
[`docs/DATABASE.md`](docs/DATABASE.md). Decisions: [`docs/DECISIONS.md`](docs/DECISIONS.md).

## Run

Requires Flutter 3.47 (Dart 3.13) or newer.

```sh
flutter pub get
flutter run -d chrome      # or an Android emulator / phone, or F5 in VS Code
```

On first launch the app asks for your profile. To try the statistics and
reports at once: **Settings → Load sample data** (3 routines, 8 weeks of
workouts).

The web build stores the database in the browser (IndexedDB) using the files
`web/sqlite3.wasm` and `web/sqflite_sw.js`, created with
`dart run sqflite_common_ffi_web:setup`.

## Checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

Repository tests run against a real in-memory SQLite (sqflite_common_ffi), so
foreign keys, CHECK and UNIQUE rules are tested for real.

## Translations

All texts live in `lib/l10n/app_en.arb` and `app_es.arb`, generated from
`tool/gen_arb.py` (both languages side by side, so none can be missing):

```sh
python tool/gen_arb.py
flutter gen-l10n
```

## Project structure

```
lib/
  main.dart            opens SQLite and starts ProviderScope (nothing else)
  l10n/                English / Spanish texts
  application/
    container.dart     dependency injection: every repository and service is a Riverpod provider
    helpers_db/        SQLite: schema, opening per platform, repositories (interfaces + sqlite_*)
    models/            data classes (profile, routine, exercise, set, plan, Result)
    services/          pure Dart logic: plan generator, predictions, statistics,
                       reports, validation, neural network (fatigue_network*.dart)
    management/        Riverpod notifiers and providers (state of each screen)
    presentation/
      app.dart         root widget (theme, language, router)
      router.dart      go_router + routes.dart
      theme.dart       design system
      pages/           one file per screen
      widgets/         shared widgets and charts
test/                  helpers_db, services, management, models, presentation
```

Architecture: layered, with state management fully in **Riverpod 3**
(`flutter_riverpod`) — views (`ConsumerWidget` / `ConsumerStatefulWidget`,
`*_screen.dart`) → providers and notifiers (`*_providers.dart`:
`Notifier`, `AsyncNotifier`, `FutureProvider`, families, autoDispose) →
repositories (abstract classes) → SQLite. Every dependency is a provider in
`lib/application/container.dart` and is replaced in tests with `overrides`. A
`databaseRevisionProvider` counter goes up after each write; every provider
that reads data watches it, so all screens refresh by themselves.
`go_router` for navigation. Spanish study guide: `docs/RIVERPOD.md`.
