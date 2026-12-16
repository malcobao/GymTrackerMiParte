import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../routing/routes.dart';
import '../core/app_theme.dart';
import '../core/labels.dart';
import '../core/widgets/state_views.dart';
import 'calendar_view.dart';
import 'coach_providers.dart';
import 'plan_details.dart';
import 'progress_view.dart';
import 'today_view.dart';

/// Tab 1: the coach. Today's checklist, the calendar of faces, progress
/// predictions and the plan.
class CoachScreen extends ConsumerWidget {
  const CoachScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final coach = ref.watch(coachProvider);
    // While build() runs again the previous state stays (no flicker); a
    // thrown error (e.g. storage) shows the error view.
    final status = switch (coach) {
      AsyncValue(hasValue: true, :final value) => value!.status,
      AsyncValue(hasError: true) => CoachStatus.error,
      _ => CoachStatus.loading,
    };
    final ready = status == CoachStatus.ready;
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.navCoach),
          bottom: ready
              ? TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.center,
                  tabs: [
                    Tab(text: l10n.coachToday),
                    Tab(text: l10n.coachCalendar),
                    Tab(text: l10n.coachProgress),
                    Tab(text: l10n.coachPlan),
                  ],
                )
              : null,
        ),
        body: AnimatedSwitcher(
          duration: AppTheme.medium,
          child: switch (status) {
            CoachStatus.loading => const LoadingView(),
            CoachStatus.error => ErrorView(
              message: l10n.errorStorage,
              onRetry: () => ref.invalidate(coachProvider),
            ),
            CoachStatus.needsTrainingProfile => EmptyView(
              key: const ValueKey('profile'),
              icon: Icons.assignment_ind_outlined,
              message: l10n.coachNeedsProfile,
              actionLabel: l10n.start,
              onAction: () => context.push(Routes.trainingProfile),
            ),
            CoachStatus.needsPlan => const _NoPlan(),
            CoachStatus.ready => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: const TabBarView(
                  children: [
                    TodayView(),
                    CalendarView(),
                    ProgressView(),
                    _PlanTab(),
                  ],
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}

class _NoPlan extends StatelessWidget {
  const _NoPlan();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.space5),
        child: FadeSlideIn(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [scheme.primary, scheme.tertiary],
                    ),
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    size: 44,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(height: AppTheme.space4),
                Text(
                  l10n.coachNoPlanTitle,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.space2),
                Text(
                  l10n.coachNoPlanText,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTheme.space5),
                FilledButton.icon(
                  onPressed: () => context.push(Routes.planPreview),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(l10n.generatePlan),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanTab extends ConsumerWidget {
  const _PlanTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(coachStateProvider)?.plan;
    if (plan == null) return const SizedBox.shrink();
    return PlanDetails(
      summary: PlanSummary.fromStored(plan),
      footer: Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: OutlinedButton.icon(
          onPressed: () => context.push(Routes.planPreview),
          icon: const Icon(Icons.refresh),
          label: Text(context.l10n.regeneratePlan),
        ),
      ),
    );
  }
}
