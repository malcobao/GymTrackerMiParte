# Cómo defender GymTracker (versión fácil)

Esta guía no te pide entender todo el código. Te pide saber **contar la
historia**, **reconocer 5 pedazos de código** y **responder 10 preguntas**.
Si te aprendes esto, puedes explicar el proyecto con seguridad.

---

## Parte 1. La idea en 1 minuto (con un ejemplo de la vida real)

Imagina tu **colegio**.

* Hay una **pizarra de anuncios** en la entrada. Todos los salones miran esa
  pizarra.
* Cuando el director cambia algo en la pizarra ("mañana no hay clases"),
  **todos los salones se enteran solos**. Nadie tiene que ir salón por salón
  avisando.

**Riverpod es esa pizarra.**

* Cada cosa importante de la app (tu perfil, tus rutinas, tus estadísticas,
  el plan del coach) está escrita en la pizarra. A cada una de esas cosas se
  le llama **provider**.
* Las **pantallas** de la app son los salones: miran la pizarra.
* Cuando algo cambia, las pantallas que lo miran **se actualizan solas**.

**Antes** (tercer parcial) la app usaba otra herramienta, `provider` con
`ChangeNotifier`. Era como si cada salón tuviera que **pedir** que le
avisen y **acordarse** de dejar de pedirlo al cerrar. Si alguien se
olvidaba, había errores.

**Ahora** todo usa Riverpod: la pizarra avisa sola.

> Frase para decir: *"Migré toda la gestión de estado a Riverpod. Cada dato
> de la app es un provider, las pantallas lo observan con `ref.watch` y se
> actualizan solas cuando el dato cambia."*

---

## Parte 2. Solo 6 palabras que tienes que saber

| Palabra | Qué es (fácil) | Ejemplo de la vida real |
| --- | --- | --- |
| **Provider** | Un dato o servicio de la app guardado en la pizarra | Un anuncio en la pizarra |
| **ProviderScope** | La pizarra completa (donde viven todos los providers) | El tablero de la entrada |
| **ref.watch** | "Mira este dato y **avísame si cambia**" | Seguir una página en redes: te llegan las novedades |
| **ref.read** | "Dame el dato **una vez**, no me avises después" | Mirar la hora una vez |
| **Notifier** | Un provider que **tiene botones** para cambiar su dato | El control remoto de la tele: tiene el canal y botones para cambiarlo |
| **AsyncValue** | Un dato que **tarda en llegar**: puede estar *cargando*, *listo* o *con error* | Un pedido de comida: en camino, entregado o cancelado |

Regla de oro (memorízala):

> **`watch` para mostrar, `read` para hacer.**
> `watch` dentro de lo que se dibuja; `read` cuando se aprieta un botón.

---

## Parte 3. Los 5 pedazos de código que tienes que saber señalar

No necesitas entender cada símbolo. Necesitas **saber dónde está** y **qué
decir** cuando el docente lo vea.

### Pedazo 1: la pizarra se crea en `lib/main.dart`

```dart
runApp(
  ProviderScope(
    overrides: appOverrides(db, prefs),
    retry: noRetry,
    child: const GymTrackerApp(),
  ),
);
```

**Qué decir:** *"Aquí se crea el `ProviderScope`, que guarda el estado de
todos los providers. Le paso la base de datos ya abierta con `overrides`.
`retry: noRetry` apaga los reintentos automáticos de Riverpod 3, porque la
base es local y reintentar fallaría igual."*

### Pedazo 2: la caja de herramientas, en `lib/application/container.dart`

```dart
final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => SqliteRoutineRepository(
    ref.watch(databaseProvider),
    ref.watch(databaseChangesProvider),
  ),
);
```

**Ejemplo de la vida real:** una caja de herramientas. Cuando una pantalla
necesita "algo que guarde rutinas", no lo fabrica: lo **pide** a la caja.

**Qué decir:** *"Esto es inyección de dependencias. La pantalla no sabe que
detrás hay SQLite; solo pide el repositorio. En las pruebas lo cambio por
una base en memoria sin tocar las pantallas."*

### Pedazo 3: el contador mágico (lo más importante), en el mismo archivo

```dart
class DatabaseRevision extends Notifier<int> {
  int build() => 0;
  void bump() => state++;
}
```

**Ejemplo de la vida real:** un **contador de visitas**. Cada vez que
alguien **guarda algo** en la base de datos, el número sube: 0, 1, 2, 3…

Y todos los providers que leen datos empiezan con esta línea:

```dart
ref.watch(databaseRevisionProvider);
```

O sea, *"miro el contador; si sube, vuelvo a leer mis datos"*.

**Qué decir:** *"Cuando guardo una serie en Entrenamiento, el contador sube.
Estadísticas, Reportes y el Coach observan ese contador, así que se
actualizan solos aunque estén en otra pestaña. Antes cada pantalla tenía
que suscribirse y desuscribirse a mano."*

### Pedazo 4: una pantalla mirando la pizarra, en `lib/application/presentation/pages/routine_list_screen.dart`

```dart
final showArchived = ref.watch(routineListProvider);
final routines = ref.watch(routinesProvider(showArchived));
```

**Ejemplo de la vida real:** la primera línea es un **interruptor**
("¿muestro las rutinas archivadas, sí o no?"). La segunda pide **la lista
que corresponde** a ese interruptor.

**Qué decir:** *"La pantalla observa dos providers. `routinesProvider` es una
**family**: recibe un parámetro, `true` o `false`, y guarda una lista para
cada uno. Si muevo el interruptor, la pantalla pide la otra lista y Riverpod
la carga."*

Y los botones de la pantalla usan `read`:

```dart
await ref.read(routineListProvider.notifier).create(nombre, descripcion);
```

**Qué decir:** *"Para un botón uso `read`, porque no hay nada que redibujar,
solo una acción. Y no tengo que recargar la lista a mano: al guardar sube
el contador y la lista se actualiza sola."*

### Pedazo 5: el Coach (la parte de IA), en `lib/application/management/coach_providers.dart`

```dart
class CoachNotifier extends AsyncNotifier<CoachState> {
  Future<CoachState> build() async {
    ref.watch(databaseRevisionProvider);
    final month = ref.watch(coachMonthProvider);
    ...
  }
}
```

**Ejemplo de la vida real:** una **calculadora** que recalcula sola cada vez
que cambias un número de la operación.

**Qué decir:** *"El coach es un `AsyncNotifier`. Su `build` lee el perfil,
el plan, lo que marqué cada día y mis pesajes, y calcula todo: las caritas
del calendario, la constancia y la fecha estimada para llegar a la meta. Si
marco un ejercicio o cambio de mes, `build` se vuelve a ejecutar solo. El
resultado es un `CoachState` inmutable: no se modifica, se reemplaza por uno
nuevo."*

---

## Parte 4. La historia de un clic (cuéntala como un cuento)

**Marco "Sentadilla, 60 kg, bien" en la pestaña Hoy:**

1. 👆 Aprieto **Guardar** → la pantalla hace `ref.read(coachProvider.notifier).complete(...)`.
2. 💾 Se guarda en **SQLite** (la base de datos del celular).
3. 🔢 El **contador** sube de, por ejemplo, 7 a 8.
4. 📣 Riverpod avisa a **todos** los que miran el contador.
5. 🧮 El **Coach** recalcula: la carita del día pasa a feliz y la fecha
   estimada se actualiza.
6. 📊 **Estadísticas y Reportes** también se actualizan solos. (Riverpod 3
   espera a que esas pantallas estén visibles para no gastar trabajo.)

> Si el docente te pide explicar cómo funciona la app, **cuenta esta
> historia**. Es la respuesta más completa que puedes dar.

---

## Parte 5. La mejora del modelo (punto 2), explicada fácil

**El problema.** La app calcula a qué ritmo bajas (o subes) de peso con tus
pesajes. Antes usaba un método llamado **mínimos cuadrados**, que se deja
engañar por **un solo dato raro**.

**Ejemplo:** pesas 85, 84,5, 84, 83,5… y un día te equivocas y escribes
**58** en vez de 85. Con el método viejo, la app creía que estabas bajando
mucho más rápido de lo real.

**La solución: el método Theil–Sen** (Sen, 1968).

**Ejemplo de la vida real: una votación.**

* El método viejo era como sacar el **promedio** de notas: si alguien saca
  0 por error, baja el promedio de todos.
* El método nuevo es como tomar la **mediana**, la nota del medio: un 0
  raro casi no la mueve.

Theil–Sen mide la pendiente entre **todos los pares de pesajes** y se queda
con la **del medio** (la mediana). Aunque hasta cerca del 29 % de los datos
estén mal, el resultado casi no cambia.

**Segunda mejora: un rango honesto para la fuerza.** Antes, la predicción
de tu 1RM mostraba siempre un rango fijo. Ahora, si tienes 4 o más días
registrados, el rango se calcula **con tus propios datos**:

* si registras de forma pareja, el rango es **angosto** (la app está más segura);
* si tus datos varían mucho, el rango es **ancho** (la app avisa que está menos segura).

**Qué decir:** *"Reemplacé mínimos cuadrados por el estimador robusto
Theil–Sen, que usa la mediana de las pendientes, así un pesaje mal escrito
no arruina la predicción. Y para la fuerza agregué un intervalo de
predicción aproximado del 95 % calculado con la dispersión de los datos del
usuario. Lo demuestra una prueba automática: con un dato erróneo, Theil–Sen
sigue dando −0,5 kg por semana y el método viejo se desvía."*

**Si te preguntan los límites (decirlo te da puntos por honestidad):**
*"El intervalo es aproximado, y no es un modelo entrenado con datos
porque no existe un conjunto de datos público que relacione el estilo de
vida con las rutinas."*

---

## Parte 6. Guion de 3 minutos para la presentación

Léelo en voz alta varias veces. Puedes decirlo casi de memoria.

> **(1. Qué es)** "GymTracker es una app de gimnasio que funciona sin
> internet, con SQLite. Tiene rutinas, registro de series, estadísticas,
> reportes y un coach con inteligencia artificial que clasifica al usuario,
> le arma un plan semanal, le da un checklist diario, muestra un calendario
> con caritas y predice cuándo llegará a su meta."
>
> **(2. Qué cambié)** "Para el examen final migré **toda** la gestión de
> estado a **Riverpod 3**. Quité el paquete provider y todos los
> ChangeNotifier. Ahora cada dato es un provider."
>
> **(3. Cómo está organizado)** "En `application/container.dart` está la
> inyección de dependencias: la base de datos, los repositorios y los
> puntos donde se conecta la clasificación. Cada pantalla tiene su archivo
> de providers. Uso `Notifier` para lo que cambia con botones,
> `FutureProvider` para datos que solo se leen y `AsyncNotifier` para el
> coach."
>
> **(4. La idea clave)** "Hay un contador, `databaseRevisionProvider`, que
> sube cada vez que se guarda algo. Todos los providers de datos lo
> observan, así que toda la app se actualiza sola."
>
> **(5. Demostración)** *(Muestra la app: marca un ejercicio en Hoy → ve
> al Calendario → la carita cambió → ve a Estadísticas → el número
> cambió.)* "No recargué nada a mano: lo hizo Riverpod."
>
> **(6. Mejora del modelo)** "Además mejoré el modelo de predicción con el
> estimador robusto Theil–Sen y un intervalo de predicción basado en los
> datos del usuario."
>
> **(7. Calidad)** "Tiene 136 pruebas automáticas que pasan, incluidas
> pruebas de los providers sin interfaz, usando `ProviderContainer`."

---

## Parte 7. Las 10 preguntas más probables (respuestas cortas)

1. **¿Qué es Riverpod?**
   "Una librería de gestión de estado e inyección de dependencias. Cada
   dato es un provider y las pantallas lo observan."

2. **¿Por qué Riverpod y no Provider?**
   "Provider depende del `context` y si pides algo que no existe, falla
   cuando la app ya está corriendo. En Riverpod, si el provider no existe,
   el código ni siquiera compila. Además los datos derivados se recalculan
   solos y es más fácil de probar."

3. **¿Diferencia entre `watch` y `read`?**
   "`watch` observa y redibuja cuando el dato cambia; lo uso en `build`.
   `read` lee una sola vez; lo uso en botones."

4. **¿Qué es un Notifier?**
   "Un provider con métodos para cambiar su estado. Cambio el estado
   asignando `state = nuevoValor` y quien lo observa se actualiza."

5. **¿Qué es `AsyncValue`?**
   "El estado de algo que tarda: cargando, listo o error. Con `.when`
   dibujo cada caso."

6. **¿Qué es `family`?**
   "Un provider con parámetro. Por ejemplo, `routinesProvider(true)` da
   las rutinas archivadas y `routinesProvider(false)` las activas."

7. **¿Qué es `autoDispose`?**
   "Borra el estado cuando nadie lo usa. Si cierro el cuestionario sin
   guardar, las respuestas se descartan."

8. **¿Cómo se actualizan las estadísticas si guardo algo en otra pestaña?**
   "Con el contador `databaseRevisionProvider`: sube al guardar, y las
   estadísticas lo observan."

9. **¿Cómo pruebas los providers?**
   "Con `ProviderContainer`, que es como el `ProviderScope` pero sin
   pantallas. Está en `test/management/providers_test.dart`."

10. **¿Por qué todavía hay `setState` en algunas pantallas?**
    "Solo para cosas que importan a un único widget, como lo que escribes en
    un campo de texto. Todo el estado de la aplicación está en Riverpod."

---

## Parte 8. Si te preguntan algo que no sabes

No inventes. Di algo así:

> "No lo recuerdo de memoria, pero sé dónde está: es el archivo X. Lo abro
> y lo explico."

Luego abre el archivo y lee el **comentario en inglés que está encima** del
código: casi todos los providers tienen uno que explica qué hacen.

Archivos para tener abiertos en VS Code durante la defensa:

1. `lib/main.dart` (pedazo 1)
2. `lib/application/container.dart` (pedazos 2 y 3)
3. `lib/application/presentation/pages/routine_list_screen.dart` y `routine_list_providers.dart` (pedazo 4)
4. `lib/application/management/coach_providers.dart` (pedazo 5)
5. `lib/application/services/predictions.dart`: busca `RobustTrend` (la mejora)
6. `test/management/providers_test.dart` (las pruebas de Riverpod)

---

## Parte 9. Plan de práctica para esta noche (unos 60 minutos)

1. **10 min:** lee las Partes 1 y 2. Explícale la "pizarra" a alguien de tu
   casa (o a ti mismo en voz alta).
2. **15 min:** abre los 5 archivos en VS Code y **encuentra** cada pedazo
   de la Parte 3. Solo encontrarlos y decir la frase.
3. **10 min:** cuenta la historia del clic (Parte 4) sin mirar.
4. **10 min:** practica la mejora del modelo con el ejemplo de la nota 0
   (Parte 5).
5. **15 min:** lee el guion (Parte 6) en voz alta 3 veces y repasa las 10
   preguntas (Parte 7).

Ninguna guía puede asegurar la nota, porque eso depende del docente. Pero
si puedes contar la historia, señalar los 5 pedazos y responder las 10
preguntas, cubres los tres puntos del examen.
