import 'package:flutter/material.dart';

import '../../domain/coach/contracts.dart';
import '../../domain/coach/plan.dart';
import '../../domain/coach/stored_plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/widgets/state_views.dart';
import 'coach_widgets.dart';

/// One exercise line of the plan, from a generated or a saved plan.
class SummaryExercise {
  const SummaryExercise({
    required this.name,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSeconds,
    required this.perDumbbell,
    this.weightKg,
    this.caution,
  });

  final String name;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSeconds;
  final bool perDumbbell;
  final double? weightKg;
  final BodyArea? caution;
}

class SummaryDay {
  const SummaryDay(this.weekday, this.type, this.variant, this.exercises);
  final int weekday;
  final DayType type;
  final int variant;
  final List<SummaryExercise> exercises;
}

/// What the plan screens show; built the same way from a fresh
/// [GeneratedPlan] (preview) or a [StoredPlan] (the Plan tab).
class PlanSummary {
  const PlanSummary({
    required this.goal,
    required this.classification,
    required this.split,
    required this.strength,
    required this.cardio,
    required this.dailySteps,
    required this.maintenanceKcal,
    required this.targetKcal,
    required this.proteinGrams,
    required this.reasons,
  });

  factory PlanSummary.fromGenerated(GeneratedPlan p, {required bool spanish}) =>
      PlanSummary(
        goal: p.goal,
        classification: p.classification,
        split: p.split,
        strength: [
          for (final d in p.days)
            SummaryDay(d.weekday, d.type, d.variant, [
              for (final e in d.exercises)
                SummaryExercise(
                  name: e.exercise.name(spanish: spanish),
                  sets: e.sets,
                  repsMin: e.repsMin,
                  repsMax: e.repsMax,
                  restSeconds: e.restSeconds,
                  perDumbbell: e.exercise.perDumbbell,
                  weightKg: e.weightKg,
                  caution: e.caution,
                ),
            ]),
        ],
        cardio: [for (final c in p.cardio) (c.weekday, c.activity, c.minutes)],
        dailySteps: p.dailyStepsTarget,
        maintenanceKcal: p.energy.maintenance,
        targetKcal: p.energy.targetIntake,
        proteinGrams: p.energy.proteinGrams.round(),
        reasons: p.reasons,
      );

  factory PlanSummary.fromStored(StoredPlan p) {
    final seen = <DayType, int>{};
    return PlanSummary(
      goal: p.goal,
      classification: p.classification,
      split: p.split,
      strength: [
        for (final d in p.days.where((d) => d.isStrength))
          SummaryDay(
            d.weekday,
            d.type!,
            seen[d.type!] = (seen[d.type!] ?? -1) + 1,
            [
              for (final e in d.exercises)
                SummaryExercise(
                  name: e.exerciseName,
                  sets: e.sets,
                  repsMin: e.repsMin,
                  repsMax: e.repsMax,
                  restSeconds: e.restSeconds,
                  perDumbbell: e.exercise.perDumbbell,
                  weightKg: e.targetWeightKg,
                  caution: e.caution,
                ),
            ],
          ),
      ],
      cardio: [
        for (final d in p.cardioDays) (d.weekday, d.activity!, d.minutes!),
      ],
      dailySteps: p.dailyStepsTarget,
      maintenanceKcal: p.maintenanceKcal,
      targetKcal: p.targetKcal,
      proteinGrams: p.proteinGrams,
      reasons: p.reasons,
    );
  }

  final Goal goal;
  final UserClassification classification;
  final TrainingSplit split;
  final List<SummaryDay> strength;
  final List<(int, ActivityType, int)> cardio;
  final int dailySteps;
  final double maintenanceKcal;
  final double targetKcal;
  final int proteinGrams;
  final List<PlanReason> reasons;
}

/// The whole plan: profile class, week, sessions, energy and the reasons
/// with their sources.
class PlanDetails extends StatelessWidget {
  const PlanDetails({required this.summary, this.footer, super.key});

  final PlanSummary summary;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final cards = <Widget>[
      _Hero(summary: summary),
      _Week(summary: summary),
      for (final d in summary.strength) _DayCard(day: d),
      if (summary.cardio.isNotEmpty) _CardioCard(summary: summary),
      _EnergyCard(summary: summary),
      _ReasonsCard(summary: summary),
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.space4,
          vertical: AppTheme.space2,
        ),
        child: Text(
          context.l10n.disclaimer,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
      ?footer,
    ];
    return ListView(
      padding: const EdgeInsets.only(top: AppTheme.space2, bottom: 96),
      children: [
        for (final (i, c) in cards.indexed) FadeSlideIn(index: i, child: c),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.summary});
  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = scheme.onPrimaryContainer;
    return Card(
      color: scheme.primaryContainer,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              scheme.primaryContainer,
              Color.lerp(
                scheme.primaryContainer,
                scheme.tertiaryContainer,
                .7,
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
                Icon(Icons.psychology_alt_outlined, color: fg),
                const SizedBox(width: AppTheme.space2),
                Text(
                  l10n.yourProfile,
                  style: theme.textTheme.labelLarge?.copyWith(color: fg),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space2),
            Text(
              l10n.classification(summary.classification),
              style: theme.textTheme.titleLarge?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.space3),
            Wrap(
              spacing: AppTheme.space2,
              runSpacing: AppTheme.space2,
              children: [
                Pill(l10n.goal(summary.goal), icon: Icons.flag_outlined),
                Pill(
                  '${l10n.daysPerWeek(summary.strength.length)} · '
                  '${l10n.split(summary.split)}',
                  icon: Icons.fitness_center,
                ),
                Pill(
                  l10n.stepsGoal(
                    context.fmt.number(summary.dailySteps, decimals: 0),
                  ),
                  icon: Icons.directions_walk,
                ),
                if (summary.classification.source == 'neural_network')
                  Pill(switch (summary.classification.confidence) {
                    final c? => l10n.networkConfidence(
                      context.fmt.number(c * 100, decimals: 0),
                    ),
                    null => l10n.classifiedByNetwork,
                  }, icon: Icons.hub_outlined),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Week extends StatelessWidget {
  const _Week({required this.summary});
  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strength = {for (final d in summary.strength) d.weekday};
    final cardio = {for (final c in summary.cardio) c.$1};
    return CoachCard(
      title: context.l10n.yourWeek,
      icon: Icons.view_week_outlined,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var d = 1; d <= 7; d++)
            Column(
              children: [
                Text(
                  context.fmt.weekdayShort(d).characters.take(3).toString(),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: AppTheme.space1),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: strength.contains(d)
                        ? scheme.primary
                        : scheme.surfaceContainerHighest.withValues(alpha: .6),
                    border: cardio.contains(d)
                        ? Border.all(color: scheme.tertiary, width: 2)
                        : null,
                  ),
                  child: Icon(
                    strength.contains(d)
                        ? Icons.fitness_center
                        : cardio.contains(d)
                        ? Icons.directions_run
                        : Icons.bedtime_outlined,
                    size: 18,
                    color: strength.contains(d)
                        ? scheme.onPrimary
                        : cardio.contains(d)
                        ? scheme.tertiary
                        : scheme.outline,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// "3 × 8–12 · 40 kg" (or bodyweight / start light).
String prescriptionText(
  BuildContext context, {
  required int sets,
  required int repsMin,
  required int repsMax,
  required double? weightKg,
  required bool perDumbbell,
}) {
  final l10n = context.l10n;
  final reps = repsMin == repsMax ? '$repsMin' : '$repsMin–$repsMax';
  final weight = switch (weightKg) {
    null => l10n.startLight,
    0 => l10n.bodyweight,
    final w =>
      perDumbbell ? '${context.fmt.weight(w)} ×2' : context.fmt.weight(w),
  };
  return '$sets × $reps · $weight';
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});
  final SummaryDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return CoachCard(
      title:
          '${context.fmt.weekdayShort(day.weekday)} · '
          '${l10n.dayTitle(day.type, day.variant)}',
      icon: Icons.fitness_center,
      child: Column(
        children: [
          for (final (i, e) in day.exercises.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTheme.space1),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: theme.textTheme.bodyLarge),
                        Text(
                          '${prescriptionText(context, sets: e.sets, repsMin: e.repsMin, repsMax: e.repsMax, weightKg: e.weightKg, perDumbbell: e.perDumbbell)} · '
                          '${l10n.restSeconds(e.restSeconds)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (e.caution != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Pill(
                              l10n.cautionArea(l10n.area(e.caution!)),
                              icon: Icons.healing_outlined,
                              color: theme.colorScheme.errorContainer,
                              textColor: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CardioCard extends StatelessWidget {
  const _CardioCard({required this.summary});
  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return CoachCard(
      title: l10n.cardioSessions,
      icon: Icons.directions_run,
      child: Column(
        children: [
          for (final (day, activity, minutes) in summary.cardio)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(activityIcon(activity)),
              title: Text('${l10n.activity(activity)} · $minutes min'),
              subtitle: Text(context.fmt.weekdayShort(day)),
            ),
        ],
      ),
    );
  }
}

class _EnergyCard extends StatelessWidget {
  const _EnergyCard({required this.summary});
  final PlanSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final balance = summary.targetKcal - summary.maintenanceKcal;
    String kcal(double v) => l10n.kcalPerDay(fmt.number(v, decimals: 0));
    Widget tile(String label, String value, IconData icon) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.labelSmall),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return CoachCard(
      title: l10n.energyTitle,
      icon: Icons.local_fire_department_outlined,
      trailing: Pill(
        balance.abs() < 25
            ? l10n.balanceMaintain
            : balance < 0
            ? l10n.balanceDeficit(fmt.number(-balance, decimals: 0))
            : l10n.balanceSurplus(fmt.number(balance, decimals: 0)),
      ),
      child: Row(
        children: [
          tile(l10n.maintenanceKcal, kcal(summary.maintenanceKcal), Icons.bolt),
          tile(l10n.targetKcal, kcal(summary.targetKcal), Icons.restaurant),
          tile(
            l10n.proteinLabel,
            l10n.gramsPerDay('${summary.proteinGrams}'),
            Icons.egg_alt_outlined,
          ),
        ],
      ),
    );
  }
}

class _ReasonsCard extends StatelessWidget {
  const _ReasonsCard({required this.summary});
  final PlanSummary summary;

  static IconData _icon(ReasonCode c) => switch (c) {
    ReasonCode.frequency => Icons.calendar_month_outlined,
    ReasonCode.fatigueReduced => Icons.bedtime_outlined,
    ReasonCode.levelCap => Icons.trending_up,
    ReasonCode.timeShortSessions => Icons.timer_outlined,
    ReasonCode.repsForGoal => Icons.repeat,
    ReasonCode.progression => Icons.stairs_outlined,
    ReasonCode.startingWeights => Icons.scale_outlined,
    ReasonCode.calibrationPending => Icons.tune,
    ReasonCode.injuryAvoided || ReasonCode.injuryCaution => Icons.healing,
    ReasonCode.steps => Icons.directions_walk,
    ReasonCode.cardio => Icons.favorite_outline,
    ReasonCode.energy => Icons.local_fire_department_outlined,
    ReasonCode.protein => Icons.egg_alt_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return CoachCard(
      title: l10n.whyThisPlan,
      icon: Icons.science_outlined,
      child: Column(
        children: [
          for (final r in summary.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.space3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    _icon(r.code),
                    size: 20,
                    color: theme.colorScheme.tertiary,
                  ),
                  const SizedBox(width: AppTheme.space3),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final (text, source) = l10n.reason(
                          r,
                          (n) => context.fmt.number(n, decimals: 0),
                        );
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(text),
                            if (source != null)
                              Text(
                                source,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
