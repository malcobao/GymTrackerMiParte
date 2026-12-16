# Guion de la presentación: GymTracker con Riverpod

Duración: unos 10 minutos. En cada paso tienes **qué hacer**
(clic por clic) y **qué decir** (en cursiva, para decirlo casi igual).

---

## 0. Antes de presentar (hazlo en casa, 15 minutos)

1. Abre VS Code en `C:\Users\Once\Downloads\GymTracker\GymTracker-Coach`
   (Archivo > Abrir carpeta, o en PowerShell:
   `code "C:\Users\Once\Downloads\GymTracker\GymTracker-Coach"`).
   **Ojo:** la carpeta de al lado, `GymTracker\GymTracker`, es otro proyecto
   y NO es el del examen.
2. Abajo a la izquierda en VS Code, la rama debe ser `claude/project-thread-4a5zem`.
3. En la terminal de VS Code ejecuta:
   ```
   flutter pub get
   flutter test
   ```
   Al final debe decir `+142: All tests passed!`. Si no, avísame.
4. **Importante:** `flutter run -d chrome` abre un Chrome *nuevo y vacío*
   cada vez (perfil temporal). Por eso la app siempre empieza en
   "Cuéntanos sobre ti". Tienes dos opciones:
   * **Recomendada:** el día del examen, lánzala 10 minutos antes y haz tú
     los pasos A y B de abajo (perfil + cuestionario + plan). Luego **no
     cierres ese Chrome ni la terminal** hasta presentar.
   * O haz el onboarding en vivo (te toma unos 2 minutos y también se ve bien).
   * Nunca toques **"Borrar todos los datos"** en Ajustes durante la demo.
5. Deja abiertas estas pestañas en VS Code, en este orden:
   1. `lib/main.dart`
   2. `lib/application/container.dart`
   3. `lib/application/presentation/pages/routine_list_screen.dart`
   4. `lib/application/management/coach_providers.dart`
   5. `lib/application/services/predictions.dart` (busca `RobustTrend` con Ctrl+F)
   6. `test/management/providers_test.dart`

---

## 1. Inicio (30 segundos)

**Qué decir:**
*"Les presento GymTracker, el mismo proyecto del tercer parcial. Es una app
de gimnasio que funciona sin internet y guarda todo en SQLite. Tiene
rutinas, registro de series, estadísticas, reportes y un coach con
inteligencia artificial. Para este examen hice tres cosas: migré toda la
app a Riverpod, mejoré el modelo de predicción y preparé el código para
explicarlo."*

---

## 2. Demostración de la app (4–5 minutos)

Todo esto se probó en tu laptop el 16 dic 2026 y funcionó sin errores.
Los textos en **negrita** son los botones tal como aparecen en pantalla.

**Consejo:** espera a que termine la animación de un menú o selector antes
de tocar otra cosa. Si tocas muy rápido, el clic se pierde.

### Paso A. "Cuéntanos sobre ti" (si haces el onboarding en vivo)

**Qué hacer:** arriba a la derecha, botón de idioma → **Español**. Llena
Nombre, Fecha de nacimiento (selector → año → **ACEPTAR**), Sexo, Estatura,
Peso corporal, Experiencia = **Intermedio**, Objetivo principal = **Ganar
músculo**. Luego **Empezar a entrenar**.

**Qué decir:** *"Fíjense que la tarjeta calcula sola la edad y el IMC.
No se guardan, se calculan a partir de la fecha de nacimiento, la estatura
y el peso."*

### Paso B. "Perfil de entrenamiento" (4 pasos, botón **Siguiente**)

**Qué hacer:**
1. **Tu día:** horario (De día), horas sentado, sueño, pasos por día.
2. **Tu tiempo:** días **lun, mié, jue, vie** y 60 min por sesión.
   Elige el día de la semana del examen para que la pestaña Hoy tenga sesión.
3. **Experiencia y salud:** Lesiones → **Rodilla** (Leve). Deportes → Ciclismo.
4. **Tu fuerza:** Sentadilla 80 kg × 8 → aparece "1RM est. 101,3 kg".
   Press de banca 60 × 8 → "1RM est. 76 kg". Luego **Terminar**.

**Qué decir:** *"Con estos datos el modelo clasifica al usuario. El 1RM
estimado usa la fórmula de Epley: peso por uno más repeticiones entre 30."*

### Paso 1. Coach → **Generar mi plan** → **Usar este plan**

**Qué hacer:** en "Tu plan personalizado" toca **Generar mi plan**. Muestra
la clasificación ("Intermedio con tiempo moderado y poco cansancio"), los
chips de días y pasos, y un ejercicio que diga **"Cuidado: Rodilla"**.
Luego **Usar este plan**.

**Señala también** la pastilla **"Red neuronal · NN % de confianza"** (en tu
laptop salió 73 %). Solo aparece al **generar** un plan; si ya tenías uno
guardado de antes, ve a Coach → Plan → **Generar un plan nuevo** para verla.

**Qué decir:** *"El cansancio lo clasifica una red neuronal que entrené en
Keras, igual que en clase: dos capas Dense y softmax con 3 clases, 95,8 % de
exactitud en prueba. Este porcentaje es la probabilidad que da la red. Con
eso el coach arma un plan semanal con series, repeticiones, peso y descanso. Como marqué una lesión de rodilla,
los ejercicios que la cargan salen con una advertencia."*

### Paso 2. Pestaña **Hoy**: marca un ejercicio

**Qué hacer:** dice "Hoy: Pierna A · 0 de 6 hechos". Toca la flecha **>**
de **Sentadilla con barra**. Pon Reps 8, elige **Bien** en "¿Cómo se
sintió el peso?" y toca **Marcar como hecho**. Queda tachado y el anillo
pasa a 1 de 6.

**Qué decir (esta es la parte más importante):**
*"Al marcarlo pasa esto: se escribe en SQLite, un contador llamado
`databaseRevisionProvider` sube en uno, y todos los providers que lo
observan se recalculan solos. Ahora lo vemos en las otras pestañas, sin
recargar nada a mano."*

### Paso 3. **Calendario**

**Qué hacer:** señala el día de hoy con la carita amarilla y la leyenda.

**Qué decir:** *"Hoy ya tiene carita amarilla porque hice una parte del
entrenamiento. Si lo hago completo o subo peso, es verde. El calendario
lee el mismo estado del coach, un `AsyncNotifier`, así que nunca
contradice a la pestaña Hoy."*

### Paso 4. **Progreso**

**Qué hacer:** señala "Objetivo: llegar a …" con la fecha estimada y luego
**Pronóstico de fuerza** (el peso esperado en 4, 8 y 12 semanas).

**Qué decir:** *"Aquí están las predicciones: cuándo llegaría a la meta de
peso corporal a este ritmo y cuánto podría levantar en unas semanas. Esta
es la parte del modelo que mejoré, y en un momento explico cómo."*

Si preguntan por qué dice "1 sesión seguida" pero "Esta semana: 0 de 3":
*"La semana solo cuenta sesiones completas; hoy hice 1 de 6 ejercicios."*

### Paso 5. **Estadísticas**

**Qué hacer:** muestra que ya aparece la serie: Días entrenados 1,
Repeticiones 24, Volumen total 1.920 kg, Mejor 1RM estimado 101,3 kg.

**Qué decir:** *"Estadísticas se actualizó sola. El volumen es 3 series por
8 repeticiones por 80 kilos: 1.920. Si cambio el periodo se vuelve a
consultar la base; si cambio un parámetro del gráfico, solo se recalcula
en memoria. Son providers distintos."*

### Paso 6. **Reportes**

**Qué hacer:** muestra "Resumen por ejercicio" y cambia a **Récords
personales**: las columnas cambian.

**Qué decir:** *"El reporte también es un provider derivado: se arma con
los registros y la configuración que elijo."*

(Ojo: Estadísticas usa "Últimos 90 días" y Reportes "Últimos 30 días" por
defecto. No es un error.)

### Paso 7. **Ajustes**

**Qué hacer:** cambia Idioma a **English** y vuelve a **Español**; cambia
Tema a **Oscuro** y a **Sistema**. Baja hasta "Base de datos local
(SQLite)" y muestra las 4 tablas con sus filas. Si quieres, recarga la
página (F5): idioma, tema y datos se mantienen.

**Qué decir:** *"El idioma y el tema están en `settingsProvider`, un
`Notifier` con estado inmutable. Al cambiarlo se redibuja toda la app y
la preferencia se guarda. Y aquí se ve que todo vive en SQLite local."*

---

## 3. El código (4 minutos)

### Pestaña 1: `lib/main.dart`

Señala `ProviderScope(...)`.

*"Aquí empieza Riverpod. El `ProviderScope` guarda el estado de todos los
providers. Le paso la base de datos ya abierta con `overrides`."*

### Pestaña 2: `lib/application/container.dart`

Señala `routineRepositoryProvider` y luego `class DatabaseRevision`.

*"Este archivo es la inyección de dependencias: las pantallas piden los
repositorios y nunca los crean. En las pruebas reemplazo la base por una en
memoria. Y este es el contador: cada vez que se guarda algo sube en uno, y
todos los providers de datos lo observan. Eso es lo que vieron en la
demostración."*

### Pestaña 3: `lib/application/presentation/pages/routine_list_screen.dart`

Busca con Ctrl+F `ref.watch(routinesProvider`.

*"Así una pantalla usa Riverpod. Con `ref.watch` observa el provider y se
redibuja cuando cambia. `routinesProvider` es una family: recibe `true` o
`false` para mostrar las rutinas archivadas o las activas. En los botones
uso `ref.read`, porque solo ejecutan una acción."*

### Pestaña 4: `lib/application/management/coach_providers.dart`

Busca `class CoachNotifier`.

*"El coach es un `AsyncNotifier`. Su `build` depende del perfil, del plan,
del mes del calendario y del contador. Si cualquiera cambia, se recalcula
solo. Devuelve un `CoachState` inmutable con las caritas, la constancia y
las predicciones."*

### Pestaña 5: `lib/application/services/predictions.dart` (la mejora del modelo)

Busca `RobustTrend`.

*"Antes, el ritmo de peso y la subida de fuerza se calculaban con mínimos
cuadrados, y un solo dato mal escrito arruinaba la predicción. Lo cambié
por el estimador Theil–Sen, que toma la mediana de las pendientes entre
todos los pares de puntos. Es como usar la nota del medio en vez del
promedio: un cero por error casi no la mueve. Además, para la fuerza
calculo un intervalo de predicción aproximado del 95 % con la dispersión de
los datos del propio usuario."*

### Pestaña 5b: `lib/application/services/fatigue_network.dart` + el notebook

Abre `tool/neural_classifier/entrenar_red_cansancio.ipynb` (o en Colab).

*"Esta es la red neuronal. La entrené en Colab como en clase: 6.000 usuarios,
5 entradas normalizadas, `Dense(16, relu)` y `Dense(3, softmax)`. Exporté los
pesos a Dart, y aquí la app hace la multiplicación: relu y luego softmax.
Para conectarla solo cambié el provider `userClassifierProvider`; ninguna
pantalla se enteró."*

### Pestaña 6: `test/management/providers_test.dart` + terminal

Ejecuta en la terminal:

```
flutter test
```

*"Estas pruebas usan `ProviderContainer`, que es Riverpod sin pantallas.
Por ejemplo, esta comprueba que al crear una rutina el contador sube y la
lista se actualiza sola. En total hay 142 pruebas y todas pasan."*

(Mientras corren las pruebas, unos 30 segundos, pasa al cierre.)

---

## 4. Cierre (30 segundos)

*"En resumen: la app es la misma del tercer parcial, pero ahora toda la
gestión de estado está en Riverpod. Quité provider y todos los
ChangeNotifier, mejoré el modelo con una tendencia robusta y un intervalo
de predicción, y todo está verificado con pruebas automáticas. Gracias,
¿tienen preguntas?"*

Para las preguntas, repasa la **Parte 7** de la guía fácil
(`guia_facil_para_defender.md`).

---

## Plan B (si algo falla en vivo)

* **La app no abre en Chrome:** cierra la terminal, abre otra y ejecuta
  `flutter clean`, después `flutter pub get` y `flutter run -d chrome`.
  Mientras tanto, explica el código (sección 3).
* **No hay plan en el Coach:** toca **Generar mi plan** y luego **Usar
  este plan**.
* **Un clic no hace nada:** espera un segundo a que termine la animación y
  vuelve a tocar.
* **Se ve un detalle raro en un gráfico** (una etiqueta partida o cortada
  en el eje): es solo visual; sigue adelante.
* **No hay datos en Estadísticas:** en **Ajustes**, toca **Cargar datos de
  ejemplo**.
* **Te preguntan algo que no sabes:** *"No lo recuerdo de memoria, pero sé
  en qué archivo está."* Ábrelo y lee el comentario que hay encima del
  código.
