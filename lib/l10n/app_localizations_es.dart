// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Gym Tracker';

  @override
  String get navRoutines => 'Rutinas';

  @override
  String get navStatistics => 'Estadísticas';

  @override
  String get navReports => 'Reportes';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get create => 'Crear';

  @override
  String get delete => 'Eliminar';

  @override
  String get edit => 'Editar';

  @override
  String get archive => 'Archivar';

  @override
  String get restore => 'Restaurar';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get loading => 'Cargando';

  @override
  String get nameLabel => 'Nombre';

  @override
  String get descriptionLabel => 'Descripción (opcional)';

  @override
  String get errRequired => 'Este campo es obligatorio';

  @override
  String errTooLong(int max) {
    return 'Usa como máximo $max caracteres';
  }

  @override
  String get errNotANumber => 'Escribe un número';

  @override
  String get errNotWholeNumber => 'Escribe un número entero';

  @override
  String errOutOfRange(num min, num max) {
    final intl.NumberFormat minNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minString = minNumberFormat.format(min);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Debe estar entre $minString y $maxString';
  }

  @override
  String get errDuplicateName => 'Ese nombre ya existe';

  @override
  String errAgeRange(int min, int max) {
    return 'La edad debe estar entre $min y $max años';
  }

  @override
  String get errorDuplicate => 'Ese nombre ya está en uso.';

  @override
  String get errorInvalidData =>
      'Algunos valores están fuera del rango permitido.';

  @override
  String errorInUse(int count) {
    return 'Tiene $count series registradas.';
  }

  @override
  String get errorNotFound => 'Ese elemento ya no existe.';

  @override
  String get errorStorage => 'No se pudo acceder a la base de datos local.';

  @override
  String get sexMale => 'Hombre';

  @override
  String get sexFemale => 'Mujer';

  @override
  String get sexUnspecified => 'Prefiero no decirlo';

  @override
  String get levelBeginner => 'Principiante';

  @override
  String get levelIntermediate => 'Intermedio';

  @override
  String get levelAdvanced => 'Avanzado';

  @override
  String get goalStrength => 'Ganar fuerza';

  @override
  String get goalMuscleGain => 'Ganar músculo';

  @override
  String get goalFatLoss => 'Perder grasa';

  @override
  String get goalGeneralFitness => 'Condición física general';

  @override
  String get muscleChest => 'Pecho';

  @override
  String get muscleBack => 'Espalda';

  @override
  String get muscleShoulders => 'Hombros';

  @override
  String get muscleBiceps => 'Bíceps';

  @override
  String get muscleTriceps => 'Tríceps';

  @override
  String get muscleLegs => 'Piernas';

  @override
  String get muscleGlutes => 'Glúteos';

  @override
  String get muscleCore => 'Core / abdomen';

  @override
  String get muscleFullBody => 'Cuerpo completo';

  @override
  String get muscleOther => 'Otro';

  @override
  String get muscleNone => 'Sin grupo muscular';

  @override
  String get onboardingTitle => 'Cuéntanos sobre ti';

  @override
  String get onboardingIntro =>
      'Se usa para personalizar tu entrenamiento. Puedes cambiarlo cuando quieras.';

  @override
  String get editProfile => 'Editar perfil';

  @override
  String get birthDate => 'Fecha de nacimiento';

  @override
  String get chooseDate => 'Elige una fecha';

  @override
  String get sex => 'Sexo';

  @override
  String get height => 'Estatura';

  @override
  String get bodyWeight => 'Peso corporal';

  @override
  String get experience => 'Experiencia';

  @override
  String get mainGoal => 'Objetivo principal';

  @override
  String get startTraining => 'Empezar a entrenar';

  @override
  String get profileSaved => 'Perfil guardado';

  @override
  String ageAndBmi(int age, String bmi) {
    return '$age años · IMC $bmi';
  }

  @override
  String get myRoutines => 'Mis rutinas';

  @override
  String get archivedRoutines => 'Rutinas archivadas';

  @override
  String get showArchived => 'Ver archivadas';

  @override
  String get routineFab => 'Rutina';

  @override
  String get noRoutines =>
      'Aún no tienes rutinas. Crea la primera, por ejemplo \"Empuje\".';

  @override
  String get noArchivedRoutines => 'No hay rutinas archivadas.';

  @override
  String get createRoutine => 'Crear rutina';

  @override
  String get newRoutine => 'Nueva rutina';

  @override
  String get editRoutine => 'Editar rutina';

  @override
  String exerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ejercicios',
      one: '1 ejercicio',
      zero: 'Sin ejercicios',
    );
    return '$_temp0';
  }

  @override
  String get routineCreated => 'Rutina creada';

  @override
  String get routineUpdated => 'Rutina actualizada';

  @override
  String get routineArchived => 'Rutina archivada';

  @override
  String get routineRestored => 'Rutina restaurada';

  @override
  String get routineDeleted => 'Rutina eliminada';

  @override
  String deleteTitle(String name) {
    return '¿Eliminar \"$name\"?';
  }

  @override
  String get deleteRoutineMessage =>
      'La rutina y sus ejercicios se eliminan definitivamente.';

  @override
  String get deleteExerciseMessage =>
      'El ejercicio se elimina definitivamente.';

  @override
  String inUseTitle(String name) {
    return '\"$name\" tiene historial';
  }

  @override
  String inUseMessage(int count) {
    return 'La base de datos bloqueó la eliminación: $count series registradas dependen de este elemento (integridad referencial). Archívalo para ocultarlo y conservar el historial, o elimínalo junto con todas sus series.';
  }

  @override
  String get deleteEverything => 'Eliminar todo';

  @override
  String get addExercise => 'Agregar ejercicio';

  @override
  String get editExercise => 'Editar ejercicio';

  @override
  String get noExercises => 'Esta rutina todavía no tiene ejercicios.';

  @override
  String get noArchivedExercises => 'No hay ejercicios archivados.';

  @override
  String get archivedExercises => 'Ejercicios archivados';

  @override
  String get startWorkout => 'Empezar el entrenamiento de hoy';

  @override
  String get progressTooltip => 'Progreso';

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get exerciseNameHint => 'Nombre, p. ej. Press de banca';

  @override
  String get muscleGroupOptional => 'Grupo muscular (opcional)';

  @override
  String get targetSets => 'Series objetivo';

  @override
  String get targetReps => 'Repeticiones objetivo';

  @override
  String targetLabel(int sets, int reps) {
    return '$sets × $reps';
  }

  @override
  String targetSetsOnly(int sets) {
    return '$sets series';
  }

  @override
  String targetRepsOnly(int reps) {
    return '$reps reps';
  }

  @override
  String get exerciseAdded => 'Ejercicio agregado';

  @override
  String get exerciseUpdated => 'Ejercicio actualizado';

  @override
  String get exerciseArchived => 'Ejercicio archivado';

  @override
  String get exerciseRestored => 'Ejercicio restaurado';

  @override
  String get exerciseDeleted => 'Ejercicio eliminado';

  @override
  String workoutOf(String date) {
    return 'Entrenamiento del $date';
  }

  @override
  String get weight => 'Peso';

  @override
  String get reps => 'Reps';

  @override
  String get logSet => 'Registrar serie';

  @override
  String setLogged(int number) {
    return 'Serie $number registrada';
  }

  @override
  String setDeleted(int number) {
    return 'Serie $number eliminada';
  }

  @override
  String get setUpdated => 'Serie actualizada';

  @override
  String editSet(int number) {
    return 'Editar serie $number';
  }

  @override
  String deleteSet(int number) {
    return 'Eliminar serie $number';
  }

  @override
  String get noExercisesWorkout => 'Primero agrega ejercicios a esta rutina.';

  @override
  String targetPrefix(String target) {
    return 'Objetivo: $target';
  }

  @override
  String get bestOneRepMax => 'Mejor 1RM estimado';

  @override
  String get changeSinceFirst => 'Cambio desde el primer día';

  @override
  String get trainingDays => 'Días entrenados';

  @override
  String get oneRepMaxPerDay => '1RM estimado por día';

  @override
  String get epleyNote =>
      'Se estima con la fórmula de Epley: peso × (1 + reps / 30).';

  @override
  String get history => 'Historial';

  @override
  String get date => 'Fecha';

  @override
  String get topSet => 'Serie más pesada';

  @override
  String get estimated1rm => '1RM est.';

  @override
  String get volume => 'Volumen';

  @override
  String get noSetsForExercise => 'Aún no hay series de este ejercicio.';

  @override
  String get period => 'Periodo';

  @override
  String get last7Days => 'Últimos 7 días';

  @override
  String get last30Days => 'Últimos 30 días';

  @override
  String get last90Days => 'Últimos 90 días';

  @override
  String get lastYear => 'Últimos 12 meses';

  @override
  String get allTime => 'Todo el historial';

  @override
  String get customRange => 'Rango personalizado…';

  @override
  String get routine => 'Rutina';

  @override
  String get allRoutines => 'Todas las rutinas';

  @override
  String get exercise => 'Ejercicio';

  @override
  String get allExercises => 'Todos los ejercicios';

  @override
  String get muscleGroup => 'Grupo muscular';

  @override
  String get allMuscleGroups => 'Todos los grupos';

  @override
  String get filters => 'Filtros';

  @override
  String get archivedTag => 'archivado';

  @override
  String get statsSets => 'Series';

  @override
  String get statsReps => 'Repeticiones';

  @override
  String get statsVolume => 'Volumen total';

  @override
  String get statsAvgVolume => 'Volumen prom. / sesión';

  @override
  String get statsAvgSets => 'Series prom. / sesión';

  @override
  String get statsStreak => 'Racha semanal';

  @override
  String statsWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count semanas',
      one: '1 semana',
    );
    return '$_temp0';
  }

  @override
  String get chartOverTime => 'Progreso en el tiempo';

  @override
  String get metric => 'Métrica';

  @override
  String get groupBy => 'Agrupar por';

  @override
  String get groupDay => 'Día';

  @override
  String get groupWeek => 'Semana';

  @override
  String get groupMonth => 'Mes';

  @override
  String get chartOneRepMax => 'Progreso del 1RM estimado';

  @override
  String get chooseExercise => 'Elige un ejercicio';

  @override
  String get chartMuscleGroups => 'Distribución por grupo muscular';

  @override
  String get chartWeekdays => 'Días entrenados por día de la semana';

  @override
  String get chartTopExercises => 'Ejercicios destacados';

  @override
  String get rankBy => 'Clasificar por';

  @override
  String get rankOneRepMax => 'Mejor 1RM';

  @override
  String topN(int count) {
    return 'Top $count';
  }

  @override
  String get noData =>
      'No hay series en esta selección. Registra un entrenamiento o carga los datos de ejemplo en Ajustes.';

  @override
  String get noDataExercise => 'No hay series de este ejercicio en el periodo.';

  @override
  String get reportType => 'Reporte';

  @override
  String get reportSetLog => 'Registro de series';

  @override
  String get reportByExercise => 'Resumen por ejercicio';

  @override
  String get reportByPeriod => 'Resumen por periodo';

  @override
  String get reportRecords => 'Récords personales';

  @override
  String get reportSetLogInfo => 'Cada serie registrada, una por fila.';

  @override
  String get reportByExerciseInfo =>
      'Días, series, reps, volumen y mejores marcas por ejercicio.';

  @override
  String get reportByPeriodInfo =>
      'Tu entrenamiento agrupado por día, semana o mes.';

  @override
  String get reportRecordsInfo =>
      'Peso máximo y mejor 1RM estimado por ejercicio, con fechas.';

  @override
  String get show => 'Mostrar';

  @override
  String get order => 'Orden';

  @override
  String get sortBy => 'Ordenar por';

  @override
  String get ascending => 'Ascendente';

  @override
  String get descending => 'Descendente';

  @override
  String rowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas',
      one: '1 fila',
    );
    return '$_temp0';
  }

  @override
  String get total => 'Total';

  @override
  String get copyCsv => 'Copiar como CSV';

  @override
  String get csvCopied =>
      'Reporte copiado como CSV. Pégalo en Excel o Google Sheets.';

  @override
  String get colDate => 'Fecha';

  @override
  String get colPeriod => 'Periodo';

  @override
  String get colRoutine => 'Rutina';

  @override
  String get colExercise => 'Ejercicio';

  @override
  String get colMuscleGroup => 'Grupo muscular';

  @override
  String get colSetNumber => 'Serie';

  @override
  String get colWeight => 'Peso';

  @override
  String get colReps => 'Reps';

  @override
  String get colVolume => 'Volumen';

  @override
  String get colSets => 'Series';

  @override
  String get colDays => 'Días';

  @override
  String get colTopWeight => 'Peso máximo';

  @override
  String get colTopWeightDate => 'Fecha peso máx.';

  @override
  String get colBestOneRepMax => 'Mejor 1RM est.';

  @override
  String get colBestOneRepMaxDate => 'Fecha 1RM';

  @override
  String weekOf(String date) {
    return 'Semana del $date';
  }

  @override
  String get profileSection => 'Perfil';

  @override
  String get appearance => 'Apariencia';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Automático';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get accentColor => 'Color de acento';

  @override
  String get weightUnit => 'Unidad de peso';

  @override
  String get databaseSection => 'Base de datos local (SQLite)';

  @override
  String get databaseInfo =>
      'Todo se guarda en este dispositivo en tablas relacionadas.';

  @override
  String tableRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas',
      one: '1 fila',
    );
    return '$_temp0';
  }

  @override
  String get tableProfile => 'profile — tu perfil';

  @override
  String get tableRoutines => 'routines — rutinas de entrenamiento';

  @override
  String get tableExercises => 'exercises — ejercicios de cada rutina';

  @override
  String get tableSets => 'workout_sets — cada serie realizada';

  @override
  String get loadSampleData => 'Cargar datos de ejemplo';

  @override
  String get loadSampleDataInfo =>
      'Agrega 3 rutinas y 8 semanas de entrenamientos para probar estadísticas y reportes.';

  @override
  String get sampleDataLoaded => 'Datos de ejemplo cargados';

  @override
  String get deleteAllData => 'Borrar todos los datos';

  @override
  String get deleteAllDataMessage =>
      'Se borran de este dispositivo todas las rutinas, ejercicios, series, tu perfil y tus datos de entrenamiento. No se puede deshacer.';

  @override
  String get about => 'Acerca de';

  @override
  String get aboutText =>
      'Registro personal de gimnasio. Funciona sin internet; tus datos nunca salen de este dispositivo.';

  @override
  String get trainingProfile => 'Perfil de entrenamiento';

  @override
  String get tpIntro =>
      'Unas preguntas para que la app adapte tu plan. Toma unos dos minutos.';

  @override
  String get later => 'Más tarde';

  @override
  String get next => 'Siguiente';

  @override
  String get back => 'Atrás';

  @override
  String get finish => 'Terminar';

  @override
  String stepOf(int step, int total) {
    return 'Paso $step de $total';
  }

  @override
  String get tpStepLifestyle => 'Tu día';

  @override
  String get tpStepLifestyleInfo =>
      'El trabajo, el sueño y el movimiento diario cambian cuánto entrenamiento puedes recuperar.';

  @override
  String get tpStepAvailability => 'Tu tiempo';

  @override
  String get tpStepAvailabilityInfo =>
      'Elige los días que puedes entrenar y cuánto tiempo tienes.';

  @override
  String get tpStepHealth => 'Experiencia y salud';

  @override
  String get tpStepHealthInfo =>
      'Para que el plan se ajuste a tu nivel y cuide lo que te duele.';

  @override
  String get tpStepStrength => 'Tu fuerza';

  @override
  String get workSchedule => 'Horario de trabajo';

  @override
  String get scheduleDay => 'De día';

  @override
  String get scheduleNight => 'Turno noche';

  @override
  String get scheduleRotating => 'Turnos rotativos';

  @override
  String get scheduleFlexible => 'Flexible';

  @override
  String get scheduleNone => 'No trabajo';

  @override
  String get occupationActivity =>
      'En el trabajo pasas la mayor parte del tiempo…';

  @override
  String get occupationSedentary => 'Sentado';

  @override
  String get occupationStanding => 'De pie o caminando';

  @override
  String get occupationPhysical => 'Haciendo trabajo físico';

  @override
  String get workHours => 'Horas de trabajo o estudio por semana';

  @override
  String hoursPerWeek(int count) {
    return '$count h / semana';
  }

  @override
  String get sleepHours => 'Sueño por noche';

  @override
  String hoursValue(String value) {
    return '$value h';
  }

  @override
  String get dailySteps => 'Pasos por día (promedio)';

  @override
  String get dailyStepsHint =>
      '¿No lo sabes? La app de salud de tu teléfono lo muestra.';

  @override
  String stepsValue(String value) {
    return '$value pasos';
  }

  @override
  String get availableDays => 'Días que puedes entrenar';

  @override
  String get errPickDay => 'Elige al menos un día';

  @override
  String get sessionLength => 'Tiempo por sesión';

  @override
  String minutesValue(int count) {
    return '$count min';
  }

  @override
  String weeklySummary(int days, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days días',
      one: '1 día',
    );
    return '$_temp0 · $minutes min por semana';
  }

  @override
  String get levelBeginnerInfo =>
      'Nuevo en el gimnasio, o menos de 6 meses entrenando con regularidad';

  @override
  String get levelIntermediateInfo =>
      'De 6 meses a 2 años entrenando con regularidad';

  @override
  String get levelAdvancedInfo =>
      'Más de 2 años, conoces bien tus levantamientos';

  @override
  String get injuries => 'Lesiones o dolores';

  @override
  String get injuriesInfo =>
      'Marca las zonas que te duelen o limitan. Déjalo vacío si no tienes.';

  @override
  String get severity => 'Gravedad';

  @override
  String get severityMild => 'Leve';

  @override
  String get severityModerate => 'Moderada';

  @override
  String get severitySevere => 'Grave';

  @override
  String get injuryNotes => 'Notas (opcional)';

  @override
  String get areaNeck => 'Cuello';

  @override
  String get areaShoulder => 'Hombro';

  @override
  String get areaElbow => 'Codo';

  @override
  String get areaWrist => 'Muñeca';

  @override
  String get areaUpperBack => 'Espalda alta';

  @override
  String get areaLowerBack => 'Espalda baja';

  @override
  String get areaHip => 'Cadera';

  @override
  String get areaKnee => 'Rodilla';

  @override
  String get areaAnkle => 'Tobillo';

  @override
  String get areaOther => 'Otra zona';

  @override
  String get activities => 'Deportes y cardio que te gustan';

  @override
  String get activitiesInfo =>
      'Opcional. Sirve para sugerirte cardio que de verdad harás.';

  @override
  String get kindCardio => 'Cardio';

  @override
  String get kindSport => 'Deportes';

  @override
  String get activityWalking => 'Caminar';

  @override
  String get activityRunning => 'Correr';

  @override
  String get activityCycling => 'Ciclismo';

  @override
  String get activitySwimming => 'Natación';

  @override
  String get activityRowing => 'Remo';

  @override
  String get activityElliptical => 'Elíptica';

  @override
  String get activityJumpRope => 'Saltar la cuerda';

  @override
  String get activityHiking => 'Senderismo';

  @override
  String get activityFootball => 'Fútbol';

  @override
  String get activityBasketball => 'Básquet';

  @override
  String get activityVolleyball => 'Vóley';

  @override
  String get activityTennis => 'Tenis';

  @override
  String get activityMartialArts => 'Artes marciales';

  @override
  String get activityDancing => 'Baile';

  @override
  String get activityYoga => 'Yoga';

  @override
  String get movementSquat => 'Sentadilla';

  @override
  String get movementBenchPress => 'Press de banca';

  @override
  String get movementDeadlift => 'Peso muerto';

  @override
  String get movementOverheadPress => 'Press militar';

  @override
  String get movementBarbellRow => 'Remo con barra';

  @override
  String get movementGobletSquat => 'Sentadilla goblet';

  @override
  String get movementDumbbellBenchPress => 'Press de banca con mancuernas';

  @override
  String get movementDumbbellRomanianDeadlift =>
      'Peso muerto rumano con mancuernas';

  @override
  String get movementDumbbellShoulderPress => 'Press de hombros con mancuernas';

  @override
  String get movementDumbbellRow => 'Remo con mancuerna a una mano';

  @override
  String get strengthLiftsInfo =>
      'Ingresa una serie de trabajo reciente de los levantamientos que haces: un peso y las repeticiones que logras con buena técnica. Omite los que no haces.';

  @override
  String get errAtLeastOneLift => 'Completa al menos un movimiento';

  @override
  String get errFillBoth => 'Ingresa peso y repeticiones';

  @override
  String estimatedOneRepMax(String value) {
    return '1RM est. $value';
  }

  @override
  String get accessoriesInfo =>
      'Los ejercicios accesorios empezarán con un peso medio-bajo. Luego podrás marcarlos como muy livianos o muy pesados.';

  @override
  String get calibrationTitle => 'Sesión de calibración';

  @override
  String calibrationIntro(int reps) {
    return 'En lugar de adivinar tu fuerza, tu primera sesión es una prueba ligera de cinco movimientos. En cada uno: calienta, elige un peso que se sienta fácil, haz $reps repeticiones lentas y dinos cuántas más podrías haber hecho.';
  }

  @override
  String get calibrationSafety =>
      'Nunca pruebes tu máximo. Detente si algo te duele.';

  @override
  String get calibrationPlan => 'Planificar mi sesión de calibración';

  @override
  String get calibrationRecord => 'Registrar calibración';

  @override
  String get calibrationRecordInfo =>
      'Anota lo que hiciste. Omite un movimiento si no pudiste hacerlo.';

  @override
  String get perDumbbell => 'por mancuerna';

  @override
  String get rirQuestion => '¿Cuántas repeticiones más podrías haber hecho?';

  @override
  String get rirTooClose =>
      'Eso estuvo cerca de tu límite. El plan empezará más liviano.';

  @override
  String get calibrationSaved =>
      'Calibración guardada: tu base de fuerza está lista.';

  @override
  String calibrationDone(String date) {
    return 'Calibrado el $date';
  }

  @override
  String get tpBannerTitle => 'Completa tu perfil de entrenamiento';

  @override
  String get tpBannerText =>
      'Dos minutos de preguntas para que la app te clasifique y prediga tu progreso.';

  @override
  String get start => 'Empezar';

  @override
  String get calibrationBannerTitle => 'Calibración pendiente';

  @override
  String get calibrationBannerText =>
      'Haz la sesión de prueba ligera y luego registra cómo te fue.';

  @override
  String get record => 'Registrar';

  @override
  String get tpNotAnswered => 'Aún sin completar';

  @override
  String get tpSaved => 'Perfil de entrenamiento guardado';

  @override
  String injuryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lesiones',
      one: '1 lesión',
      zero: 'Sin lesiones',
    );
    return '$_temp0';
  }

  @override
  String get navCoach => 'Coach';

  @override
  String get coachToday => 'Hoy';

  @override
  String get coachCalendar => 'Calendario';

  @override
  String get coachProgress => 'Progreso';

  @override
  String get coachPlan => 'Plan';

  @override
  String get coachNeedsProfile =>
      'Responde el cuestionario de entrenamiento para que el coach arme tu plan.';

  @override
  String get coachNoPlanTitle => 'Tu plan personalizado';

  @override
  String get coachNoPlanText =>
      'El coach combina tu horario, sueño, pasos, lesiones, fuerza y objetivo en un plan semanal basado en ciencia, con series, repeticiones y pesos.';

  @override
  String get generatePlan => 'Generar mi plan';

  @override
  String get regeneratePlan => 'Generar un plan nuevo';

  @override
  String get planPreviewTitle => 'Tu nuevo plan';

  @override
  String get usePlan => 'Usar este plan';

  @override
  String get replacePlanTitle => '¿Reemplazar tu plan actual?';

  @override
  String get replacePlanMessage =>
      'Sus rutinas se archivan; se conservan tu historial, calendario y estadísticas.';

  @override
  String get replace => 'Reemplazar';

  @override
  String get planSaved => 'Tu plan está listo. ¡Vamos!';

  @override
  String get yourProfile => 'Tu perfil';

  @override
  String classLabel(String level, String time, String fatigue) {
    return '$level con $time y $fatigue';
  }

  @override
  String get timeLow => 'poco tiempo';

  @override
  String get timeMedium => 'tiempo moderado';

  @override
  String get timeHigh => 'mucho tiempo';

  @override
  String get fatigueLow => 'poco cansancio';

  @override
  String get fatigueMedium => 'cansancio moderado';

  @override
  String get fatigueHigh => 'mucho cansancio';

  @override
  String get splitFullBody => 'Cuerpo completo';

  @override
  String get splitUpperLower => 'Torso / pierna';

  @override
  String get splitPpl => 'Empuje / tirón / pierna';

  @override
  String get splitPplUpperLower => 'Empuje / tirón / pierna + torso / pierna';

  @override
  String daysPerWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días por semana',
      one: '1 día por semana',
    );
    return '$_temp0';
  }

  @override
  String get dayFullBody => 'Cuerpo completo';

  @override
  String get dayUpper => 'Torso';

  @override
  String get dayLower => 'Pierna';

  @override
  String get dayPush => 'Empuje';

  @override
  String get dayPull => 'Tirón';

  @override
  String get dayLegs => 'Piernas';

  @override
  String get bodyweight => 'Peso corporal';

  @override
  String get startLight => 'Empieza liviano';

  @override
  String restSeconds(int seconds) {
    return 'Descanso $seconds s';
  }

  @override
  String cautionArea(String area) {
    return 'Cuidado: $area';
  }

  @override
  String get classifiedByNetwork => 'Red neuronal';

  @override
  String networkConfidence(String percent) {
    return 'Red neuronal · $percent % de confianza';
  }

  @override
  String stepsGoal(String steps) {
    return 'Camina $steps pasos';
  }

  @override
  String get yourWeek => 'Tu semana';

  @override
  String get strengthSessions => 'Sesiones de fuerza';

  @override
  String get cardioSessions => 'Cardio y deportes';

  @override
  String get energyTitle => 'Energía (estimación)';

  @override
  String get maintenanceKcal => 'Mantenimiento';

  @override
  String get targetKcal => 'Ingesta sugerida';

  @override
  String get proteinLabel => 'Proteína';

  @override
  String kcalPerDay(String value) {
    return '$value kcal/día';
  }

  @override
  String gramsPerDay(String value) {
    return '$value g/día';
  }

  @override
  String balanceDeficit(String value) {
    return 'Déficit de $value kcal/día';
  }

  @override
  String balanceSurplus(String value) {
    return 'Superávit de $value kcal/día';
  }

  @override
  String get balanceMaintain => 'Calorías de mantenimiento';

  @override
  String get whyThisPlan => 'Por qué este plan';

  @override
  String get disclaimer =>
      'Son estimaciones para adultos sanos, no consejo médico ni nutricional. Si tienes una condición de salud, consulta a un profesional.';

  @override
  String reasonFrequency(int days) {
    return '$days días de fuerza: cada músculo se entrena unas dos veces por semana, lo que da más músculo que una sola vez.';
  }

  @override
  String get reasonFatigueReduced =>
      'Un día menos de los que tienes disponibles: con poco sueño o jornadas largas, el límite es la recuperación.';

  @override
  String reasonLevelCap(int days) {
    return '$days días es lo adecuado para tu nivel; más sumaría cansancio más rápido que resultados.';
  }

  @override
  String get reasonTime =>
      'Sesiones cortas: los ejercicios más importantes van primero, así no se pierde lo esencial.';

  @override
  String get reasonRepsStrength =>
      'Series pesadas de 4 a 6 repeticiones en los básicos desarrollan fuerza; 8 a 10 en los accesorios.';

  @override
  String get reasonRepsMuscle =>
      '6 a 10 repeticiones en los básicos y 10 a 15 en los accesorios: el músculo crece con un rango amplio de cargas si las series terminan cerca del fallo.';

  @override
  String get reasonRepsFatLoss =>
      '8 a 15 repeticiones con descansos cortos: conservas músculo mientras comes menos y trabajas más por minuto.';

  @override
  String get reasonRepsGeneral =>
      '8 a 15 repeticiones con pesos moderados: seguro, efectivo y fácil de recuperar.';

  @override
  String get reasonStartingWeights =>
      'Los pesos iniciales salen de tus levantamientos, dejando 2 o 3 repeticiones en reserva; los accesorios empiezan en un peso medio-bajo. Márcalos como muy livianos o muy pesados y la próxima sesión se ajusta.';

  @override
  String get reasonCalibration =>
      'Todavía no calibraste: empieza liviano (un peso que podrías levantar 3 veces más) y los pesos que registres serán tu base.';

  @override
  String get reasonProgression =>
      'Doble progresión: cuando llegas al máximo del rango de repeticiones en todas las series, el peso sube un escalón.';

  @override
  String reasonInjuryAvoided(String area) {
    return 'Se reemplazaron o quitaron los ejercicios que cargan: $area.';
  }

  @override
  String reasonInjuryCaution(String area) {
    return 'Lesión leve ($area): esos ejercicios se mantienen, marcados con un aviso. Detente si duele.';
  }

  @override
  String reasonSteps(String current, String target) {
    return 'Pasos: de $current a $target por día. El beneficio se estabiliza alrededor de 8.000 a 10.000 diarios antes de los 60 años y de 6.000 a 8.000 desde los 60.';
  }

  @override
  String reasonCardio(int minutes) {
    return '$minutes min de cardio por semana con las actividades que te gustan; junto con tus pasos suma hacia los 150 a 300 min semanales de actividad que necesita un adulto.';
  }

  @override
  String get reasonEnergy =>
      'Calorías: gasto en reposo (Mifflin–St Jeor) más tus pasos, trabajo y entrenamiento. El pronóstico de peso se recalcula cada semana a medida que cambia tu peso.';

  @override
  String get reasonProtein =>
      'Una proteína de alrededor de 1,6 g por kg al día apoya el músculo que ganas entrenando.';

  @override
  String get quote0 => 'Pequeños pasos cada día suman grandes cambios.';

  @override
  String get quote1 =>
      'No tienes que ser grande para empezar, pero tienes que empezar para ser grande.';

  @override
  String get quote2 => 'El mejor entrenamiento es el que de verdad haces.';

  @override
  String get quote3 => 'La constancia le gana a la intensidad.';

  @override
  String get quote4 =>
      'Tu yo del futuro te está mirando. Hazlo sentir orgulloso.';

  @override
  String get quote5 => 'Una repetición más. Un día más. Un paso más.';

  @override
  String get quote6 => 'Progreso, no perfección.';

  @override
  String get quote7 => 'La fuerza se construye una sesión a la vez.';

  @override
  String get quote8 => 'Descansa cuando lo necesites, pero nunca abandones.';

  @override
  String get quote9 =>
      'Disciplina es elegir lo que más quieres por sobre lo que quieres ahora.';

  @override
  String get quote10 => 'Todo experto fue alguna vez principiante.';

  @override
  String get quote11 => 'Preséntate hoy. Mañana te lo agradecerá.';

  @override
  String get quote12 =>
      'La motivación te pone en marcha; el hábito te mantiene.';

  @override
  String get quote13 => 'Lo más difícil es cruzar la puerta.';

  @override
  String get quote14 => 'Tu única competencia es quien eras ayer.';

  @override
  String get quote15 => 'Un día perdido es una pausa, no el final.';

  @override
  String get quote16 => 'Enamórate del proceso y los resultados llegarán.';

  @override
  String get quote17 => 'Suda ahora, sonríe después.';

  @override
  String get quote18 => 'Eres más fuerte que tus excusas.';

  @override
  String get quote19 => 'Hoy cuenta. Haz que sea un buen día.';

  @override
  String todaySession(String title) {
    return 'Hoy: $title';
  }

  @override
  String get restDay => 'Día de descanso';

  @override
  String get restDayText =>
      'La recuperación es parte del plan. Cumple tus pasos y vuelve más fuerte.';

  @override
  String nextSession(String day, String title) {
    return 'Próxima: $day · $title';
  }

  @override
  String exercisesDone(int done, int total) {
    return '$done de $total hechos';
  }

  @override
  String get markDone => 'Marcar como hecho';

  @override
  String get undo => 'Deshacer';

  @override
  String get setsLabel => 'Series';

  @override
  String get howDidItFeel => '¿Cómo se sintió el peso?';

  @override
  String get feedbackTooLight => 'Muy liviano';

  @override
  String get feedbackOk => 'Bien';

  @override
  String get feedbackTooHeavy => 'Muy pesado';

  @override
  String nextTargetHint(int reps) {
    return 'Llega a $reps repeticiones en cada serie y la próxima vez sube el peso.';
  }

  @override
  String get startLightHint =>
      'Elige un peso que podrías levantar 3 veces más; será tu punto de partida.';

  @override
  String get weightUpBadge => '¡Más peso!';

  @override
  String get cardioBonus => 'Bonus';

  @override
  String get didntGo => 'Hoy no fui';

  @override
  String get didntGoTitle => '¿Marcar hoy como no entrenado?';

  @override
  String get didntGoMessage => 'Se quitará lo que marcaste hoy.';

  @override
  String get missedToday =>
      'Hoy quedó como no entrenado. Pasa: mañana es una nueva oportunidad.';

  @override
  String get iDidTrain => 'Sí entrené';

  @override
  String get openWorkout => 'Registro detallado';

  @override
  String get sessionComplete => '¡Excelente! Sesión completa.';

  @override
  String get legendHappy => 'Todo hecho o más peso';

  @override
  String get legendNeutral => 'En parte';

  @override
  String get legendSad => 'No fue';

  @override
  String get legendBonus => 'Bonus de cardio';

  @override
  String get nothingRecorded => 'Sin registros';

  @override
  String get plannedLabel => 'Planificado';

  @override
  String get previousMonth => 'Mes anterior';

  @override
  String get nextMonth => 'Mes siguiente';

  @override
  String goalTargetWeight(String weight) {
    return 'Objetivo: llegar a $weight';
  }

  @override
  String goalTargetLift(String lift, String weight) {
    return 'Objetivo: $lift en $weight';
  }

  @override
  String goalFitnessWeeks(int count) {
    return 'Objetivo: $count semanas activas';
  }

  @override
  String get etaIfYouKeep => 'Si sigues así, llegarás en';

  @override
  String etaWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $count semanas',
      one: '≈ 1 semana',
    );
    return '$_temp0';
  }

  @override
  String etaDate(String date) {
    return 'hacia el $date';
  }

  @override
  String get etaReached => '¡Objetivo cumplido! Es hora de uno nuevo.';

  @override
  String get etaUnknown =>
      'A este ritmo el objetivo está a más de 3 años. Ayudaría sumar pasos o una sesión más.';

  @override
  String etaRealPace(String pace, int count) {
    return 'Tus pesajes dicen $pace por semana: $count semanas';
  }

  @override
  String etaBasis(String kcal, int percent) {
    return 'Según un balance de $kcal kcal/día y tu constancia de $percent %.';
  }

  @override
  String etaBasisLift(String source, int percent) {
    return 'Según $source y tu constancia de $percent %.';
  }

  @override
  String etaBasisFitness(int done, int total) {
    return '$done de $total semanas cumplidas (2 o más sesiones de fuerza y 3 o más días activos, el mínimo de la OMS).';
  }

  @override
  String get etaNeedWeighIns =>
      'Registra tu peso una vez por semana para comparar el plan con tu ritmo real.';

  @override
  String get consistency => 'Constancia';

  @override
  String get last4Weeks => 'Últimas 4 semanas';

  @override
  String streakLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sesiones seguidas',
      one: '1 sesión seguida',
    );
    return '$_temp0';
  }

  @override
  String thisWeekLabel(int done, int planned) {
    return 'Esta semana: $done de $planned sesiones';
  }

  @override
  String get bodyWeightTitle => 'Peso corporal';

  @override
  String get logWeight => 'Registrar peso';

  @override
  String get logWeightTitle => 'Peso de hoy';

  @override
  String get weightLogged => 'Peso guardado';

  @override
  String get projectionLegend => 'Pronóstico';

  @override
  String get loggedLegend => 'Tus pesajes';

  @override
  String get strengthForecast => 'Pronóstico de fuerza';

  @override
  String inWeeks(int count) {
    return 'En $count semanas';
  }

  @override
  String get fromYourHistory => 'tus series registradas';

  @override
  String get fromTypical => 'el progreso típico de tu nivel';

  @override
  String get weeklyStatus => 'Esta semana';

  @override
  String get statusProgressing => 'Progresando';

  @override
  String get statusStalled => 'Estancado';

  @override
  String get statusOvertraining => 'Riesgo de sobreentrenamiento';

  @override
  String get predictionsNote =>
      'Las predicciones son estimaciones poblacionales con un rango; se acercan más a ti cuanto más registras.';

  @override
  String get noLiftData =>
      'Registra una sesión para ver tu pronóstico de fuerza.';
}
