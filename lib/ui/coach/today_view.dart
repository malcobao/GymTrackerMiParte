import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../domain/coach/predictions.dart';
import '../../domain/coach/stored_plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/validation.dart';
import '../../routing/routes.dart';
import '../../utils/units.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/state/session_provider.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'coach_providers.dart';
import 'coach_widgets.dart';
import 'plan_details.dart';

/// Today's checklist: a motivational phrase, each exercise (with what was
/// lifted and how it felt), cardio, steps, and "I didn't go".
class TodayView extends ConsumerWidget {
  const TodayView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(coachStateProvider)!;
    final actions = ref.read(coachProvider.notifier);
    final l10n = context.l10n;
    final today = vm.today;
    final log = vm.todayLog;
    final strength = vm.strengthOn(today);
    final cardio = vm.cardioOn(today);
    final plan = vm.plan!;
    final outcome = vm.outcomeOn(today);
    final cards = <Widget>[
      _QuoteCard(index: vm.quoteIndex, today: today, outcome: outcome),
      if (vm.training?.calibrationPending ?? false) const _CalibrationCard(),
      if (log.skipped)
        _MissedCard(onUndo: () => _run(context, actions.setSkipped(false)))
      else if (strength != null)
        _SessionCard(day: strength, log: log)
      else
        _RestCard(next: vm.nextSession),
      if (cardio != null && !log.skipped)
        _CheckTile(
          icon: activityIcon(cardio.activity!),
          title: '${l10n.activity(cardio.activity!)} · ${cardio.minutes} min',
          done: log.cardioDone(cardio.id),
          badge: l10n.cardioBonus,
          onChanged: (v) => _run(context, actions.setCardio(cardio, v)),
        ),
      if (!log.skipped)
        _CheckTile(
          icon: Icons.directions_walk,
          title: l10n.stepsGoal(
            context.fmt.number(plan.dailyStepsTarget, decimals: 0),
          ),
          done: log.stepsDone,
          onChanged: (v) => _run(context, actions.setSteps(v)),
        ),
      if (strength != null && !log.skipped)
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => _skip(context, actions, log),
            icon: const Icon(Icons.sentiment_dissatisfied_outlined),
            label: Text(l10n.didntGo),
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

  static Future<void> _run(BuildContext context, Future<Exception?> f) async {
    final error = await f;
    if (context.mounted && error != null) {
      showMessage(context, context.l10n.error(error));
    }
  }

  Future<void> _skip(
    BuildContext context,
    CoachNotifier actions,
    DayLog log,
  ) async {
    final l10n = context.l10n;
    if (log.items.isNotEmpty || log.stepsDone) {
      final ok = await confirmAction(
        context,
        title: l10n.didntGoTitle,
        message: l10n.didntGoMessage,
        confirmLabel: l10n.didntGo,
        destructive: true,
      );
      if (!ok || !context.mounted) return;
    }
    await _run(context, actions.setSkipped(true));
  }
}

class _QuoteCard extends StatelessWidget {
  const _QuoteCard({
    required this.index,
    required this.today,
    required this.outcome,
  });

  final int index;
  final DateTime today;
  final DayOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.MMMMEEEEd(locale).format(today);
    return Card(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              scheme.primary,
              Color.lerp(scheme.primary, scheme.tertiary, .8)!,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date[0].toUpperCase() + date.substring(1),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: .85),
                    ),
                  ),
                  const SizedBox(height: AppTheme.space2),
                  Icon(
                    Icons.format_quote_rounded,
                    color: scheme.onPrimary.withValues(alpha: .7),
                  ),
                  Text(
                    context.l10n.quote(index),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            if (outcome.mood != DayMood.none || outcome.bonus)
              Container(
                padding: const EdgeInsets.all(AppTheme.space1),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                ),
                child: MoodIcon(outcome, size: 30),
              ),
          ],
        ),
      ),
    );
  }
}

class _CalibrationCard extends StatelessWidget {
  const _CalibrationCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.tertiaryContainer,
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppTheme.space3),
        leading: CircleAvatar(
          backgroundColor: scheme.tertiary,
          foregroundColor: scheme.onTertiary,
          child: const Icon(Icons.tune),
        ),
        title: Text(l10n.calibrationBannerTitle),
        subtitle: Text(l10n.calibrationBannerText),
        trailing: FilledButton(
          onPressed: () => context.push(Routes.calibration),
          child: Text(l10n.record),
        ),
      ),
    );
  }
}

class _MissedCard extends StatelessWidget {
  const _MissedCard({required this.onUndo});
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return CoachCard(
      child: Column(
        children: [
          const MoodIcon(DayOutcome(DayMood.sad), size: 48),
          const SizedBox(height: AppTheme.space2),
          Text(l10n.missedToday, textAlign: TextAlign.center),
          const SizedBox(height: AppTheme.space2),
          OutlinedButton(onPressed: onUndo, child: Text(l10n.iDidTrain)),
        ],
      ),
    );
  }
}

class _RestCard extends ConsumerWidget {
  const _RestCard({required this.next});
  final (DateTime, StoredDay)? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return CoachCard(
      title: l10n.restDay,
      icon: Icons.bedtime_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.restDayText),
          if (next case (final date, final day)) ...[
            const SizedBox(height: AppTheme.space2),
            Text(
              l10n.nextSession(
                context.fmt.weekdayShort(date.weekday),
                l10n.dayTitle(
                  day.type!,
                  ref.watch(coachStateProvider)!.plan!.variantOf(day),
                ),
              ),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SessionCard extends ConsumerWidget {
  const _SessionCard({required this.day, required this.log});

  final StoredDay day;
  final DayLog log;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final total = day.exercises.length;
    final done = day.exercises
        .where((p) => log.exerciseItem(p.id) != null)
        .length;
    final title = l10n.dayTitle(
      day.type!,
      ref.watch(coachStateProvider)!.plan!.variantOf(day),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.space3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.todaySession(title),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          l10n.exercisesDone(done, total),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (day.routineId != null)
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () =>
                                context.push(Routes.workout(day.routineId!)),
                            icon: const Icon(Icons.edit_note, size: 18),
                            label: Text(l10n.openWorkout),
                          ),
                      ],
                    ),
                  ),
                  RingProgress(
                    value: total == 0 ? 0 : done / total,
                    label: '$done/$total',
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: AppTheme.medium,
              child: done == total && total > 0
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.space4,
                        AppTheme.space2,
                        AppTheme.space4,
                        0,
                      ),
                      child: Row(
                        children: [
                          const MoodIcon(DayOutcome(DayMood.happy), size: 24),
                          const SizedBox(width: AppTheme.space2),
                          Expanded(child: Text(l10n.sessionComplete)),
                        ],
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
            const SizedBox(height: AppTheme.space2),
            for (final p in day.exercises)
              _ExerciseTile(prescription: p, item: log.exerciseItem(p.id)),
          ],
        ),
      ),
    );
  }
}

class _ExerciseTile extends ConsumerWidget {
  const _ExerciseTile({required this.prescription, required this.item});

  final StoredPrescription prescription;
  final ItemLog? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final p = prescription;
    final done = item != null;
    final vm = ref.read(coachProvider.notifier);
    final subtitle = done
        ? prescriptionText(
            context,
            sets: item!.setsDone!,
            repsMin: item!.reps!,
            repsMax: item!.reps!,
            weightKg: item!.weightKg,
            perDumbbell: p.exercise.perDumbbell,
          )
        : prescriptionText(
            context,
            sets: p.sets,
            repsMin: p.repsMin,
            repsMax: p.repsMax,
            weightKg: p.targetWeightKg,
            perDumbbell: p.exercise.perDumbbell,
          );
    return InkWell(
      onTap: () => showExerciseSheet(context, p, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.space4,
          vertical: AppTheme.space2,
        ),
        child: Row(
          children: [
            Semantics(
              button: true,
              checked: done,
              label: p.exerciseName,
              child: GestureDetector(
                onTap: () async {
                  if (done) {
                    await TodayView._run(context, vm.undo(p));
                  } else if (p.targetWeightKg == null) {
                    await showExerciseSheet(context, p, item);
                  } else {
                    await TodayView._run(
                      context,
                      vm.complete(
                        p,
                        weightKg: p.targetWeightKg!,
                        reps: p.repsMin,
                        sets: p.sets,
                      ),
                    );
                  }
                },
                child: AnimatedContainer(
                  duration: AppTheme.medium,
                  curve: Curves.easeOutBack,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? scheme.primary : Colors.transparent,
                    border: Border.all(
                      color: done ? scheme.primary : scheme.outline,
                      width: 2,
                    ),
                  ),
                  child: AnimatedScale(
                    duration: AppTheme.medium,
                    curve: Curves.easeOutBack,
                    scale: done ? 1 : 0,
                    child: Icon(Icons.check, size: 20, color: scheme.onPrimary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.exerciseName,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                      color: done ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if ((item?.weightUp ?? false) ||
                      item?.feedback != null ||
                      p.caution != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: AppTheme.space1,
                        runSpacing: AppTheme.space1,
                        children: [
                          if (item?.weightUp ?? false)
                            Pill(
                              l10n.weightUpBadge,
                              icon: Icons.trending_up,
                              color: const Color(0xFFDDF5E3),
                              textColor: const Color(0xFF1B6B33),
                            ),
                          if (item?.feedback case final f?)
                            Pill(l10n.feedbackLabel(f)),
                          if (p.caution != null)
                            Pill(
                              l10n.cautionArea(l10n.area(p.caution!)),
                              icon: Icons.healing_outlined,
                              color: scheme.errorContainer,
                              textColor: scheme.onErrorContainer,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: scheme.outline),
          ],
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile({
    required this.icon,
    required this.title,
    required this.done,
    required this.onChanged,
    this.badge,
  });

  final IconData icon;
  final String title;
  final bool done;
  final String? badge;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: CheckboxListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTheme.space4,
          vertical: AppTheme.space1,
        ),
        secondary: CircleAvatar(
          backgroundColor: done ? scheme.primary : scheme.secondaryContainer,
          foregroundColor: done
              ? scheme.onPrimary
              : scheme.onSecondaryContainer,
          child: Icon(icon),
        ),
        title: Text(title),
        subtitle: badge != null && done
            ? const Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.star_rounded, color: Color(0xFFFFB300)),
              )
            : null,
        value: done,
        onChanged: (v) => onChanged(v ?? false),
      ),
    );
  }
}

/// Weight, reps and sets of one exercise, and how the weight felt.
Future<void> showExerciseSheet(
  BuildContext context,
  StoredPrescription p,
  ItemLog? item,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  // No need to pass the coach down: the sheet is inside the same
  // ProviderScope, so it reaches every provider by itself.
  builder: (_) => _ExerciseSheet(prescription: p, item: item),
);

class _ExerciseSheet extends ConsumerStatefulWidget {
  const _ExerciseSheet({required this.prescription, required this.item});

  final StoredPrescription prescription;
  final ItemLog? item;

  @override
  ConsumerState<_ExerciseSheet> createState() => _ExerciseSheetState();
}

class _ExerciseSheetState extends ConsumerState<_ExerciseSheet> {
  late final WeightUnit _unit = ref.read(weightUnitProvider);
  late final p = widget.prescription;
  late final _weight = TextEditingController(
    text: switch (widget.item?.weightKg ?? p.targetWeightKg) {
      null => '',
      final kg => _num(Units.fromKg(kg, _unit)),
    },
  );
  late int _reps = widget.item?.reps ?? p.repsMin;
  late int _sets = widget.item?.setsDone ?? p.sets;
  late LoadFeedback? _feedback = widget.item?.feedback;
  final _formKey = GlobalKey<FormState>();

  static String _num(double v) =>
      v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final bodyweight = p.exercise.isBodyweight;
    if (!bodyweight && !_formKey.currentState!.validate()) return;
    final kg = bodyweight
        ? 0.0
        : Units.toKg(Validation.parseDecimal(_weight.text)!, _unit);
    final error = await ref
        .read(coachProvider.notifier)
        .complete(
          p,
          weightKg: kg,
          reps: _reps,
          sets: _sets,
          feedback: _feedback,
        );
    if (!mounted) return;
    if (error != null) {
      showMessage(context, context.l10n.error(error));
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _undo() async {
    await ref.read(coachProvider.notifier).undo(p);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saving = ref.watch(coachBusyProvider);
    final theme = Theme.of(context);
    final maxWeight = Units.fromKg(Validation.maxLiftKg, _unit).floorToDouble();
    Widget stepper(
      String label,
      int value,
      int min,
      int max,
      ValueChanged<int> set,
    ) => Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: value > min
                    ? () => setState(() => set(value - 1))
                    : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              IconButton.filledTonal(
                onPressed: value < max
                    ? () => setState(() => set(value + 1))
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTheme.space4,
        0,
        AppTheme.space4,
        AppTheme.space4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(p.exerciseName, style: theme.textTheme.titleLarge),
            Text(
              prescriptionText(
                context,
                sets: p.sets,
                repsMin: p.repsMin,
                repsMax: p.repsMax,
                weightKg: p.targetWeightKg,
                perDumbbell: p.exercise.perDumbbell,
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            if (!p.exercise.isBodyweight) ...[
              TextFormField(
                controller: _weight,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.colWeight,
                  suffixText: p.exercise.perDumbbell
                      ? '${_unit.dbValue} · ${l10n.perDumbbell}'
                      : _unit.dbValue,
                  prefixIcon: const Icon(Icons.fitness_center),
                ),
                validator: (v) =>
                    l10n.field(Validation.decimal(v, min: 0.5, max: maxWeight)),
              ),
              const SizedBox(height: AppTheme.space4),
            ],
            Row(
              children: [
                stepper(l10n.setsLabel, _sets, 1, 10, (v) => _sets = v),
                stepper(l10n.colReps, _reps, 1, 50, (v) => _reps = v),
              ],
            ),
            const SizedBox(height: AppTheme.space4),
            if (!p.exercise.isBodyweight) ...[
              Text(l10n.howDidItFeel, style: theme.textTheme.labelLarge),
              const SizedBox(height: AppTheme.space2),
              SegmentedButton<LoadFeedback>(
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                segments: [
                  for (final f in LoadFeedback.values)
                    ButtonSegment(value: f, label: Text(l10n.feedbackLabel(f))),
                ],
                selected: {?_feedback},
                onSelectionChanged: (s) =>
                    setState(() => _feedback = s.isEmpty ? null : s.first),
              ),
              const SizedBox(height: AppTheme.space3),
            ],
            Text(
              p.targetWeightKg == null
                  ? l10n.startLightHint
                  : l10n.nextTargetHint(p.repsMax),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.markDone),
            ),
            if (widget.item != null) ...[
              const SizedBox(height: AppTheme.space2),
              OutlinedButton.icon(
                onPressed: saving ? null : _undo,
                icon: const Icon(Icons.undo),
                label: Text(l10n.undo),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
