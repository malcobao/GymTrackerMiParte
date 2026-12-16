import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/workout_set.dart';
import '../../domain/progress_calculator.dart';
import '../../domain/statistics.dart';
import '../core/widgets/filters.dart';

// The statistics screen is built from four small providers instead of one
// big view model:
//
//   statisticsFilterProvider  (Notifier)       ─┐
//   databaseRevisionProvider                    ├─► statisticsRecordsProvider
//   clockProvider                              ─┘          (FutureProvider)
//                                                                 │
//   statisticsParamsProvider  (Notifier) ──────────────────────────┤
//                                                                 ▼
//                                              statisticsProvider (Provider)
//
// Changing a filter re-reads the sets from the database; changing a chart
// parameter only recalculates (the [Statistics] functions are pure and fast).

/// The global filters (period, routine, exercise, muscle group).
final statisticsFilterProvider =
    NotifierProvider<StatisticsFilterNotifier, FilterSelection>(
      StatisticsFilterNotifier.new,
    );

class StatisticsFilterNotifier extends Notifier<FilterSelection> {
  @override
  FilterSelection build() => const FilterSelection();

  void set(FilterSelection value) => state = value;
}

/// The joined set records for the current filters.
final statisticsRecordsProvider = FutureProvider<List<SetRecord>>((ref) async {
  ref.watch(databaseRevisionProvider);
  final filter = ref
      .watch(statisticsFilterProvider)
      .toFilter(ref.watch(clockProvider)());
  return (await ref.watch(workoutRepositoryProvider).records(filter)).unwrap();
});

/// Per-chart parameters (an immutable value).
@immutable
class StatisticsParams {
  const StatisticsParams({
    this.seriesMetric = Metric.volume,
    this.grouping = Grouping.week,
    this.muscleMetric = Metric.sets,
    this.rankByOneRepMax = false,
    this.topN = 5,
    this.oneRepMaxExerciseId,
  });

  final Metric seriesMetric;
  final Grouping grouping;
  final Metric muscleMetric;
  final bool rankByOneRepMax;
  final int topN;
  final int? oneRepMaxExerciseId;

  StatisticsParams copyWith({
    Metric? seriesMetric,
    Grouping? grouping,
    Metric? muscleMetric,
    bool? rankByOneRepMax,
    int? topN,
    int? oneRepMaxExerciseId,
  }) => StatisticsParams(
    seriesMetric: seriesMetric ?? this.seriesMetric,
    grouping: grouping ?? this.grouping,
    muscleMetric: muscleMetric ?? this.muscleMetric,
    rankByOneRepMax: rankByOneRepMax ?? this.rankByOneRepMax,
    topN: topN ?? this.topN,
    oneRepMaxExerciseId: oneRepMaxExerciseId ?? this.oneRepMaxExerciseId,
  );
}

final statisticsParamsProvider =
    NotifierProvider<StatisticsParamsNotifier, StatisticsParams>(
      StatisticsParamsNotifier.new,
    );

class StatisticsParamsNotifier extends Notifier<StatisticsParams> {
  @override
  StatisticsParams build() => const StatisticsParams();

  void setSeriesMetric(Metric value) =>
      state = state.copyWith(seriesMetric: value);
  void setGrouping(Grouping value) => state = state.copyWith(grouping: value);
  void setMuscleMetric(Metric value) =>
      state = state.copyWith(muscleMetric: value);
  void setRankByOneRepMax(bool value) =>
      state = state.copyWith(rankByOneRepMax: value);
  void setTopN(int value) => state = state.copyWith(topN: value);
  void setOneRepMaxExercise(int value) =>
      state = state.copyWith(oneRepMaxExerciseId: value);
}

/// Every statistic of the screen for the loaded records and parameters.
final statisticsProvider = Provider<StatisticsView>(
  (ref) => StatisticsView(
    records: ref.watch(statisticsRecordsProvider).value ?? const [],
    params: ref.watch(statisticsParamsProvider),
    today: ref.watch(clockProvider)(),
  ),
);

/// The results (each getter is one statistic of the screen). Pure: it only
/// calculates from its inputs, so it is easy to test.
class StatisticsView {
  const StatisticsView({
    required this.records,
    required this.params,
    required this.today,
  });

  final List<SetRecord> records;
  final StatisticsParams params;
  final DateTime today;

  Metric get seriesMetric => params.seriesMetric;
  Grouping get grouping => params.grouping;
  Metric get muscleMetric => params.muscleMetric;
  bool get rankByOneRepMax => params.rankByOneRepMax;
  int get topN => params.topN;

  StatsSummary get summary => Statistics.summary(records, today: today);

  List<SeriesPoint> get series => Statistics.timeSeries(
    records,
    metric: params.seriesMetric,
    grouping: params.grouping,
  );

  List<({String name, int id})> get exercisesInData {
    final seen = <int, String>{};
    for (final r in records) {
      seen.putIfAbsent(r.exerciseId, () => r.exerciseName);
    }
    return [for (final e in seen.entries) (id: e.key, name: e.value)];
  }

  /// The exercise of the 1RM chart: the chosen one if it has data in the
  /// selection, otherwise the one with most sets.
  int? get oneRepMaxExerciseId {
    final ids = exercisesInData.map((e) => e.id).toSet();
    final chosen = params.oneRepMaxExerciseId;
    if (ids.contains(chosen)) return chosen;
    final top = Statistics.topExercises(records, metric: Metric.sets, limit: 1);
    if (top.isEmpty) return null;
    return records
        .firstWhere((r) => r.exerciseName == top.first.name)
        .exerciseId;
  }

  List<DailyProgress> get oneRepMaxProgress {
    final id = oneRepMaxExerciseId;
    return ProgressCalculator.byDay(records.where((r) => r.exerciseId == id));
  }

  List<({MuscleGroup? group, double value})> get byMuscleGroup =>
      Statistics.byMuscleGroup(records, metric: params.muscleMetric);

  List<int> get byWeekday => Statistics.trainingDaysByWeekday(records);

  List<RankedItem> get topExercises => Statistics.topExercises(
    records,
    byOneRepMax: params.rankByOneRepMax,
    limit: params.topN,
  );
}
