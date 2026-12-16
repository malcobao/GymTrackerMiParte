import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/coach/contracts.dart';
import '../../domain/coach/predictions.dart';
import '../../domain/models/enums.dart';
import '../../domain/validation.dart';
import '../../utils/units.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/state/session_provider.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'coach_providers.dart';
import 'coach_widgets.dart';

/// Live progress: when the goal is reached at this pace (with the science
/// behind it), consistency, body weight with its forecast, and strength.
class ProgressView extends ConsumerWidget {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final cards = <Widget>[
      if (vm.forecast case final f?) _EtaCard(forecast: f),
      const _ConsistencyCard(),
      if (vm.weekStatus case final s?) _StatusCard(status: s),
      const _WeightCard(),
      const _StrengthCard(),
      Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Text(
          context.l10n.predictionsNote,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.only(top: AppTheme.space2, bottom: 96),
      children: [
        for (final (i, c) in cards.indexed) FadeSlideIn(index: i, child: c),
      ],
    );
  }
}

class _EtaCard extends ConsumerWidget {
  const _EtaCard({required this.forecast});
  final GoalForecast forecast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = scheme.onPrimaryContainer;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final f = forecast;
    final percent = ((vm.adherence ?? 1) * 100).round();
    final title = switch (f.goal) {
      Goal.fatLoss || Goal.muscleGain when f.target != null =>
        l10n.goalTargetWeight(fmt.weight(f.target!)),
      Goal.strength when f.target != null && f.liftName != null =>
        l10n.goalTargetLift(f.liftName!, fmt.weight(f.target!)),
      Goal.generalFitness => l10n.goalFitnessWeeks(GoalTargets.fitnessWeeks),
      _ => l10n.goal(f.goal),
    };
    String? basis;
    if (f.goal == Goal.fatLoss || f.goal == Goal.muscleGain) {
      final e = vm.energyToday;
      if (e != null) {
        final balance = vm.plan!.targetKcal - e.maintenance;
        basis = l10n.etaBasis(
          '${balance >= 0 ? '+' : '−'}${fmt.number(balance.abs(), decimals: 0)}',
          percent,
        );
      }
    } else if (f.goal == Goal.strength && vm.lift != null) {
      basis = l10n.etaBasisLift(
        vm.lift!.fromHistory ? l10n.fromYourHistory : l10n.fromTypical,
        percent,
      );
    } else if (f.goal == Goal.generalFitness) {
      basis = l10n.etaBasisFitness(
        (f.current ?? 0).round(),
        GoalTargets.fitnessWeeks,
      );
    }
    final weeks = f.weeksAtPlan;
    return Card(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              scheme.primaryContainer,
              Color.lerp(
                scheme.primaryContainer,
                scheme.tertiaryContainer,
                .8,
              )!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.flag_rounded, color: fg),
                const SizedBox(width: AppTheme.space2),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(color: fg),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space3),
            if (f.reached)
              Text(
                l10n.etaReached,
                style: theme.textTheme.headlineSmall?.copyWith(color: fg),
              )
            else if (weeks == null)
              Text(l10n.etaUnknown, style: TextStyle(color: fg))
            else ...[
              Text(l10n.etaIfYouKeep, style: TextStyle(color: fg)),
              AnimatedNumber(
                value: weeks.toDouble(),
                format: (v) => l10n.etaWeeks(v.round()),
                style: theme.textTheme.displaySmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                l10n.etaDate(
                  DateFormat.yMMMd(locale)
                      .format(vm.today.add(Duration(days: weeks * 7))),
                ),
                style: theme.textTheme.titleSmall?.copyWith(color: fg),
              ),
            ],
            if (basis != null) ...[
              const SizedBox(height: AppTheme.space3),
              Text(
                basis,
                style: theme.textTheme.bodySmall?.copyWith(color: fg),
              ),
            ],
            if (f.goal == Goal.fatLoss || f.goal == Goal.muscleGain) ...[
              const SizedBox(height: AppTheme.space1),
              Text(
                f.weeksAtRealPace != null && f.realPacePerWeek != null
                    ? l10n.etaRealPace(
                        '${f.realPacePerWeek! >= 0 ? '+' : '−'}'
                        '${fmt.weight(f.realPacePerWeek!.abs(), decimals: 2)}',
                        f.weeksAtRealPace!,
                      )
                    : l10n.etaNeedWeighIns,
                style: theme.textTheme.bodySmall?.copyWith(color: fg),
              ),
            ],
            const SizedBox(height: AppTheme.space2),
            Text(
              f.goal == Goal.strength
                  ? 'ACSM 2009 · Epley 1985'
                  : 'Mifflin et al. 1990 · Hall et al. 2011',
              style: theme.textTheme.labelSmall?.copyWith(
                color: fg.withValues(alpha: .75),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsistencyCard extends ConsumerWidget {
  const _ConsistencyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final a = vm.adherence;
    final week = vm.thisWeek;
    return CoachCard(
      title: l10n.consistency,
      icon: Icons.insights,
      child: Row(
        children: [
          RingProgress(
            value: a ?? 0,
            label: a == null ? '–' : '${(a * 100).round()}%',
            size: 76,
          ),
          const SizedBox(width: AppTheme.space4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.last4Weeks, style: theme.textTheme.labelLarge),
                const SizedBox(height: AppTheme.space1),
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Color(0xFFFF7043),
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Flexible(child: Text(l10n.streakLabel(vm.streak))),
                  ],
                ),
                const SizedBox(height: AppTheme.space1),
                Text(l10n.thisWeekLabel(week.done, week.planned)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.status});
  final WeeklyStatus status;

  @override
  Widget build(BuildContext context) => CoachCard(
    title: context.l10n.weeklyStatus,
    icon: Icons.monitor_heart_outlined,
    child: Text(
      context.l10n.weeklyStatusLabel(status),
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );
}

class _WeightCard extends ConsumerWidget {
  const _WeightCard();

  Future<void> _log(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final unit = ref.read(weightUnitProvider);
    final vm = ref.read(coachProvider.notifier);
    final current = ref.read(profileProvider)?.bodyWeightKg;
    final controller = TextEditingController(
      text: current == null
          ? ''
          : Units.fromKg(
              current,
              unit,
            ).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), ''),
    );
    final formKey = GlobalKey<FormState>();
    final min = Units.fromKg(Validation.minBodyWeightKg, unit).ceilToDouble();
    final max = Units.fromKg(Validation.maxBodyWeightKg, unit).floorToDouble();
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.logWeightTitle),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.bodyWeight,
              suffixText: unit.dbValue,
              prefixIcon: const Icon(Icons.monitor_weight_outlined),
            ),
            validator: (v) =>
                l10n.field(Validation.decimal(v, min: min, max: max)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.of(context).pop(
                Units.toKg(Validation.parseDecimal(controller.text)!, unit),
              );
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || !context.mounted) return;
    final error = await vm.logWeight(value);
    if (context.mounted) {
      showMessage(
        context,
        error == null ? l10n.weightLogged : l10n.error(error),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final scheme = Theme.of(context).colorScheme;
    final today = vm.today;
    final logged = [
      for (final (d, w) in vm.weights)
        if (!d.isBefore(today.subtract(const Duration(days: 56))))
          FlSpot(d.difference(today).inDays.toDouble(), fmt.inUnit(w)),
    ];
    final projection = vm.projection;
    final mid = [
      for (final p in projection)
        FlSpot(p.week * 7.0, fmt.inUnit(p.estimate.value)),
    ];
    final low = [
      for (final p in projection)
        FlSpot(p.week * 7.0, fmt.inUnit(p.estimate.low)),
    ];
    final high = [
      for (final p in projection)
        FlSpot(p.week * 7.0, fmt.inUnit(p.estimate.high)),
    ];
    final ys = [...logged, ...low, ...high].map((s) => s.y);
    final minY = ys.isEmpty ? 0.0 : ys.reduce(math.min);
    final maxY = ys.isEmpty ? 1.0 : ys.reduce(math.max);
    final pad = math.max(1.0, (maxY - minY) * 0.2);
    final minX = logged.isEmpty ? 0.0 : math.min(0.0, logged.first.x);
    return CoachCard(
      title: l10n.bodyWeightTitle,
      icon: Icons.monitor_weight_outlined,
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: LineChart(
              duration: AppTheme.slow,
              LineChartData(
                minX: minX,
                maxX: 84,
                minY: minY - pad,
                maxY: maxY + pad,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: scheme.outlineVariant, strokeWidth: 0.6),
                ),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                  verticalLines: [
                    VerticalLine(
                      x: 0,
                      color: scheme.outline,
                      strokeWidth: 1,
                      dashArray: [4, 4],
                    ),
                  ],
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          fmt.number(v, decimals: 0),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 28,
                      reservedSize: 24,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(
                          fmt.shortDate(today.add(Duration(days: v.round()))),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => scheme.inverseSurface,
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        s.barIndex == 1 || s.barIndex == 2
                            ? null
                            : LineTooltipItem(
                                '${fmt.shortDate(today.add(Duration(days: s.x.round())))}\n'
                                '${fmt.unitValue(s.y)}',
                                TextStyle(color: scheme.onInverseSurface),
                              ),
                    ],
                  ),
                ),
                betweenBarsData: [
                  BetweenBarsData(
                    fromIndex: 1,
                    toIndex: 2,
                    color: scheme.tertiary.withValues(alpha: .15),
                  ),
                ],
                lineBarsData: [
                  LineChartBarData(
                    spots: mid,
                    color: scheme.tertiary,
                    barWidth: 2.5,
                    dashArray: [6, 4],
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: low,
                    color: Colors.transparent,
                    barWidth: 0,
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: high,
                    color: Colors.transparent,
                    barWidth: 0,
                    dotData: const FlDotData(show: false),
                  ),
                  if (logged.isNotEmpty)
                    LineChartBarData(
                      spots: logged,
                      color: scheme.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTheme.space4,
            runSpacing: AppTheme.space1,
            children: [
              _Key(color: scheme.primary, label: l10n.loggedLegend),
              _Key(
                color: scheme.tertiary,
                label: l10n.projectionLegend,
                dashed: true,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space3),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => _log(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.logWeight),
            ),
          ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label, this.dashed = false});
  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 3,
        color: dashed ? color.withValues(alpha: .6) : color,
      ),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class _StrengthCard extends ConsumerWidget {
  const _StrengthCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final lift = vm.lift;
    return CoachCard(
      title: l10n.strengthForecast,
      icon: Icons.trending_up,
      child: lift == null
          ? Text(l10n.noLiftData)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lift.name, style: theme.textTheme.titleSmall),
                Text(
                  l10n.estimatedOneRepMax(fmt.weight(lift.now)),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppTheme.space3),
                Row(
                  children: [
                    for (final MapEntry(key: weeks, value: e)
                        in lift.weeks.entries)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: AppTheme.space2),
                          padding: const EdgeInsets.all(AppTheme.space2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusSmall,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                l10n.inWeeks(weeks),
                                style: theme.textTheme.labelSmall,
                              ),
                              Text(
                                fmt.weight(e.value, decimals: 0),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${fmt.number(e.low, decimals: 0)}–'
                                '${fmt.number(e.high, decimals: 0)}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTheme.space2),
                Text(
                  lift.fromHistory ? l10n.fromYourHistory : l10n.fromTypical,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }
}
