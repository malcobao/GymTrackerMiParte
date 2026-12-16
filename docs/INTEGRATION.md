# Integración con los pasos 2 y 3

Este repositorio (**GymTrackerMiParte**) contiene la app original más:

| Paso | Qué es | Dónde está |
| --- | --- | --- |
| 1 | Datos del usuario (estilo de vida, disponibilidad, lesiones, deportes, fuerza, calibración) | `application/presentation/pages/training_profile_screen.dart`, tablas versión 2 |
| 4 | Predicción: rutina con series, repeticiones y pesos; calorías; proyecciones | `application/services/plan_generator.dart`, `energy_model.dart`, `predictions.dart` |
| 5 | Seguimiento diario: checklist por ejercicio y cardio, "hoy no fui", muy liviano / muy pesado | pestaña **Coach → Hoy** |
| 6 | Calendario con caritas (😄 todo hecho o más peso, 😐 en parte, 😢 no fue, ⭐ cardio) | **Coach → Calendario** |
| 7 | Progreso en vivo: "si sigues así llegas en ~N semanas", constancia, peso, fuerza, frase motivacional | **Coach → Progreso** y **Hoy** |

Los pasos **2 (onboarding de objetivos)** y **3 (clasificación)** se hacen en el
otro repositorio. Esta app ya funciona de punta a punta con implementaciones
simples de esos dos pasos, para que se puedan reemplazar sin tocar nada más.

## Los tres contratos (`lib/application/services/contracts.dart`)

```dart
// Paso 2: los objetivos del usuario. El primero es el principal.
abstract interface class GoalSource {
  Future<List<UserGoal>> goalsFor(UserProfile profile);
}

// Paso 3: el perfil del usuario ("principiante con poco tiempo y mucho cansancio").
abstract interface class UserClassifier {
  UserClassification classify(ClassifierInput input);
}

// Paso 3 extra (opcional): progresando / estancado / riesgo de sobreentrenamiento.
abstract interface class WeeklyStatusClassifier {
  WeeklyStatus classify(List<WeekSummary> weeksOldestFirst);
}
```

| Contrato | Implementación actual (reemplazable) | Qué recibe | Qué devuelve |
| --- | --- | --- | --- |
| `GoalSource` | `ProfileGoalSource`: el objetivo único de `profile.goal` | el perfil | `UserGoal(kind, targetBodyWeightKg?, targetLift?, targetLiftKg?)` |
| `UserClassifier` | `RuleBasedClassifier`: reglas de expertos | `ClassifierInput`: perfil, datos del paso 1 y `features` (de `UserFeatures`, paso 1) | `UserClassification(experience, timeAvailability, fatigue, source)` |
| `WeeklyStatusClassifier` | ninguna (la tarjeta no se muestra) | las últimas 4 semanas (`WeekSummary`: sesiones planificadas, hechas, saltadas, volumen, "muy pesado", subidas de peso) | `WeeklyStatus` |

* Si un objetivo trae un **peso o un levantamiento meta**, la pantalla de
  Progreso lo usa. Si no trae ninguno, se usa un valor por defecto con base
  científica (`GoalTargets`: IMC 24,9 para perder grasa, +5 % para ganar músculo,
  +15 % de 1RM para fuerza).
* `UserClassification.source` se guarda con cada plan (`training_plans.classifier`).
  Pon `'decision_tree'` para que quede registrado qué modelo clasificó.
* Las reglas de `RuleBasedClassifier` sirven también para **generar las
  etiquetas de los datos sintéticos** con los que se entrena el árbol de decisión.

## Cómo conectarlos

La app usa **Riverpod**. Cada contrato es un provider en
`lib/application/container.dart` (`goalSourceProvider`, `userClassifierProvider`,
`weeklyStatusClassifierProvider`). Se reemplazan con *overrides* en
`appOverrides`, que se llama desde `lib/main.dart`:

```dart
ProviderScope(
  overrides: appOverrides(
    db,
    prefs,
    goals: SqliteGoalSource(db),            // paso 2
    classifier: DecisionTreeClassifier(),   // paso 3
    weeklyStatus: WeeklyStatusTree(),       // paso 3 extra (opcional)
  ),
  retry: noRetry,
  child: const GymTrackerApp(),
)
```

También se puede cambiar directamente el cuerpo del provider, por ejemplo
`final userClassifierProvider = Provider<UserClassifier>((ref) => DecisionTreeClassifier());`.
Las pantallas de pasos 2 y 3 deben ser `ConsumerWidget` y leer/escribir con
`ref.watch` / `ref.read` (ver `docs/RIVERPOD.md`). Después de guardar en la
base de datos, el repositorio debe llamar a `DatabaseChanges.changed()` (a
través de `guardWrite`) para que el Coach se recalcule solo.

Nada más cambia: el generador de rutinas, el seguimiento y las predicciones
leen solo los contratos.

## Cómo unir los dos repositorios

Este repositorio parte del mismo historial que GymTracker (la rama con el
paso 1), así que se une con un `merge` normal. Desde el repositorio con los
pasos 2 y 3:

```bash
git remote add coach https://github.com/malcobao/GymTrackerMiParte.git
git fetch coach
git merge coach/main
```

Conflictos esperables y cómo resolverlos:

| Archivo | Qué hacer |
| --- | --- |
| `tool/gen_arb.py` | Conservar los textos de ambos lados. El script avisa si una clave se repite. |
| `lib/l10n/*` | No editar a mano: después de resolver `gen_arb.py` correr `python tool/gen_arb.py` y `flutter gen-l10n`. |
| `lib/application/helpers_db/app_database.dart` | **El Coach usa la versión 3.** Las tablas de objetivos y clasificación van en una **versión 4** (`schemaV4`, `version = 4`). Nunca modificar una migración ya publicada. |
| `lib/application/container.dart` | Registrar las implementaciones reales en sus providers o en `appOverrides` (ver arriba). |
| `lib/application/presentation/router.dart`, `routes.dart`, `lib/application/presentation/pages/app_shell.dart` | Conservar las rutas de ambos; el Coach es la primera pestaña. |

Después de unir:

```bash
flutter pub get
flutter analyze
flutter test
```

## Dónde mirar

* Diseño de la base de datos y migraciones: [`DATABASE.md`](DATABASE.md)
* Decisiones y su justificación: [`DECISIONS.md`](DECISIONS.md)
* Capturas de pantalla: [`screenshots/`](screenshots/) (se regeneran con
  `flutter test test_screenshots --update-goldens`)
