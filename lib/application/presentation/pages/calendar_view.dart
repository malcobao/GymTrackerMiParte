import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../services/predictions.dart';
import '../theme.dart';
import '../labels.dart';
import '../widgets/state_views.dart';
import '../../management/coach_providers.dart';
import '../widgets/coach_widgets.dart';
import '../widgets/plan_details.dart';

/// The month as faces: happy (all done or more weight), neutral (part),
/// sad (didn't go), with a star for cardio.
class CalendarView extends ConsumerWidget {
  const CalendarView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The month, the faces and the logs come from one CoachState, so they
    // always match (the new month shows once its logs are loaded).
    final vm = ref.watch(coachStateProvider)!;
    final months = ref.read(coachMonthProvider.notifier);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final month = vm.month;
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    final counts = {for (final m in DayMood.values) m: 0};
    var stars = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final o = vm.outcomeOn(DateTime(month.year, month.month, d));
      counts[o.mood] = counts[o.mood]! + 1;
      if (o.bonus) stars++;
    }
    final title = DateFormat.yMMMM(locale).format(first);
    return ListView(
      padding: const EdgeInsets.only(top: AppTheme.space2, bottom: 96),
      children: [
        FadeSlideIn(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.space3),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: l10n.previousMonth,
                        onPressed: () => months.showMonth(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: AppTheme.fast,
                          child: Text(
                            title[0].toUpperCase() + title.substring(1),
                            key: ValueKey(title),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.nextMonth,
                        onPressed: () => months.showMonth(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Row(
                    children: [
                      for (var w = 1; w <= 7; w++)
                        Expanded(
                          child: Text(
                            context.fmt
                                .weekdayShort(w)
                                .characters
                                .first
                                .toUpperCase(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.space1),
                  for (var r = 0; r < rows; r++)
                    Row(
                      children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(
                            child: switch (r * 7 + c - leading + 1) {
                              final d when d >= 1 && d <= daysInMonth =>
                                _DayCell(
                                  date: DateTime(month.year, month.month, d),
                                ),
                              _ => const SizedBox(height: 64),
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        FadeSlideIn(
          index: 1,
          child: CoachCard(
            child: Wrap(
              spacing: AppTheme.space4,
              runSpacing: AppTheme.space2,
              children: [
                _Legend(
                  outcome: const DayOutcome(DayMood.happy),
                  label: l10n.legendHappy,
                  count: counts[DayMood.happy]!,
                ),
                _Legend(
                  outcome: const DayOutcome(DayMood.neutral),
                  label: l10n.legendNeutral,
                  count: counts[DayMood.neutral]!,
                ),
                _Legend(
                  outcome: const DayOutcome(DayMood.sad),
                  label: l10n.legendSad,
                  count: counts[DayMood.sad]!,
                ),
                _Legend(
                  outcome: const DayOutcome(DayMood.none, bonus: true),
                  label: l10n.legendBonus,
                  count: stars,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.outcome,
    required this.label,
    required this.count,
  });

  final DayOutcome outcome;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      MoodIcon(outcome, size: 20),
      const SizedBox(width: AppTheme.space1),
      Flexible(child: Text('$label · $count')),
    ],
  );
}

class _DayCell extends ConsumerWidget {
  const _DayCell({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final scheme = Theme.of(context).colorScheme;
    final today = date == vm.today;
    final outcome = vm.outcomeOn(date);
    final future = date.isAfter(vm.today);
    final planned = vm.plannedOn(date);
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      onTap: () => _showDay(context, vm, date),
      child: Container(
        height: 64,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          color: outcome.mood == DayMood.none
              ? null
              : MoodIcon.colorOf(outcome.mood, scheme).withValues(alpha: .12),
          border: today ? Border.all(color: scheme.primary, width: 2) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: today ? FontWeight.w800 : null,
                color: future ? scheme.onSurfaceVariant : null,
              ),
            ),
            const SizedBox(height: 2),
            if (outcome.mood != DayMood.none || outcome.bonus)
              MoodIcon(outcome, size: 22)
            else if (planned && (future || today))
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(top: 8),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 22),
          ],
        ),
      ),
    );
  }

  void _showDay(BuildContext context, CoachState vm, DateTime date) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final log = vm.logOf(date);
    final strength = vm.strengthOn(date);
    final cardio = vm.cardioOn(date);
    final outcome = vm.outcomeOn(date);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        final done = [
          if (strength != null)
            for (final p in strength.exercises)
              if (log.exerciseItem(p.id) case final item?) (p, item),
        ];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.space4,
              0,
              AppTheme.space4,
              AppTheme.space4,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat.MMMMEEEEd(locale).format(date),
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    MoodIcon(outcome, size: 32),
                  ],
                ),
                if (strength != null)
                  Text(
                    '${l10n.plannedLabel}: ${l10n.dayTitle(strength.type!, vm.plan?.variantOf(strength) ?? 0)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: AppTheme.space3),
                if (log.skipped) Text(l10n.legendSad),
                for (final (p, item) in done)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                      item.weightUp ? Icons.trending_up : Icons.check_circle,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(p.exerciseName),
                    subtitle: Text(
                      prescriptionText(
                        context,
                        sets: item.setsDone!,
                        repsMin: item.reps!,
                        repsMax: item.reps!,
                        weightKg: item.weightKg,
                        perDumbbell: p.exercise.perDumbbell,
                      ),
                    ),
                  ),
                if (cardio != null && log.cardioDone(cardio.id))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFFFB300),
                    ),
                    title: Text(
                      '${l10n.activity(cardio.activity!)} · ${cardio.minutes} min',
                    ),
                  ),
                if (done.isEmpty &&
                    !log.skipped &&
                    !(cardio != null && log.cardioDone(cardio.id)))
                  Text(l10n.nothingRecorded),
              ],
            ),
          ),
        );
      },
    );
  }
}
