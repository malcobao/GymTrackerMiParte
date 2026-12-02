import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/training_profile_repository.dart';
import '../../domain/calibration_plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/training_profile.dart';
import '../../domain/progress_calculator.dart';
import '../../domain/validation.dart';
import '../../routing/routes.dart';
import '../../utils/units.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/view_models/session_controller.dart';
import '../core/view_models/training_profile_controller.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'training_profile_view_model.dart';
import 'training_widgets.dart';

/// The training-profile questionnaire: four short steps (your day, your time,
/// experience and health, strength). Shown after onboarding and from
/// Settings; everything is saved together at the end.
class TrainingProfileScreen extends StatefulWidget {
  const TrainingProfileScreen({super.key});

  @override
  State<TrainingProfileScreen> createState() => _TrainingProfileScreenState();
}

class _TrainingProfileScreenState extends State<TrainingProfileScreen> {
  late final vm = TrainingProfileViewModel(
    repository: context.read<TrainingProfileRepository>(),
    session: context.read<SessionController>(),
    controller: context.read<TrainingProfileController>(),
  );

  late final WeightUnit _unit = context.read<SessionController>().unit;
  final _formKey = GlobalKey<FormState>();

  /// Typed lifts (intermediate / advanced), prefilled from saved ones.
  late final Map<
    Movement,
    ({TextEditingController weight, TextEditingController reps})
  >
  _lifts = {
    for (final m in Movement.compounds)
      m: () {
        final saved = vm.saved?.baselineFor(m);
        return (
          weight: TextEditingController(
            text: saved == null
                ? ''
                : _num(Units.fromKg(saved.weightKg, _unit)),
          ),
          reps: TextEditingController(text: saved?.reps.toString() ?? ''),
        );
      }(),
  };

  static String _num(double v) =>
      v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  @override
  void initState() {
    super.initState();
    for (final c in _lifts.values) {
      c.weight.addListener(_refresh);
      c.reps.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    vm.dispose();
    for (final c in _lifts.values) {
      c.weight.dispose();
      c.reps.dispose();
    }
    super.dispose();
  }

  Map<Movement, LiftInput> get _liftInputs => {
    for (final MapEntry(key: m, value: c) in _lifts.entries)
      m: _parse(c.weight.text, c.reps.text),
  };

  LiftInput _parse(String weight, String reps) {
    final w = Validation.parseDecimal(weight);
    final kg = w == null || w < 1 ? null : Units.toKg(w, _unit);
    final r = int.tryParse(reps.trim());
    return (
      weightKg: kg != null && kg <= Validation.maxLiftKg ? kg : null,
      reps: r != null && r >= 1 && r <= Validation.maxBaselineReps ? r : null,
      touched: weight.trim().isNotEmpty || reps.trim().isNotEmpty,
    );
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (!vm.isLast) {
      vm.next(_liftInputs);
      return;
    }
    _formKey.currentState?.validate();
    final l10n = context.l10n;
    final error = await vm.save(_liftInputs);
    if (!mounted || vm.problem != null) return;
    showMessage(context, error == null ? l10n.tpSaved : l10n.error(error));
    if (error == null) _close();
  }

  void _close() => context.canPop() ? context.pop() : context.go(Routes.coach);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => PopScope(
        canPop: vm.isFirst,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) vm.back();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.trainingProfile),
            actions: [
              TextButton(onPressed: _close, child: Text(l10n.later)),
              const SizedBox(width: AppTheme.space2),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _Header(vm: vm),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: AppTheme.medium,
                          switchInCurve: Curves.easeOutCubic,
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0.06, 0),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: ListView(
                            key: ValueKey(vm.step),
                            padding: const EdgeInsets.fromLTRB(
                              AppTheme.space4,
                              AppTheme.space2,
                              AppTheme.space4,
                              AppTheme.space4,
                            ),
                            children: switch (vm.step) {
                              TrainingStep.lifestyle => _lifestyle(context),
                              TrainingStep.availability => _availability(
                                context,
                              ),
                              TrainingStep.health => _health(context),
                              TrainingStep.strength => _strength(context),
                            },
                          ),
                        ),
                      ),
                      _Footer(
                        vm: vm,
                        onNext: _next,
                        problem: switch (vm.problem) {
                          null => null,
                          StepProblem.missingChoice => l10n.errRequired,
                          StepProblem.noDays => l10n.errPickDay,
                          StepProblem.noLifts => l10n.errAtLeastOneLift,
                          StepProblem.incompleteLift => l10n.errFillBoth,
                        },
                        errorColor: theme.colorScheme.error,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- step 1
  List<Widget> _lifestyle(BuildContext context) {
    final l10n = context.l10n;
    final missing = vm.problem == StepProblem.missingChoice;
    return [
      QuestionCard(
        title: l10n.workSchedule,
        icon: Icons.work_outline,
        trailing: missing && vm.schedule == null ? const _Required() : null,
        child: Wrap(
          spacing: AppTheme.space2,
          runSpacing: AppTheme.space2,
          children: [
            for (final s in WorkSchedule.values)
              ChoiceChip(
                avatar: Icon(TrainingIcons.schedule(s), size: 18),
                showCheckmark: false,
                label: Text(l10n.schedule(s)),
                selected: vm.schedule == s,
                onSelected: (_) => vm.update(() => vm.schedule = s),
              ),
          ],
        ),
      ),
      QuestionCard(
        title: l10n.occupationActivity,
        icon: Icons.accessibility_new,
        trailing: missing && vm.occupation == null ? const _Required() : null,
        child: Column(
          children: [
            for (final o in OccupationActivity.values)
              SelectTile(
                icon: TrainingIcons.occupation(o),
                title: l10n.occupation(o),
                selected: vm.occupation == o,
                onTap: () => vm.update(() => vm.occupation = o),
              ),
          ],
        ),
      ),
      QuestionCard(
        title: l10n.workHours,
        icon: Icons.timer_outlined,
        trailing: ValuePill(l10n.hoursPerWeek(vm.workHours)),
        child: Slider(
          value: vm.workHours.toDouble(),
          max: 80,
          divisions: 16,
          label: l10n.hoursPerWeek(vm.workHours),
          onChanged: (v) => vm.update(() => vm.workHours = v.round()),
        ),
      ),
      QuestionCard(
        title: l10n.sleepHours,
        icon: Icons.bedtime_outlined,
        trailing: ValuePill(l10n.hoursValue(context.fmt.number(vm.sleepHours))),
        child: Slider(
          value: vm.sleepHours,
          min: 4,
          max: 12,
          divisions: 16,
          label: l10n.hoursValue(context.fmt.number(vm.sleepHours)),
          onChanged: (v) => vm.update(() => vm.sleepHours = v),
        ),
      ),
      QuestionCard(
        title: l10n.dailySteps,
        icon: Icons.directions_walk,
        info: l10n.dailyStepsHint,
        trailing: ValuePill(
          l10n.stepsValue(context.fmt.number(vm.dailySteps, decimals: 0)),
        ),
        child: Slider(
          value: vm.dailySteps.toDouble(),
          max: 25000,
          divisions: 50,
          label: context.fmt.number(vm.dailySteps, decimals: 0),
          onChanged: (v) => vm.update(() => vm.dailySteps = v.round()),
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------- step 2
  List<Widget> _availability(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final scheme = Theme.of(context).colorScheme;
    return [
      QuestionCard(
        title: l10n.availableDays,
        icon: Icons.calendar_month_outlined,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = ((box.maxWidth - 6 * AppTheme.space2) / 7).clamp(
              36.0,
              56.0,
            );
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var d = 1; d <= 7; d++)
                  _DayBubble(
                    label: fmt.weekdayShort(d),
                    size: size,
                    selected: vm.days.contains(d),
                    onTap: () => vm.toggleDay(d),
                  ),
              ],
            );
          },
        ),
      ),
      QuestionCard(
        title: l10n.sessionLength,
        icon: Icons.hourglass_bottom,
        trailing: ValuePill(l10n.minutesValue(vm.minutes)),
        child: Slider(
          value: vm.minutes.toDouble(),
          min: 20,
          max: 180,
          divisions: 32,
          label: l10n.minutesValue(vm.minutes),
          onChanged: (v) => vm.update(() => vm.minutes = v.round()),
        ),
      ),
      AnimatedSwitcher(
        duration: AppTheme.medium,
        child: vm.days.isEmpty
            ? const SizedBox.shrink()
            : Container(
                key: ValueKey('${vm.days.length}-${vm.minutes}'),
                padding: const EdgeInsets.all(AppTheme.space4),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                ),
                child: Row(
                  children: [
                    Icon(Icons.insights, color: scheme.onPrimaryContainer),
                    const SizedBox(width: AppTheme.space3),
                    Expanded(
                      child: Text(
                        l10n.weeklySummary(
                          vm.days.length,
                          vm.days.length * vm.minutes,
                        ),
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    ];
  }

  // ---------------------------------------------------------------- step 3
  List<Widget> _health(BuildContext context) {
    final l10n = context.l10n;
    return [
      QuestionCard(
        title: l10n.experience,
        icon: Icons.trending_up,
        child: Column(
          children: [
            for (final e in ExperienceLevel.values)
              SelectTile(
                title: l10n.level(e),
                subtitle: l10n.levelInfo(e),
                selected: vm.level == e,
                onTap: () => vm.update(() => vm.level = e),
              ),
          ],
        ),
      ),
      QuestionCard(
        title: l10n.injuries,
        icon: Icons.healing_outlined,
        info: l10n.injuriesInfo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTheme.space2,
              runSpacing: AppTheme.space2,
              children: [
                for (final a in BodyArea.values)
                  FilterChip(
                    label: Text(l10n.area(a)),
                    selected: vm.injuries.containsKey(a),
                    onSelected: (_) => vm.toggleInjury(a),
                  ),
              ],
            ),
            for (final injury in vm.injuries.values)
              FadeSlideIn(
                key: ValueKey(injury.bodyArea),
                child: _InjuryEditor(injury: injury, onChanged: vm.setInjury),
              ),
          ],
        ),
      ),
      QuestionCard(
        title: l10n.activities,
        icon: Icons.sports_handball_outlined,
        info: l10n.activitiesInfo,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final kind in ActivityKind.values) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.space2),
                child: Text(
                  kind == ActivityKind.cardio
                      ? l10n.kindCardio
                      : l10n.kindSport,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Wrap(
                spacing: AppTheme.space2,
                runSpacing: AppTheme.space2,
                children: [
                  for (final a in ActivityType.values.where(
                    (a) => a.kind == kind,
                  ))
                    FilterChip(
                      avatar: Icon(TrainingIcons.activity(a), size: 18),
                      showCheckmark: false,
                      label: Text(l10n.activity(a)),
                      selected: vm.activities.contains(a),
                      onSelected: (_) => vm.toggleActivity(a),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.space3),
            ],
          ],
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------- step 4
  List<Widget> _strength(BuildContext context) {
    final l10n = context.l10n;
    if (vm.level == ExperienceLevel.beginner) {
      return [
        QuestionCard(
          title: l10n.calibrationTitle,
          icon: Icons.tune,
          info: l10n.calibrationIntro(CalibrationPlan.targetReps),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, m) in CalibrationPlan.movements.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  title: Text(l10n.movement(m)),
                ),
              const SizedBox(height: AppTheme.space2),
              NoteBox(
                text: l10n.calibrationSafety,
                icon: Icons.health_and_safety_outlined,
              ),
              const SizedBox(height: AppTheme.space2),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.calibrationPlan),
                value: vm.planCalibration,
                onChanged: (v) => vm.update(() => vm.planCalibration = v),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: AppTheme.space3),
        child: Text(l10n.strengthLiftsInfo),
      ),
      for (final m in Movement.compounds)
        _LiftRow(
          movement: m,
          unit: _unit,
          weight: _lifts[m]!.weight,
          reps: _lifts[m]!.reps,
          parsed: _liftInputs[m]!,
        ),
      NoteBox(text: l10n.accessoriesInfo),
    ];
  }
}

/// Progress bar, step counter, title and explanation of the current step.
class _Header extends StatelessWidget {
  const _Header({required this.vm});

  final TrainingProfileViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final (title, info) = switch (vm.step) {
      TrainingStep.lifestyle => (
        l10n.tpStepLifestyle,
        l10n.tpStepLifestyleInfo,
      ),
      TrainingStep.availability => (
        l10n.tpStepAvailability,
        l10n.tpStepAvailabilityInfo,
      ),
      TrainingStep.health => (l10n.tpStepHealth, l10n.tpStepHealthInfo),
      TrainingStep.strength => (l10n.tpStepStrength, null),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.space4,
        AppTheme.space2,
        AppTheme.space4,
        AppTheme.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: vm.stepNumber / vm.stepCount),
            duration: AppTheme.medium,
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: v, minHeight: 8),
            ),
          ),
          const SizedBox(height: AppTheme.space3),
          Text(
            l10n.stepOf(vm.stepNumber, vm.stepCount),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          AnimatedSwitcher(
            duration: AppTheme.fast,
            // Keep both titles left-aligned while they cross-fade.
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topLeft,
              children: [...previous, ?current],
            ),
            child: Column(
              key: ValueKey(vm.step),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.headlineSmall),
                if (vm.isFirst)
                  Text(l10n.tpIntro, style: theme.textTheme.bodyMedium)
                else if (info != null)
                  Text(info, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.vm,
    required this.onNext,
    required this.problem,
    required this.errorColor,
  });

  final TrainingProfileViewModel vm;
  final VoidCallback onNext;
  final String? problem;
  final Color errorColor;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      elevation: 3,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: AppTheme.fast,
              child: problem == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.space2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: errorColor,
                            size: 18,
                          ),
                          const SizedBox(width: AppTheme.space2),
                          Expanded(
                            child: Text(
                              problem!,
                              style: TextStyle(color: errorColor),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            Row(
              children: [
                if (!vm.isFirst)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 48),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: vm.saving ? null : vm.back,
                    icon: const Icon(Icons.arrow_back),
                    label: Text(l10n.back),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: vm.saving ? null : onNext,
                  icon: vm.saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(vm.isLast ? Icons.check : Icons.arrow_forward),
                  label: Text(vm.isLast ? l10n.finish : l10n.next),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Required extends StatelessWidget {
  const _Required();

  @override
  Widget build(BuildContext context) => Icon(
    Icons.error_outline,
    color: Theme.of(context).colorScheme.error,
    semanticLabel: context.l10n.errRequired,
  );
}

/// A round weekday toggle.
class _DayBubble extends StatelessWidget {
  const _DayBubble({
    required this.label,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppTheme.medium,
          curve: Curves.easeOutBack,
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? scheme.primary
                : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
            ),
          ),
          child: Text(
            label.characters.take(3).toString(),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _InjuryEditor extends StatelessWidget {
  const _InjuryEditor({required this.injury, required this.onChanged});

  final Injury injury;
  final ValueChanged<Injury> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: AppTheme.space3),
      padding: const EdgeInsets.all(AppTheme.space3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.area(injury.bodyArea), style: theme.textTheme.titleSmall),
          const SizedBox(height: AppTheme.space2),
          SegmentedButton<InjurySeverity>(
            showSelectedIcon: false,
            segments: [
              for (final s in InjurySeverity.values)
                ButtonSegment(value: s, label: Text(l10n.severityLabel(s))),
            ],
            selected: {injury.severity},
            onSelectionChanged: (s) => onChanged(
              Injury(
                bodyArea: injury.bodyArea,
                severity: s.first,
                notes: injury.notes,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.space2),
          TextFormField(
            initialValue: injury.notes,
            maxLength: Validation.maxInjuryNotesLength,
            decoration: InputDecoration(
              labelText: l10n.injuryNotes,
              isDense: true,
              counterText: '',
            ),
            onChanged: (v) => onChanged(
              Injury(
                bodyArea: injury.bodyArea,
                severity: injury.severity,
                notes: v,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Weight × reps for one barbell lift, with a live estimated 1RM.
class _LiftRow extends StatelessWidget {
  const _LiftRow({
    required this.movement,
    required this.unit,
    required this.weight,
    required this.reps,
    required this.parsed,
  });

  final Movement movement;
  final WeightUnit unit;
  final TextEditingController weight;
  final TextEditingController reps;
  final LiftInput parsed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final maxInUnit = Units.fromKg(Validation.maxLiftKg, unit).floorToDouble();
    final valid = parsed.weightKg != null && parsed.reps != null;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.space3),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.fitness_center, color: theme.colorScheme.primary),
                const SizedBox(width: AppTheme.space2),
                Expanded(
                  child: Text(
                    l10n.movement(movement),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                AnimatedSwitcher(
                  duration: AppTheme.fast,
                  child: valid
                      ? ValuePill(
                          key: const ValueKey('1rm'),
                          l10n.estimatedOneRepMax(
                            context.fmt.weight(
                              ProgressCalculator.estimatedOneRepMax(
                                parsed.weightKg!,
                                parsed.reps!,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.space3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: weight,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.colWeight,
                      suffixText: unit.dbValue,
                    ),
                    validator: (v) => !parsed.touched
                        ? null
                        : l10n.field(
                            Validation.decimal(v, min: 1, max: maxInUnit),
                          ),
                  ),
                ),
                const SizedBox(width: AppTheme.space2),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: reps,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.colReps),
                    validator: (v) => !parsed.touched
                        ? null
                        : l10n.field(
                            Validation.wholeNumber(
                              v,
                              max: Validation.maxBaselineReps,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
