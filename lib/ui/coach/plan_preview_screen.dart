import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/coach/plan.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/widgets/dialogs.dart';
import '../core/widgets/state_views.dart';
import 'coach_providers.dart';
import 'plan_details.dart';

/// The plan the AI proposes (classification → generation), computed when
/// the preview opens and thrown away when it closes (autoDispose). Nothing
/// is saved until the user accepts it.
final planPreviewProvider = FutureProvider.autoDispose<GeneratedPlan?>(
  (ref) => ref.read(coachProvider.notifier).preview(),
);

/// Step 3 → 4 made visible: the profile class and the generated plan, with
/// its reasons, before the user accepts it.
class PlanPreviewScreen extends ConsumerStatefulWidget {
  const PlanPreviewScreen({super.key});

  @override
  ConsumerState<PlanPreviewScreen> createState() => _PlanPreviewScreenState();
}

class _PlanPreviewScreenState extends ConsumerState<PlanPreviewScreen> {
  Future<void> _accept(GeneratedPlan plan) async {
    final l10n = context.l10n;
    if (ref.read(coachStateProvider)?.plan != null) {
      final ok = await confirmAction(
        context,
        title: l10n.replacePlanTitle,
        message: l10n.replacePlanMessage,
        confirmLabel: l10n.replace,
      );
      if (!ok || !mounted) return;
    }
    final spanish = Localizations.localeOf(context).languageCode == 'es';
    final error = await ref
        .read(coachProvider.notifier)
        .accept(plan, spanish: spanish);
    if (!mounted) return;
    showMessage(context, error == null ? l10n.planSaved : l10n.error(error));
    if (error == null) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spanish = Localizations.localeOf(context).languageCode == 'es';
    final preview = ref.watch(planPreviewProvider);
    final plan = preview.value;
    final saving = ref.watch(coachBusyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.planPreviewTitle)),
      body: preview.isLoading
          ? const LoadingView()
          : plan == null
          ? EmptyView(message: l10n.coachNeedsProfile)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: PlanDetails(
                  summary: PlanSummary.fromGenerated(plan, spanish: spanish),
                ),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: plan == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.space4),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: saving ? null : () => _accept(plan),
                  icon: const Icon(Icons.check),
                  label: Text(l10n.usePlan),
                ),
              ),
            ),
    );
  }
}
