# GymTracker con Riverpod: guía para el examen final

Guía de estudio para defender el proyecto. Explica **qué** cambió, **cómo**
funciona Riverpod en este código y **por qué** se eligió cada pieza.

Requisitos del examen y dónde se cumplen:

| Requisito | Dónde |
| --- | --- |
| 1. El mismo proyecto del tercer parcial, totalmente basado en Riverpod | Todo `lib/`: ya no hay `provider` ni `ChangeNotifier` (sección 2) |
| 2. Mejora en el modelo (opcional) | Tendencia robusta Theil–Sen + intervalo de predicción (sección 7) |
| 3. Dominio del código | Esta guía: arquitectura, recorrido de una acción, preguntas probables (secciones 3–9) |

Versión usada: `flutter_riverpod: ^3.5.0` (Riverpod 3), sin generación de
código (`riverpod_generator`): todos los providers están escritos a mano para
que se lean y se expliquen línea por línea.

---

## 1. Qué es Riverpod en una frase

Riverpod es una librería de **gestión de estado e inyección de
dependencias**. Cada dato o servicio de la app es un **provider**: una
variable global *inmutable* que describe **cómo** se obtiene ese valor. El
valor real vive dentro de un `ProviderScope` (en `main.dart`), y los widgets
lo piden con un `ref`.

Tres operaciones que hay que saber de memoria:

| Operación | Qué hace | Dónde se usa |
| --- | --- | --- |
| `ref.watch(p)` | Lee **y se suscribe**: si `p` cambia, el widget o provider se reconstruye | Dentro de `build()` |
| `ref.read(p)` | Lee **una vez**, sin suscribirse | En callbacks (`onPressed`) y acciones |
| `ref.listen(p, fn)` | Ejecuta `fn` cuando `p` cambia, sin reconstruir | El router (sección 5.4) |

Regla de oro: **`watch` en `build`, `read` en eventos**.

---

## 2. Qué se migró (antes → después)

| Antes (tercer parcial) | Ahora (Riverpod) |
| --- | --- |
| `MultiProvider(providers: appProviders(...))` | `ProviderScope(overrides: appOverrides(...))` |
| `lib/application/dependencies.dart` | `lib/application/container.dart` |
| 12 *view models* `extends ChangeNotifier` | `Notifier`, `AsyncNotifier`, `FutureProvider`, `Provider` |
| `context.watch<X>()` / `context.read<X>()` | `ref.watch(xProvider)` / `ref.read(xProvider)` |
| `ListenableBuilder(listenable: vm, ...)` | `ConsumerWidget` / `ConsumerStatefulWidget` / `Consumer` |
| `DatabaseChanges extends ChangeNotifier` + `addListener`/`removeListener` en cada pantalla | `databaseRevisionProvider` (un contador) que los providers de datos **observan** |
| `ViewState` (Loading/Empty/Loaded/Failed) hecho a mano | `AsyncValue` de Riverpod (`loading` / `error` / `data`) |
| `ChangeNotifierProvider.value` para pasar el coach a un *bottom sheet* | Nada: el *sheet* está dentro del mismo `ProviderScope` |
| `vm.load()` manual después de cada escritura | Automático: la escritura sube la revisión y Riverpod recalcula |

Lo que **no** cambió (regla del proyecto: mantener lo esencial): la base de
datos SQLite y sus migraciones, los repositorios, todo `lib/application/services/`
(estadísticas, reportes, generador del plan, predicciones), el diseño, las
animaciones, los dos idiomas y las rutas. Las 125 pruebas que ya existían
siguen pasando sin tocar su lógica.

---

## 3. Arquitectura por capas

```
UI (widgets)            ConsumerWidget / ConsumerStatefulWidget   lib/application/presentation/**/_screen.dart
   │  ref.watch / ref.read
   ▼
Estado (Riverpod)       Notifier, AsyncNotifier, FutureProvider    lib/application/presentation/**/_providers.dart
   │  ref.watch(repositoryProvider)
   ▼
Repositorios            clases abstractas + SQLite                 lib/application/helpers_db/repositories/
   ▼
Dominio (Dart puro)     estadísticas, reportes, IA (plan, predicciones)  lib/application/services/
```

* La **capa de datos** no sabe nada de Flutter ni de Riverpod
  (`DatabaseChanges` es Dart puro con un *callback*). Por eso los
  repositorios se prueban solos.
* La **inyección de dependencias** está en un solo archivo:
  `lib/application/container.dart`. La UI solo conoce tipos abstractos
  (`RoutineRepository`), nunca `SqliteRoutineRepository`.

---

## 4. Los tipos de provider que usa la app (y por qué cada uno)

| Tipo | Para qué | Ejemplo en el código |
| --- | --- | --- |
| `Provider<T>` | Un valor o servicio que no cambia solo, o un valor **derivado** de otros | `routineRepositoryProvider`, `weightUnitProvider`, `reportTableProvider` |
| `NotifierProvider<N, T>` | Estado **síncrono** que cambia con acciones | `settingsProvider` (idioma, tema), `routineListProvider` (mostrar archivadas) |
| `FutureProvider<T>` | Un dato **de solo lectura** que se lee de forma asíncrona | `routinesProvider`, `trainingProfileProvider`, `tableCountsProvider` |
| `AsyncNotifierProvider<N, T>` | Dato asíncrono **con acciones** | `sessionProvider` (perfil), `coachProvider` (todo el coach), `exercisesProvider` (reordenar) |
| `.family` | Un provider **con parámetro** (una instancia por argumento) | `routinesProvider(archived)`, `exercisesProvider((routineId: 3, archived: false))` |
| `.autoDispose` | Se **destruye** cuando ninguna pantalla lo usa | Todo lo de pantallas que se abren y cierran: rutina, entrenamiento, cuestionario |

Criterio aplicado: **datos que solo se leen → `FutureProvider`**;
**parámetros de pantalla y acciones → `Notifier`**; **datos asíncronos que
además se modifican → `AsyncNotifier`**.

---

## 5. Recorrido por el código

### 5.1 `main.dart`: el punto de entrada

```dart
runApp(
  ProviderScope(
    overrides: appOverrides(db, prefs),
    retry: noRetry,
    child: const GymTrackerApp(),
  ),
);
```

* La base de datos y `SharedPreferences` se abren **antes** (son
  asíncronos) y se entregan con `overrideWithValue`. Así todos los demás
  providers los usan de forma síncrona.
* `retry: noRetry`: Riverpod 3 reintenta automáticamente los providers que
  fallan. Aquí se desactiva porque la base es local: un reintento fallaría
  igual. La pantalla muestra "Reintentar".
* `GymTrackerApp` es un `ConsumerWidget`: hace `ref.watch(settingsProvider)`
  (tema e idioma) y `ref.watch(routerProvider)`.

### 5.2 `application/container.dart`: inyección de dependencias

```dart
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('Override databaseProvider in main()'),
);

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => SqliteRoutineRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);
```

* `databaseProvider` lanza error si nadie lo sobrescribe: obliga a
  configurarlo en `main()` o en las pruebas.
* Las pruebas usan **la misma app** con una base en memoria:
  `ProviderScope(overrides: appOverrides(dbDePrueba, prefs, clock: () => lunes))`.
* Los puntos de integración de la IA del compañero (pasos 2 y 3) son
  providers: `userClassifierProvider`, `goalSourceProvider`,
  `weeklyStatusClassifierProvider`. Cambiar el clasificador por el árbol de
  decisión es un *override*, sin tocar el coach.

### 5.3 La revisión de la base de datos (la idea central)

```dart
class DatabaseRevision extends Notifier<int> {
  int build() => 0;
  void bump() => state++;
}
```

1. Cada repositorio, después de un INSERT/UPDATE/DELETE exitoso, llama a
   `DatabaseChanges.changed()` (en `guardWrite`).
2. En la app ese *callback* hace `bump()`: el contador sube.
3. **Todos** los providers que leen datos empiezan con
   `ref.watch(databaseRevisionProvider);`.
4. Riverpod ve que su dependencia cambió y los **vuelve a ejecutar solos**.

Resultado: guardar una serie en Entrenamiento actualiza Estadísticas,
Reportes, Ajustes y el Coach, aunque estén en otras pestañas. Antes cada
pantalla tenía que hacer `addListener` en `initState` y `removeListener` en
`dispose` (fácil de olvidar → fugas de memoria).

Mientras un `FutureProvider` se recalcula, Riverpod **conserva el valor
anterior** (`.value`), así que la lista no parpadea con un *spinner*
(`skipLoadingOnRefresh` en `StateSwitcher`, `lib/application/presentation/widgets/state_views.dart`).

### 5.4 Sesión y router

`session_provider.dart`:

```dart
final sessionProvider = AsyncNotifierProvider<SessionNotifier, UserProfile?>(...);

final sessionStatusProvider = Provider<SessionStatus>((ref) { ... });
final profileProvider = Provider<UserProfile?>((ref) => ref.watch(sessionProvider).value);
final weightUnitProvider = Provider<WeightUnit>(
  (ref) => ref.watch(profileProvider.select((p) => p?.weightUnit)) ?? WeightUnit.kg,
);
```

* `sessionProvider` lee el perfil. `null` = no hay perfil → onboarding.
* `sessionStatusProvider` es **derivado**. En Riverpod 3 todos los providers
  comparan con `==` y solo notifican si el valor cambió; por eso el router
  no se refresca cuando cambia, por ejemplo, el peso del perfil.
* `select` hace que `weightUnitProvider` solo cambie cuando cambia la
  unidad (optimización de reconstrucciones).

`router.dart`: go_router necesita un `Listenable`. El puente es:

```dart
final refresh = ValueNotifier(0);
ref.listen(sessionStatusProvider, (_, _) => refresh.value++);
```

`ref.listen` no reconstruye nada: solo avisa al router que vuelva a evaluar
`redirect()` (que es una función pura, probada).

### 5.5 Rutinas (CRUD con referencial)

`routine_list_providers.dart`:

```dart
final routinesProvider = FutureProvider.autoDispose
    .family<List<Routine>, bool>((ref, archived) async {
  ref.watch(databaseRevisionProvider);
  return (await ref.watch(routineRepositoryProvider)
      .listRoutines(archived: archived)).unwrap();
});

class RoutineListNotifier extends Notifier<bool> {   // estado = mostrar archivadas
  bool build() => false;
  void toggleArchived() => state = !state;
  Future<Exception?> create(String name, String? description) async =>
      errorOf(await _repo.createRoutine(name, description: description));
  ...
}
```

En la pantalla:

```dart
final showArchived = ref.watch(routineListProvider);
final routines = ref.watch(routinesProvider(showArchived));
```

* Al tocar "archivadas" cambia el `bool`; como `routinesProvider` recibe ese
  `bool` como argumento de la *family*, la pantalla pide **otra instancia**
  y Riverpod la carga.
* Las acciones **no recargan**: solo escriben. La revisión hace el resto.
* `unwrap()` convierte el `Result` del repositorio en valor o excepción,
  y Riverpod la convierte en `AsyncError` → la pantalla muestra el error.

Reordenar ejercicios (`exercisesProvider`, un `AsyncNotifier`) es una
**actualización optimista**: se pone el nuevo orden en `state` al instante,
se guarda, y si falla se hace `ref.invalidateSelf()` para volver a leer el
orden guardado.

### 5.6 Estadísticas y reportes: estado derivado

```
statisticsFilterProvider (Notifier) ─┐
databaseRevisionProvider ────────────┼─► statisticsRecordsProvider (FutureProvider)
clockProvider ───────────────────────┘                │
statisticsParamsProvider (Notifier) ──────────────────┤
                                                      ▼
                                   statisticsProvider (Provider) → StatisticsView
```

* Cambiar un **filtro** vuelve a consultar SQLite.
* Cambiar un **parámetro de gráfico** (métrica, agrupación, top N) solo
  recalcula en memoria; no toca la base.
* `StatisticsParams` y `ReportConfig` son **inmutables** con `copyWith`:
  cada cambio crea un objeto nuevo, por eso Riverpod sabe que debe
  reconstruir.

### 5.7 El Coach (IA): un `AsyncNotifier`

`lib/application/management/coach_providers.dart` es el archivo más importante.

```dart
class CoachNotifier extends AsyncNotifier<CoachState> {
  Future<CoachState> build() async {
    ref.watch(databaseRevisionProvider);
    final month = ref.watch(coachMonthProvider);
    final today = dayOf(ref.watch(clockProvider)());
    ...
    final profile = await ref.watch(sessionProvider.future);
    final training = await ref.watch(trainingProfileProvider.future);
    // planes, registros del mes, pesajes → predicciones
  }
}
```

* `build()` depende de 9 providers. Si cualquiera cambia (marcar un
  ejercicio, cambiar de mes, registrar el peso), **se vuelve a ejecutar
  solo**.
* Todos los `ref.watch` se hacen **antes del primer `await`** (buena práctica:
  las dependencias quedan registradas aunque el `build` se interrumpa).
* El resultado es un `CoachState` **inmutable** con métodos puros
  (`outcomeOn` = carita del día, `adherence`, `streak`, `thisWeek`). Todas
  las pestañas del coach leen el mismo estado, así el calendario y el
  progreso nunca se contradicen.
* Las acciones (`complete`, `undo`, `setCardio`, `setSkipped`, `logWeight`,
  `accept`) solo escriben, con `coachBusyProvider` encendido para desactivar
  botones.
* `quoteIndexProvider` elige la frase motivacional una vez por apertura de
  la app (las pruebas lo pueden fijar).
* `planPreviewProvider` (`FutureProvider.autoDispose`) genera el plan al
  abrir la vista previa y lo descarta al cerrarla si no se aceptó.

### 5.8 Formularios: qué queda con `setState`

Los `TextEditingController`, el valor de un *dropdown* mientras se escribe o
el *hover* de un gráfico son **estado efímero**: solo le importan a ese
widget. Se quedan en `ConsumerStatefulWidget` con `setState`. Todo lo que es
**de negocio** (guardar, cargar, validar un paso, "guardando…") está en
providers. Ejemplo: el cuestionario tiene un `QuestionnaireState` inmutable
en `trainingQuestionnaireProvider`; los campos de texto de los levantamientos
siguen siendo controladores locales.

### 5.9 `ref.mounted` (Riverpod 3)

En Riverpod 3, usar `ref` después de que el provider se destruyó **lanza un
error**. Un provider `autoDispose` se destruye si el usuario cierra la
pantalla mientras se guarda. Por eso las acciones:

1. leen lo que necesitan **antes** del `await`;
2. después del `await` hacen `if (ref.mounted) state = false;`.

Ver `ProfileFormNotifier.save` y `TrainingQuestionnaireNotifier.save`.

---

## 6. Recorrido completo de una acción

**El usuario marca "Sentadilla 3×8 con 60 kg — bien" en Hoy:**

1. `_ExerciseSheet._save()` → `ref.read(coachProvider.notifier).complete(...)`.
2. `CoachNotifier.complete` → `coachBusyProvider` = `true` → el botón se
   desactiva.
3. `SqliteCoachRepository.completeExercise` guarda en una transacción el
   check-in y las `workout_sets` reales.
4. `guardWrite` → `DatabaseChanges.changed()` → `databaseRevisionProvider`
   pasa de N a N+1.
5. Riverpod marca como "sucios" a todos los que observan la revisión:
   `coachProvider`, `statisticsRecordsProvider`, `reportRecordsProvider`,
   `tableCountsProvider`, `routinesProvider`…
6. `coachProvider.build()` se ejecuta de nuevo: la carita del día pasa a
   feliz, la adherencia y la fecha estimada se recalculan.
7. Los widgets que hacen `ref.watch(coachStateProvider)` se reconstruyen.
   Estadísticas y Reportes se recalculan **cuando se vuelven visibles**
   (Riverpod 3 pausa las suscripciones de widgets fuera de pantalla, usando
   `TickerMode`).

---

## 7. Mejora del modelo (punto 2)

### El problema

El coach estimaba dos tendencias con **mínimos cuadrados** (`LinearTrend`):

* el **ritmo real de peso** (kg/semana) con los pesajes de 6 semanas;
* la **subida del 1RM** con el historial de series.

Mínimos cuadrados se deja arrastrar por **un solo punto raro**: un error de
tipeo (58 en vez de 85), un pesaje después de una comida salada o un mal día
de entrenamiento cambian la predicción por completo. Y el rango de la
predicción de fuerza era fijo (60 %–130 % de la ganancia), igual para quien
registra datos muy estables que para quien registra datos dispersos.

### La mejora (en `lib/application/services/predictions.dart`)

1. **Estimador de Theil–Sen** (`RobustTrend`): la pendiente es la
   **mediana** de las pendientes de todos los pares de puntos
   (Theil 1950; Sen 1968). Su punto de ruptura es ≈ 29 %: hasta ~29 % de
   los puntos pueden estar mal sin que la pendiente se mueva mucho.
   Se usa para el ritmo de peso y para la pendiente del 1RM.
2. **Intervalo de predicción aproximado del 95 %** para la fuerza, cuando
   hay 4 o más días registrados (`TrendFit.halfWidth`):

   ```
   ŷ ± t(0,975; n−2) · s · √(1 + 1/n + (x − x̄)² / Sxx)
   s = 1,4826 · MAD(residuos)
   ```

   Es la fórmula del intervalo para una nueva observación de una regresión
   lineal, con una escala **robusta** (`1,4826 · MAD` estima la desviación
   estándar si el ruido es normal, y casi no la afecta un valor atípico).
   El intervalo se **ensancha** cuanto más dispersos son los datos y cuanto
   más lejos en el futuro se predice. Con menos de 4 puntos, o datos sin
   ninguna dispersión, se usa el rango típico de antes (se dice en el código).

### Cómo demostrarlo

`test/services/predictions_test.dart`, grupo *robust trend*:

* con pesajes que bajan 0,5 kg/semana y **un error de tipeo**, Theil–Sen
  sigue dando −0,5 kg/semana y mínimos cuadrados se desvía más de 0,5;
* el intervalo crece con la dispersión y con la distancia;
* el pronóstico de fuerza usa el intervalo del historial cuando puede.

### Límites (decirlos en la defensa)

* El intervalo es **aproximado**: la fórmula clásica supone mínimos
  cuadrados y ruido normal; aquí se combina con una recta robusta.
* El centro de la predicción de fuerza sigue siendo el modelo anterior
  (pendiente × semanas × adherencia); lo que mejora es la pendiente y el
  rango.
* No es un modelo entrenado con datos: no hay un *dataset* público que
  relacione estilo de vida con rutinas (decisión ya registrada en
  `docs/DECISIONS.md`).

---

## 8. Pruebas

```bash
flutter test      # 136 pruebas
flutter analyze
```

* `test/management/providers_test.dart` (nuevo): prueba Riverpod **sin widgets**
  con `ProviderContainer` (lo mismo que el `ProviderScope`): sin perfil va a
  onboarding; crear una rutina sube la revisión y la lista se vuelve a leer
  sola; un nombre duplicado vuelve como error; los ajustes son inmutables y
  se guardan.
* `test/presentation/*.dart`: la app completa (router, providers, pantallas) sobre una
  base SQLite en memoria, con la fecha fija por `clockProvider`.
* `test/helpers_db`, `test/services`: repositorios y cálculos puros, sin cambios de
  lógica.

Nota: con Flutter 3.50, `flutter analyze` muestra avisos *info*
`deprecated_member_use` porque Flutter empezó a mover
`package:flutter/material.dart` al paquete `material_ui`. Afectan a todo el
proyecto (ya estaban antes de Riverpod) y no son errores.

---

## 9. Preguntas probables del docente

**¿Por qué Riverpod y no Provider?**
Provider depende del árbol de widgets (`context`): un `context.read` del
tipo equivocado falla en tiempo de ejecución (`ProviderNotFoundException`).
En Riverpod los providers son variables globales con tipo: si no existe, no
compila. Además: valores derivados que se recalculan solos, `family`,
`autoDispose`, `overrides` para pruebas y lectura sin `BuildContext` (en
notifiers).

**¿Los providers globales no son variables globales "malas"?**
El provider es global, pero es **inmutable** (solo describe cómo crear el
valor). El **estado** vive en el `ProviderScope`; cada prueba crea uno nuevo,
así que no hay estado compartido entre pruebas.

**¿Diferencia entre `watch` y `read`?**
`watch` se suscribe (en `build`); `read` lee una vez (en eventos). Usar
`watch` dentro de un `onPressed` no tiene sentido porque no hay nada que
reconstruir.

**¿Qué es un `Notifier` y qué es `state`?**
Una clase con `build()` que da el estado inicial y métodos que lo cambian
asignando `state = nuevoValor`. Asignar `state` notifica a quien lo
observa. El estado se **reemplaza**, no se muta: por eso las clases de
estado son inmutables con `copyWith`.

**¿Qué es `AsyncValue`?**
El estado de algo asíncrono: `AsyncLoading`, `AsyncData(valor)` o
`AsyncError(error)`. `value.when(loading:, error:, data:)` dibuja cada caso.
Reemplazó a la clase `ViewState` que teníamos hecha a mano.

**¿Qué hace `family`?**
Crea un provider con parámetro. `routinesProvider(false)` y
`routinesProvider(true)` son dos instancias con su propia caché.
Los parámetros compuestos se pasan como *records* de Dart
(`(routineId: 3, archived: false)`), que se comparan por valor.

**¿Qué hace `autoDispose`?**
Destruye el estado cuando ninguna pantalla lo usa. Al cerrar el cuestionario
se pierden las respuestas sin guardar (es lo deseado); al volver a abrir una
rutina se lee de nuevo.

**¿Cómo se actualizan las estadísticas si se guarda algo en otra pestaña?**
Por `databaseRevisionProvider` (sección 5.3 y 6).

**¿Cómo pruebas un provider?**
`ProviderContainer(overrides: [...])` y `container.read(...)`. Ver
`test/management/providers_test.dart`.

**¿Dónde se conecta la parte de tu compañero (clasificación)?**
`userClassifierProvider`, `goalSourceProvider`,
`weeklyStatusClassifierProvider` en `application/container.dart`; se cambian con
`overrides` (ver `docs/INTEGRATION.md`).

**¿Usaste generación de código (`@riverpod`)?**
No. Los providers están escritos a mano para poder explicar cada uno sin
archivos generados. Es una elección válida en Riverpod 3; la generación de
código es opcional.

**¿Por qué todavía hay `setState`?**
Solo para estado efímero de formularios y del *hover* de gráficos
(sección 5.8). Todo el estado de la aplicación está en Riverpod.

---

## 10. Mapa de providers

| Archivo | Providers |
| --- | --- |
| `application/container.dart` | `databaseProvider`, `sharedPreferencesProvider`, `clockProvider`, `databaseRevisionProvider`, `databaseChangesProvider`, 6 repositorios, 3 contratos de IA |
| `application/presentation/router.dart` | `routerProvider` |
| `application/management/session_provider.dart` | `sessionProvider`, `sessionStatusProvider`, `profileProvider`, `weightUnitProvider` |
| `application/management/settings_provider.dart` | `settingsProvider` |
| `application/management/training_profile_provider.dart` | `trainingProfileProvider` |
| `application/management/lookups_provider.dart` | `lookupsProvider` |
| `application/management/routine_list_providers.dart` | `routinesProvider`, `activeRoutineNamesProvider`, `routineListProvider` |
| `application/management/routine_detail_providers.dart` | `routineProvider`, `exercisesProvider`, `activeExerciseNamesProvider`, `routineDetailProvider` |
| `application/management/workout_providers.dart` | `workoutItemsProvider`, `workoutProvider` |
| `application/management/progress_providers.dart` | `exerciseProgressProvider` |
| `application/management/statistics_providers.dart` | `statisticsFilterProvider`, `statisticsRecordsProvider`, `statisticsParamsProvider`, `statisticsProvider` |
| `application/management/reports_providers.dart` | `reportsFilterProvider`, `reportRecordsProvider`, `reportConfigProvider`, `reportTableProvider` |
| `application/management/settings_providers.dart` | `tableCountsProvider`, `settingsActionsProvider` |
| `application/management/profile_form_provider.dart` | `profileFormProvider` |
| `application/management/training_questionnaire_provider.dart` | `trainingQuestionnaireProvider` |
| `application/management/calibration_provider.dart` | `calibrationProvider` |
| `application/management/coach_providers.dart` | `coachProvider`, `coachStateProvider`, `coachMonthProvider`, `coachBusyProvider`, `quoteIndexProvider` |
| `application/presentation/pages/plan_preview_screen.dart` | `planPreviewProvider` |

## Fuentes

* Riverpod 3, registro de cambios del paquete `riverpod` 3.x (comparación
  con `==`, reintento automático, pausa de widgets fuera de pantalla,
  `Ref.mounted`): `CHANGELOG.md` del paquete en pub.dev.
* Theil, H. (1950). *A rank-invariant method of linear and polynomial
  regression analysis*. Proc. KNAW 53.
* Sen, P. K. (1968). *Estimates of the regression coefficient based on
  Kendall's tau*. JASA 63(324), 1379–1389.
* Rousseeuw, P. J. & Croux, C. (1993). *Alternatives to the median absolute
  deviation*. JASA 88(424), 1273–1283 (constante 1,4826 de la MAD).
