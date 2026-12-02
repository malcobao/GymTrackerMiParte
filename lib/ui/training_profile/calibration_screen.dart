import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/training_profile_repository.dart';
import '../../domain/calibration_plan.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/training_enums.dart';
import '../../domain/models/training_profile.dart';
import '../../domain/validation.dart';
import '../../routing/routes.dart';
import '../../utils/result.dart';
import '../../utils/units.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/view_models/session_controller.dart';
import '../core/view_models/training_profile_controller.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'training_widgets.dart';

/// Records a beginner's calibration session: for each dumbbell movement, the
/// weight, the reps and how many more reps were left (RIR).
class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _Entry {
  final weight = TextEditingController();
  final reps = TextEditingController(text: '${CalibrationPlan.targetReps}');
  int? rir;

  bool get touched => weight.text.trim().isNotEmpty || rir != null;

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  late final WeightUnit _unit = context.read<SessionController>().unit;
  final _formKey = GlobalKey<FormState>();
  final _entries = {for (final m in CalibrationPlan.movements) m: _Entry()};
  bool _saving = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    for (final e in _entries.values) {
      e.weight.addListener(_refresh);
    }
  }

  void _refresh() => setState(() => _problem = null);

  @override
  void dispose() {
    for (final e in _entries.values) {
      e.dispose();
    }
    super.dispose();
  }

  CalibrationSet? _parse(Movement m, _Entry e) {
    final w = Validation.parseDecimal(e.weight.text);
    final r = int.tryParse(e.reps.text.trim());
    if (w == null || w <= 0 || r == null || e.rir == null) return null;
    final kg = Units.toKg(w, _unit);
    if (kg > Validation.maxLiftKg || r < 1 || r > Validation.maxBaselineReps) {
      return null;
    }
    return CalibrationSet(movement: m, weightKg: kg, reps: r, rir: e.rir!);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    _formKey.currentState!.validate();
    final touched = _entries.entries.where((e) => e.value.touched).toList();
    final sets = [for (final e in touched) ?_parse(e.key, e.value)];
    if (touched.isEmpty || sets.length != touched.length) {
      setState(
        () => _problem = touched.isEmpty
            ? l10n.errAtLeastOneLift
            : l10n.errFillBoth,
      );
      return;
    }
    final controller = context.read<TrainingProfileController>();
    final session = controller.profile?.calibration;
    if (session == null || !session.isPlanned) return;
    setState(() => _saving = true);
    final result = await context
        .read<TrainingProfileRepository>()
        .completeCalibration(session.id, sets, day: DateTime.now());
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        await controller.load();
        if (!mounted) return;
        showMessage(context, l10n.calibrationSaved);
        context.canPop() ? context.pop() : context.go(Routes.coach);
      case Error(:final error):
        showMessage(context, l10n.error(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final maxInUnit = Units.fromKg(Validation.maxLiftKg, _unit).floorToDouble();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.calibrationRecord)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.space4),
                children: [
                  FadeSlideIn(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.space3),
                      child: Text(l10n.calibrationRecordInfo),
                    ),
                  ),
                  for (final (i, MapEntry(key: m, value: e))
                      in _entries.entries.indexed)
                    FadeSlideIn(
                      index: i + 1,
                      child: QuestionCard(
                        title: l10n.movement(m),
                        icon: Icons.fitness_center,
                        info: m == Movement.gobletSquat
                            ? null
                            : l10n.perDumbbell,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: TextFormField(
                                    controller: e.weight,
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: InputDecoration(
                                      labelText: l10n.colWeight,
                                      suffixText: _unit.dbValue,
                                    ),
                                    validator: (v) => !e.touched
                                        ? null
                                        : l10n.field(
                                            Validation.decimal(
                                              v,
                                              min: 0.5,
                                              max: maxInUnit,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: AppTheme.space2),
                                Expanded(
                                  flex: 2,
                                  child: TextFormField(
                                    controller: e.reps,
                                    autovalidateMode:
                                        AutovalidateMode.onUserInteraction,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: l10n.colReps,
                                    ),
                                    validator: (v) => !e.touched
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
                            const SizedBox(height: AppTheme.space3),
                            Text(
                              l10n.rirQuestion,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: AppTheme.space2),
                            _RirSelector(
                              value: e.rir,
                              onChanged: (r) => setState(() {
                                e.rir = r;
                                _problem = null;
                              }),
                            ),

                            AnimatedSize(
                              duration: AppTheme.fast,
                              child:
                                  (e.rir ?? CalibrationPlan.comfortableRir) < 2
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppTheme.space3,
                                      ),
                                      child: NoteBox(
                                        text: l10n.rirTooClose,
                                        icon: Icons.warning_amber_rounded,
                                        warning: true,
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_problem != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.space3),
                      child: Text(
                        _problem!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.check),
                    label: Text(l10n.save),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reps in reserve, 0 to 5+, as a row of equal-width pills (tap again to
/// clear).
class _RirSelector extends StatelessWidget {
  const _RirSelector({required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var r = 0; r <= Validation.maxRir; r++) ...[
          if (r > 0) const SizedBox(width: AppTheme.space2),
          Expanded(
            child: Semantics(
              button: true,
              selected: value == r,
              child: GestureDetector(
                onTap: () => onChanged(value == r ? null : r),
                child: AnimatedContainer(
                  duration: AppTheme.fast,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: value == r
                        ? scheme.primary
                        : scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    border: Border.all(
                      color: value == r
                          ? scheme.primary
                          : scheme.outlineVariant,
                    ),
                  ),
                  child: Text(
                    r == Validation.maxRir ? '$r+' : '$r',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: value == r
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
