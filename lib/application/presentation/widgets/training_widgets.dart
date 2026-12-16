import 'package:flutter/material.dart';

import '../../models/training_enums.dart';
import '../theme.dart';

/// Small building blocks shared by the questionnaire and the calibration
/// screen, so both look like the rest of the app (cards, radii, spacing).

/// A titled card with an icon, like the sections in Settings.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.info,
    this.trailing,
    super.key,
  });

  final String title;
  final IconData icon;
  final String? info;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.space3),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: AppTheme.space2),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                ?trailing,
              ],
            ),
            if (info != null) ...[
              const SizedBox(height: AppTheme.space1),
              Text(
                info!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppTheme.space3),
            child,
          ],
        ),
      ),
    );
  }
}

/// The current value of a slider, shown as a pill next to the title.
class ValuePill extends StatelessWidget {
  const ValuePill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: AppTheme.fast,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space3,
        vertical: AppTheme.space1,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: scheme.onPrimaryContainer,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A large selectable tile (icon, title, optional description) that shows
/// a check and a coloured border when selected.
class SelectTile extends StatelessWidget {
  const SelectTile({
    required this.selected,
    required this.title,
    required this.onTap,
    this.icon,
    this.subtitle,
    super.key,
  });

  final bool selected;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: AppTheme.medium,
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: AppTheme.space2),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.space3),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppTheme.space3),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selected ? scheme.onPrimaryContainer : null,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: selected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedScale(
                  duration: AppTheme.medium,
                  curve: Curves.easeOutBack,
                  scale: selected ? 1 : 0,
                  child: Icon(Icons.check_circle, color: scheme.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A coloured note (information or warning) with an icon.
class NoteBox extends StatelessWidget {
  const NoteBox({
    required this.text,
    this.icon = Icons.info_outline,
    this.warning = false,
    super.key,
  });

  final String text;
  final IconData icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = warning ? scheme.errorContainer : scheme.secondaryContainer;
    final fg = warning ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.all(AppTheme.space3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: AppTheme.space2),
          Expanded(
            child: Text(text, style: TextStyle(color: fg)),
          ),
        ],
      ),
    );
  }
}

/// Icons for the questionnaire's choices.
abstract final class TrainingIcons {
  static IconData schedule(WorkSchedule s) => switch (s) {
    WorkSchedule.day => Icons.wb_sunny_outlined,
    WorkSchedule.night => Icons.nightlight_outlined,
    WorkSchedule.rotating => Icons.sync,
    WorkSchedule.flexible => Icons.schedule,
    WorkSchedule.none => Icons.weekend_outlined,
  };

  static IconData occupation(OccupationActivity o) => switch (o) {
    OccupationActivity.sedentary => Icons.chair_outlined,
    OccupationActivity.standing => Icons.directions_walk,
    OccupationActivity.physical => Icons.construction,
  };

  static IconData activity(ActivityType a) => switch (a) {
    ActivityType.walking => Icons.directions_walk,
    ActivityType.running => Icons.directions_run,
    ActivityType.cycling => Icons.directions_bike,
    ActivityType.swimming => Icons.pool,
    ActivityType.rowing => Icons.rowing,
    ActivityType.elliptical => Icons.fitness_center,
    ActivityType.jumpRope => Icons.sports_gymnastics,
    ActivityType.hiking => Icons.hiking,
    ActivityType.football => Icons.sports_soccer,
    ActivityType.basketball => Icons.sports_basketball,
    ActivityType.volleyball => Icons.sports_volleyball,
    ActivityType.tennis => Icons.sports_tennis,
    ActivityType.martialArts => Icons.sports_martial_arts,
    ActivityType.dancing => Icons.music_note,
    ActivityType.yoga => Icons.self_improvement,
  };
}
