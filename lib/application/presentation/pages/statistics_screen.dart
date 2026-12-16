import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/statistics.dart';
import '../theme.dart';
import '../labels.dart';
import '../widgets/charts.dart';
import '../widgets/filters.dart';
import '../widgets/state_views.dart';
import '../widgets/kpi_tile.dart';
import '../../management/lookups_provider.dart';
import '../../management/statistics_providers.dart';

/// Tab 2: parametrisable statistics.
///
/// Global parameters (top bar): period, routine, exercise, muscle group.
/// Per-chart parameters: metric and grouping (progress over time), exercise
/// (1RM), metric (muscle groups), ranking and size (top exercises).
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final records = ref.watch(statisticsRecordsProvider);
    // Re-runs the query (the filters stay as they are).
    Future<void> reload() => ref.refresh(statisticsRecordsProvider.future);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navStatistics),
        actions: [
          IconButton(
            tooltip: l10n.tryAgain,
            icon: const Icon(Icons.refresh),
            onPressed: reload,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: reload,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.space4,
                  AppTheme.space2,
                  AppTheme.space4,
                  AppTheme.space2,
                ),
                child: FilterBar(
                  selection: ref.watch(statisticsFilterProvider),
                  lookups: ref.watch(lookupsProvider).value ?? const Lookups(),
                  onChanged: ref.read(statisticsFilterProvider.notifier).set,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: StateSwitcher(
                value: records,
                onRetry: reload,
                empty: SizedBox(
                  height: 360,
                  child: EmptyView(
                    message: l10n.noData,
                    icon: Icons.insights_outlined,
                  ),
                ),
                loaded: (_) => const _StatsBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(statisticsProvider);
    final params = ref.read(statisticsParamsProvider.notifier);
    final l10n = context.l10n;
    final fmt = context.fmt;
    final summary = vm.summary;
    final series = vm.series;
    final e1rm = vm.oneRepMaxProgress;
    final muscles = vm.byMuscleGroup;
    final weekdays = vm.byWeekday;
    final top = vm.topExercises;
    // Chart values: weights converted to the user's unit, counts as they are.
    double plotted(Metric m, double v) =>
        m == Metric.volume ? fmt.inUnit(v) : v;
    String metricValue(Metric m, double v) => m == Metric.volume
        ? fmt.unitValue(v, decimals: 0)
        : fmt.number(v, decimals: 0);

    final charts = <Widget>[
      // Statistic 1: KPIs.
      LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 900
              ? 4
              : constraints.maxWidth > 560
              ? 3
              : 2;
          final width = (constraints.maxWidth - AppTheme.space4) / columns;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.space2),
            child: Wrap(
              children: [
                KpiTile(
                  width: width,
                  icon: Icons.calendar_month_outlined,
                  label: l10n.trainingDays,
                  value: summary.trainingDays.toDouble(),
                  format: (v) => fmt.number(v, decimals: 0),
                ),
                KpiTile(
                  width: width,
                  icon: Icons.repeat,
                  label: l10n.statsSets,
                  value: summary.totalSets.toDouble(),
                  format: (v) => fmt.number(v, decimals: 0),
                ),
                KpiTile(
                  width: width,
                  icon: Icons.fitness_center,
                  label: l10n.statsReps,
                  value: summary.totalReps.toDouble(),
                  format: (v) => fmt.number(v, decimals: 0),
                ),
                KpiTile(
                  width: width,
                  icon: Icons.scale_outlined,
                  label: l10n.statsVolume,
                  value: summary.totalVolumeKg,
                  format: fmt.volume,
                ),
                KpiTile(
                  width: width,
                  icon: Icons.bar_chart,
                  label: l10n.statsAvgVolume,
                  value: summary.averageVolumePerDayKg,
                  format: fmt.volume,
                ),
                KpiTile(
                  width: width,
                  icon: Icons.stacked_bar_chart,
                  label: l10n.statsAvgSets,
                  value: summary.averageSetsPerDay,
                  format: (v) => fmt.number(v),
                ),
                KpiTile(
                  width: width,
                  icon: Icons.emoji_events_outlined,
                  label: l10n.bestOneRepMax,
                  value: summary.bestOneRepMaxKg,
                  format: fmt.weight,
                  caption: summary.bestOneRepMaxExercise,
                ),
                KpiTile(
                  width: width,
                  icon: Icons.local_fire_department_outlined,
                  label: l10n.statsStreak,
                  value: summary.currentStreakWeeks.toDouble(),
                  format: (v) => l10n.statsWeeks(v.round()),
                ),
              ],
            ),
          );
        },
      ),
      // Statistic 2: progress over time (metric + grouping).
      ChartCard(
        title: l10n.chartOverTime,
        icon: Icons.timeline,
        controls: [
          ChoicePill<Metric>(
            label: l10n.metric,
            value: vm.seriesMetric,
            options: Metric.values,
            optionLabel: l10n.metricLabel,
            onSelected: params.setSeriesMetric,
          ),
          ChoicePill<Grouping>(
            label: l10n.groupBy,
            value: vm.grouping,
            options: Grouping.values,
            optionLabel: l10n.grouping,
            onSelected: params.setGrouping,
          ),
        ],
        child: SimpleBarChart(
          values: [for (final p in series) plotted(vm.seriesMetric, p.value)],
          xLabel: (i) => vm.grouping == Grouping.month
              ? fmt.period(series[i].start, Grouping.month, l10n)
              : fmt.shortDate(series[i].start),
          valueLabel: (v) => metricValue(vm.seriesMetric, v),
        ),
      ),
      // Statistic 3: estimated 1RM of one exercise.
      ChartCard(
        title: l10n.chartOneRepMax,
        icon: Icons.show_chart,
        controls: [
          if (vm.oneRepMaxExerciseId case final id?)
            ChoicePill<int>(
              label: l10n.exercise,
              value: id,
              options: [for (final e in vm.exercisesInData) e.id],
              optionLabel: (id) =>
                  vm.exercisesInData.firstWhere((e) => e.id == id).name,
              onSelected: params.setOneRepMaxExercise,
            ),
        ],
        child: e1rm.isEmpty
            ? Text(l10n.noDataExercise)
            : TrendLineChart(
                values: [
                  for (final d in e1rm) fmt.inUnit(d.estimatedOneRepMaxKg),
                ],
                xLabel: (i) => fmt.shortDate(e1rm[i].date),
                valueLabel: (v) => fmt.unitValue(v, decimals: 0),
              ),
      ),
      // Statistic 4: distribution by muscle group (metric).
      ChartCard(
        title: l10n.chartMuscleGroups,
        icon: Icons.donut_large,
        controls: [
          ChoicePill<Metric>(
            label: l10n.metric,
            value: vm.muscleMetric,
            options: Metric.values,
            optionLabel: l10n.metricLabel,
            onSelected: params.setMuscleMetric,
          ),
        ],
        child: DonutChart(
          labels: [for (final m in muscles) l10n.muscle(m.group)],
          values: [for (final m in muscles) plotted(vm.muscleMetric, m.value)],
          valueLabel: (v) => metricValue(vm.muscleMetric, v),
        ),
      ),
      // Statistic 5: training days per weekday.
      ChartCard(
        title: l10n.chartWeekdays,
        icon: Icons.view_week_outlined,
        child: SimpleBarChart(
          values: [for (final c in weekdays) c.toDouble()],
          xLabel: (i) => fmt.weekdayShort(i + 1),
          valueLabel: (v) => fmt.number(v, decimals: 0),
        ),
      ),
      // Statistic 6: ranking of exercises (criterion + size).
      ChartCard(
        title: l10n.chartTopExercises,
        icon: Icons.leaderboard_outlined,
        controls: [
          ChoicePill<bool>(
            label: l10n.rankBy,
            value: vm.rankByOneRepMax,
            options: const [false, true],
            optionLabel: (b) => b ? l10n.rankOneRepMax : l10n.volume,
            onSelected: params.setRankByOneRepMax,
          ),
          ChoicePill<int>(
            label: l10n.show,
            value: vm.topN,
            options: const [3, 5, 10],
            optionLabel: (n) => l10n.topN(n),
            onSelected: params.setTopN,
          ),
        ],
        child: RankingBars(
          labels: [for (final t in top) t.name],
          values: [for (final t in top) fmt.inUnit(t.value)],
          valueLabel: (v) =>
              fmt.unitValue(v, decimals: vm.rankByOneRepMax ? 1 : 0),
        ),
      ),
    ];

    return Column(
      children: [
        for (final (i, chart) in charts.indexed)
          FadeSlideIn(index: i, child: chart),
        const SizedBox(height: AppTheme.space5),
      ],
    );
  }
}
