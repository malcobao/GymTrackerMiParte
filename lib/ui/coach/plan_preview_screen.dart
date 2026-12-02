import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/coach/plan.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'coach_view_model.dart';
import 'plan_details.dart';

/// Step 3 → 4 made visible: the profile class and the generated plan, with
/// its reasons, before the user accepts it.
class PlanPreviewScreen extends StatefulWidget {
  const PlanPreviewScreen({super.key});

  @override
  State<PlanPreviewScreen> createState() => _PlanPreviewScreenState();
}

class _PlanPreviewScreenState extends State<PlanPreviewScreen> {
  late final CoachViewModel vm = context.read<CoachViewModel>();
  late final Future<GeneratedPlan?> _plan = vm.preview();
  bool _saving = false;

  Future<void> _accept(GeneratedPlan plan) async {
    final l10n = context.l10n;
    if (vm.plan != null) {
      final ok = await confirmAction(
        context,
        title: l10n.replacePlanTitle,
        message: l10n.replacePlanMessage,
        confirmLabel: l10n.replace,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    final spanish = Localizations.localeOf(context).languageCode == 'es';
    final error = await vm.accept(plan, spanish: spanish);
    if (!mounted) return;
    setState(() => _saving = false);
    showMessage(context, error == null ? l10n.planSaved : l10n.error(error));
    if (error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spanish = Localizations.localeOf(context).languageCode == 'es';
    return Scaffold(
      appBar: AppBar(title: Text(l10n.planPreviewTitle)),
      body: FutureBuilder(
        future: _plan,
        builder: (context, snapshot) {
          final plan = snapshot.data;
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (plan == null) {
            return EmptyView(message: l10n.coachNeedsProfile);
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: PlanDetails(
                summary: PlanSummary.fromGenerated(plan, spanish: spanish),
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FutureBuilder(
        future: _plan,
        builder: (context, snapshot) => snapshot.data == null
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.space4,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : () => _accept(snapshot.data!),
                    icon: const Icon(Icons.check),
                    label: Text(l10n.usePlan),
                  ),
                ),
              ),
      ),
    );
  }
}
