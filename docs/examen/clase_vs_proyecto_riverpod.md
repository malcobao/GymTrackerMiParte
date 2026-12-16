# Lo de clase (GetX) vs. mi proyecto (Riverpod)

Esta guía toma **tu código de clase** y te muestra cómo se hace lo mismo con
Riverpod, señalando el archivo de GymTracker donde está. La idea es que, si el
docente pregunta "¿y esto en GetX cómo era?", tengas la respuesta.

Fuentes: documentación oficial de Riverpod (riverpod.dev) y del paquete GetX
(pub.dev/packages/get).

---

## 1. La tabla para memorizar

| En clase (GetX) | En mi proyecto (Riverpod) | Dónde verlo en GymTracker |
|---|---|---|
| `class Controlador extends GetxController` | `class XNotifier extends Notifier<Estado>` (o `AsyncNotifier` si carga datos) | `lib/application/management/settings_provider.dart` (`SettingsNotifier`) |
| `final cargando = true.obs;` (variable observable) | `state` del Notifier (un solo estado inmutable) | `AppSettings` en el mismo archivo |
| `cargando.value = false;` | `state = state.copyWith(...)` | `setThemeMode`, `setAccent` en `SettingsNotifier` |
| `Obx(() => ...)` (se redibuja solo) | `ConsumerWidget` + `ref.watch(provider)` | cualquier pantalla, p. ej. `lib/application/presentation/pages/settings_screen.dart` |
| `Get.put(Controlador())` (registrar) | declarar `final xProvider = NotifierProvider(...)` (Riverpod lo crea solo cuando alguien lo usa) | `lib/application/container.dart` |
| `Get.lazyPut(() => Controlador())` | todos los providers ya son "lazy" por defecto | `lib/application/container.dart` |
| `Get.find<GeminiService>()` | `ref.read(provider)` o `ref.watch(provider)` | `ref.watch(profileRepositoryProvider)` en `session_provider.dart` |
| `controller.cargarUsuarios` en un botón | `ref.read(provider.notifier).metodo()` | botones de Ajustes: `settingsNotifier.setAccent(i)` |
| `onInit()` | `build()` del Notifier | `SessionNotifier.build()` en `session_provider.dart` |
| `onClose()` (liberar) | `ref.onDispose(() { ... })` | `lib/application/presentation/router.dart` |
| `GetxService` (vive toda la app) | `Provider` normal (sin `autoDispose`) | repositorios en `providers.dart` |
| `await Get.putAsync(() => GeminiService().init())` en `main` | abrir la base en `main` y pasarla con `ProviderScope(overrides: ...)` | `lib/main.dart` |
| `initialBinding: BindingsBuilder(...)` | `ProviderScope(overrides: appOverrides(...))` | `lib/main.dart` |
| `RxBool cargando` + `RxString errorMensaje` | `AsyncValue` (ya trae cargando / datos / error) | `sessionProvider`, `coachProvider` |
| `Get.to(() => Detalle(...))` / `Get.back()` | `context.push(ruta)` / `context.pop()` (go_router) | `lib/application/presentation/pages/today_view.dart` |

**Frase clave:** *"En GetX el estado vive en variables `.obs` sueltas dentro
del controlador. En Riverpod el estado es un solo objeto inmutable y se
reemplaza entero. Por eso es más fácil de probar y nunca queda a medias."*

---

## 2. Tu ejemplo de Usuarios, traducido a Riverpod

Tu `Controlador` de clase tenía tres variables: `usuariosFiltrados`,
`cargando` y `errorMensaje`. En Riverpod las tres caben en **una**:

```dart
// GetX (clase)
class Controlador extends GetxController {
  final RxList<Usuario> usuariosFiltrados = <Usuario>[].obs;
  final RxBool cargando = true.obs;
  final RxString errorMensaje = ''.obs;
  @override
  void onInit() { super.onInit(); cargarUsuarios(); }
  ...
}

// Riverpod (lo mismo)
final usuariosProvider = AsyncNotifierProvider<UsuariosNotifier, List<Usuario>>(
  UsuariosNotifier.new,
);

class UsuariosNotifier extends AsyncNotifier<List<Usuario>> {
  @override
  Future<List<Usuario>> build() => UsuarioService().obtenerUsuarios(); // = onInit

  Future<void> recargar() async {
    state = const AsyncLoading();                               // = cargando = true
    state = await AsyncValue.guard(UsuarioService().obtenerUsuarios); // datos o error
  }
}
```

Y la pantalla:

```dart
// GetX: Obx(() => ListView.builder(...control.usuariosFiltrados...))
// Riverpod:
class Livi extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarios = ref.watch(usuariosProvider);
    return usuarios.when(
      loading: () => const CircularProgressIndicator(),
      error: (e, _) => Text('$e'),
      data: (lista) => ListView.builder(...),
    );
  }
}
```

**Dónde está esto mismo en GymTracker:** `sessionProvider` en
`lib/application/management/session_provider.dart` es exactamente este patrón. Su
`build()` lee el perfil desde SQLite (en vez de pedir usuarios por http), y el
`StateSwitcher` en `lib/application/presentation/widgets/state_views.dart` usa `value.when(...)`
para mostrar cargando, error o la lista.

---

## 3. Tu ejemplo de Gemini, traducido a Riverpod

En clase: `Get.putAsync(() => GeminiService().init())` en `main`, y si
fallaba se mostraba una pantalla de error.

En GymTracker hago lo mismo con la base de datos: en `lib/main.dart` se abre
SQLite **antes** de `runApp`, y se entrega a Riverpod con `overrides`. Si
algo falla al leer el perfil, el router muestra una pantalla de error con
botón **Reintentar** (`sessionProvider.notifier.reload()`).

*"Es el mismo patrón que vimos con GeminiService: un servicio que se
inicializa de forma asíncrona al arrancar. La diferencia es que en Riverpod no
uso un registro global como `Get.find`; lo paso por `ProviderScope`, y en las
pruebas lo reemplazo por una base en memoria."*

**Ojo:** mi app **no** usa internet ni Gemini, a propósito: la rúbrica pedía
persistencia local y la app funciona sin conexión. Si preguntan: *"No usé una
API externa porque la app tiene que funcionar offline y no quería poner una
clave secreta dentro de la app."*

---

## 4. Formulario con validación en vivo (tu `Contabilidad`)

En clase: `TextFormField` con `validator`, `autovalidateMode:
AutovalidateMode.onUserInteraction`, `showDatePicker` y un botón que llama
`_formKey.currentState!.validate()`.

En GymTracker es **igual**:

- `lib/application/presentation/pages/profile_form_screen.dart`: la fecha de nacimiento abre
  `showDatePicker` y antes de guardar hace `_formKey.currentState!.validate()`.
- `lib/application/presentation/pages/training_profile_screen.dart`: peso y
  repeticiones usan `autovalidateMode: AutovalidateMode.onUserInteraction`.
- Las reglas (mínimos, máximos, números válidos) están en
  `lib/application/services/validation.dart`, separadas de la pantalla.

*"El texto que escribe el usuario mientras llena el formulario es estado
efímero, así que se queda en el widget con `TextEditingController`, como en
clase. Cuando toca Guardar, el dato pasa a Riverpod y a SQLite."*

---

## 5. ColorPicker y paleta (tu `_mostrarColorPicker`)

En clase: un diálogo con `ColorPicker` y `setState(() => _colorSemilla = ...)`.

En GymTracker: **Ajustes → Color de acento**. Hay 6 colores fijos en
`AppTheme.accents`, y al tocar uno se llama
`settingsNotifier.setAccent(i)` (`lib/application/presentation/pages/settings_screen.dart`). El
tema de toda la app se genera con ese color semilla.

*"La diferencia con clase: allí el color se guardaba con `setState` y solo
lo veía esa pantalla. Aquí está en `settingsProvider`, así que cambia toda la
app al instante y se guarda para la próxima vez."*

---

## 6. CustomPainter y grafos (tu `DibujaNodo`)

GymTracker **no** usa `CustomPainter` propio: los gráficos se dibujan con la
librería `fl_chart`, que por dentro sí pinta en un `Canvas`. Si preguntan:
*"Usé fl_chart porque ya trae ejes, leyendas y animaciones. Internamente hace
lo mismo que vimos con CustomPainter: recibe datos y los dibuja en el canvas."*

Tu ejemplo de nodos usaba `setState` con un `modo` (1 agregar, 2 borrar, 3
mover). En Riverpod sería un `Notifier<List<ModeloNodo>>` con métodos
`agregar`, `borrar` y `mover`, y el `CustomPaint` dentro de un
`ConsumerWidget` que hace `ref.watch(nodosProvider)`.

---

## 7. Keras: la red neuronal de GymTracker (la mejora del modelo)

En clase entrenaron una **neurona** (`Dense(1, activation="sigmoid")`) para la
compuerta AND, y una **CNN** de MNIST con `softmax` de 10 clases exportada a
`.tflite`. En GymTracker hice lo mismo para clasificar el **cansancio** del
usuario (bajo / medio / alto).

**El notebook** (`tool/neural_classifier/entrenar_red_cansancio.ipynb`, se abre
en Colab igual que los de clase):

| Paso | Clase (AND / MNIST) | GymTracker |
|---|---|---|
| Datos | 4 filas de AND / 60.000 dígitos | 6.000 usuarios sintéticos |
| Entradas | 2 bits / 784 píxeles | 5: sueño, turno nocturno, horas de trabajo, trabajo físico, lesión |
| Normalizar | píxeles ÷ 255 | cada entrada ÷ su máximo |
| Red | `Dense(1, sigmoid)` / CNN + `Dense(10, softmax)` | `Dense(16, relu)` + `Dense(3, softmax)` (147 parámetros) |
| Pérdida | `binary_crossentropy` / `sparse_categorical_crossentropy` | `sparse_categorical_crossentropy` |
| Optimizador | Adam | Adam (lr 0.01), 150 épocas, `EarlyStopping` |
| Resultado | exactitud | **95,83 %** en prueba (1.200 casos) + matriz de confusión |
| Exportar | `.tflite` | los pesos a un archivo Dart (`lib/application/services/fatigue_network_weights.dart`) |

**En la app** (`lib/application/services/fatigue_network.dart`): la red se ejecuta en
Dart puro, multiplicando las entradas por los pesos:
`oculta = relu(x · W1 + b1)` y `salida = softmax(oculta · W2 + b2)`. Gana la
clase con mayor probabilidad, y esa probabilidad se muestra en el plan como
**"Red neuronal · NN % de confianza"**.

**Con Riverpod:** solo cambié una línea en `lib/application/container.dart`:
`userClassifierProvider` ahora devuelve `NeuralClassifier()` en vez de
`RuleBasedClassifier()`. Ninguna pantalla cambió. Si el usuario todavía no
respondió las preguntas de estilo de vida, la red no tiene entradas y se usan
las reglas.

**Un test comprueba** que Dart da las mismas probabilidades que Keras
(diferencia menor a 0,0001) en 5 casos (`test/services/fatigue_network_test.dart`).

**Preguntas que te pueden hacer:**

- *¿Por qué no usaste TFLite como en MNIST?* "La app se presenta en Chrome, y
  el plugin de TFLite no funciona en web. Como mi red es pequeña, 147
  números, la ejecuto en Dart directamente: es la misma matemática que hace
  TFLite por dentro."
- *¿De dónde salen los datos?* "No existe un dataset público con estas
  columnas, así que generé usuarios sintéticos y los etiqueté con las reglas
  expertas que ya tenía (OMS y estudios de sueño). Es honesto decirlo: la red
  aprende a imitar esas reglas. La ventaja es que da una probabilidad, y con
  datos reales se puede volver a entrenar sin cambiar la app."
- *¿Por qué 95,8 % y no 100 %?* "Las reglas tienen cortes exactos, por ejemplo
  dormir menos de 7 horas. Cerca de esos cortes la red duda. La matriz de
  confusión muestra que casi todos los errores son entre medio y alto, nunca
  entre bajo y alto."
- *¿Qué es softmax?* "Convierte los 3 puntajes en probabilidades que suman
  100 %, igual que las 10 clases de MNIST."
- *¿Qué es relu?* "Deja pasar los positivos y convierte los negativos en 0. Le
  permite a la red aprender cosas que no son una línea recta, cosa que una
  sola neurona como la de AND no puede."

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

## 8. Preguntas probables del docente

1. **¿Por qué Riverpod y no GetX?** *"Riverpod detecta errores al compilar
   (si un provider no existe, no compila; con `Get.find` falla al ejecutar),
   no depende del `BuildContext`, y es fácil de probar con
   `ProviderContainer`."*
2. **¿Qué es `ref.watch` y qué es `ref.read`?** *"`watch` es como `Obx`: me
   suscribe y me redibuja. `read` es como llamar al controlador en un botón:
   lo uso una vez, sin suscribirme."*
3. **¿Dónde está el `.obs`?** *"No hay. El estado es el `state` del Notifier.
   Cuando le asigno uno nuevo, Riverpod avisa a quien lo observa."*
4. **¿Dónde está el `Get.put`?** *"En Riverpod no registro nada a mano: el
   provider se declara como variable global y se crea la primera vez que
   alguien lo lee."*
5. **¿Y el `onClose`?** *"`ref.onDispose`. Lo uso en el router para liberar
   el `ValueNotifier`."*
6. **¿Cómo muestras cargando y error?** *"Con `AsyncValue.when`: `loading`,
   `error` y `data`. Reemplaza las tres variables `cargando`, `errorMensaje` y
   la lista que teníamos en GetX."*
7. **¿Quedó algo de `setState`?** *"Sí, solo para estado efímero de una
   pantalla, como el texto que se escribe en un formulario o la animación de
   un gráfico. Riverpod recomienda eso mismo."*
8. **¿Quedó algo de GetX o provider?** *"No. En `pubspec.yaml` solo está
   `flutter_riverpod`."*
