# Lo que debo exponer (una página)

Exposición individual, solo para el docente. Hay que cubrir los **3 requisitos**
y nada más. Duración: unos 10 minutos más las preguntas.

## Antes de entrar (5 min)
1. Abre la laptop. VS Code ya está en `Downloads\GymTrackerExamen\GymTrackerExamen` con las pestañas listas.
2. En la terminal de VS Code: `flutter test` → debe decir **+142: All tests passed!**
3. Abre la app: `flutter run -d chrome`. Llena el perfil y "Perfil de
   entrenamiento", eligiendo el día de hoy como día de entreno. No cierres Chrome.

## 1) "El mismo proyecto, totalmente basado en Riverpod" (4 min)
- **Muestra:** `pubspec.yaml` → solo `flutter_riverpod`, sin `provider` ni GetX.
- **Muestra:** `lib/main.dart` → `ProviderScope(overrides: ...)`.
- **Muestra:** `lib/application/container.dart` → los repositorios son providers, y
  `databaseRevisionProvider` es el contador que hace que todo se actualice solo.
- **Demuéstralo en la app:** Coach → Hoy → marca un ejercicio → ve a
  Estadísticas: ya aparece, sin recargar.
- **Frase:** *"Lo que en clase hacíamos con GetxController, `.obs` y `Obx`,
  aquí es Notifier, `state` y `ref.watch`."* (Tabla en `clase_vs_proyecto_riverpod.md`.)

## 2) "Mejora en el modelo" (3 min). Son dos mejoras.
- **Red neuronal (como en clase):** Coach → **Generar un plan nuevo** → señala
  "Red neuronal · NN % de confianza". Luego abre
  `tool/neural_classifier/entrenar_red_cansancio.ipynb`.
  *"Keras: 5 entradas, Dense(16, relu), Dense(3, softmax), 95,8 % en prueba.
  Exporté los pesos a Dart y lo conecté cambiando un solo provider."*
- **Tendencia robusta:** pestaña Progreso → pronóstico.
  `lib/application/services/predictions.dart` → `RobustTrend`.
  *"Usa la mediana de las pendientes (Theil–Sen): un dato mal escrito ya no
  arruina la predicción."*

## 3) "Dominio del código" (3 min)
Explica el viaje de **un clic**: botón → `ref.read(coachProvider.notifier)` →
se guarda en SQLite → el contador sube → todos los `ref.watch` se redibujan.
Cierra mostrando `test/management/providers_test.dart`: *"Pruebo Riverpod sin
pantallas con ProviderContainer."*

## Arquitectura limpia: las carpetas (si preguntan "¿cómo está organizado?")

Todo vive en `lib/application/`, con una carpeta por capa:

| Carpeta | Qué tiene | Ejemplo |
|---|---|---|
| `container.dart` | La inyección de dependencias: cada repositorio y servicio es un provider de Riverpod | `routineRepositoryProvider`, `userClassifierProvider` |
| `helpers_db/` | SQLite: crear y abrir la base, y los repositorios que hacen el SQL | `app_database.dart`, `sqlite_routine_repository.dart` |
| `models/` | Las clases de datos | `user_profile.dart`, `routine.dart`, `workout_set.dart` |
| `services/` | La lógica en Dart puro, sin pantallas: plan, predicciones, estadísticas y red neuronal | `plan_generator.dart`, `predictions.dart`, `fatigue_network.dart` |
| `management/` | El estado con Riverpod: los Notifier y providers de cada pantalla | `coach_providers.dart`, `settings_provider.dart` |
| `presentation/` | Lo que se ve: `app.dart`, `router.dart`, `theme.dart`, `pages/` (pantallas) y `widgets/` | `pages/today_view.dart` |

`main.dart` solo abre la base y arranca `ProviderScope`.

**Frase:** *"Las pantallas (presentation) solo hablan con management por
medio de `ref.watch` y `ref.read`. Management usa los services y los
repositorios de helpers_db, pero nunca los crea: los pide al container.
Así puedo cambiar SQLite o el clasificador sin tocar ninguna pantalla."*

## Las 5 preguntas más probables
1. **¿watch o read?** watch = observar y redibujar (como `Obx`); read = usar
   una vez en un botón.
2. **¿Por qué Riverpod y no GetX?** Errores al compilar, no depende del
   context, es fácil de probar y de reemplazar con `overrides`.
3. **¿Cómo muestras cargando y error?** `AsyncValue.when(loading, error, data)`.
4. **¿De dónde salen los datos de la red?** Son sintéticos y los etiquetan
   las reglas expertas, porque no hay un dataset público. Dilo con honestidad.
5. **¿Por qué no TFLite?** Porque no funciona en web, y la red tiene solo 147
   números: la ejecuto en Dart.

**Si algo falla:** muestra el código y los tests; la app es el respaldo, no
el centro. Nunca toques "Borrar todos los datos".
