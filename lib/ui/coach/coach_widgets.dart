import 'package:flutter/material.dart';

import '../../domain/coach/predictions.dart';
import '../../domain/models/training_enums.dart';
import '../core/app_theme.dart';

/// The calendar faces: Material "sentiment" icons, coloured. They look the
/// same on every platform and work offline (emoji fonts may not).
class MoodIcon extends StatelessWidget {
  const MoodIcon(this.outcome, {this.size = 22, super.key});

  final DayOutcome outcome;
  final double size;

  static Color colorOf(DayMood mood, ColorScheme scheme) => switch (mood) {
    DayMood.happy => const Color(0xFF2E9E4F),
    DayMood.neutral => const Color(0xFFE0A100),
    DayMood.sad => scheme.error,
    DayMood.none => scheme.outline,
  };

  static IconData iconOf(DayMood mood) => switch (mood) {
    DayMood.happy => Icons.sentiment_very_satisfied,
    DayMood.neutral => Icons.sentiment_neutral,
    DayMood.sad => Icons.sentiment_very_dissatisfied,
    DayMood.none => Icons.circle_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (outcome.mood == DayMood.none && !outcome.bonus) {
      return SizedBox.square(dimension: size);
    }
    return SizedBox.square(
      dimension: size + 6,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (outcome.mood != DayMood.none)
            Icon(
              iconOf(outcome.mood),
              size: size,
              color: colorOf(outcome.mood, scheme),
            ),
          if (outcome.bonus)
            Positioned(
              right: 0,
              top: -2,
              child: Icon(
                Icons.star_rounded,
                size: size * 0.55,
                color: const Color(0xFFFFB300),
              ),
            ),
        ],
      ),
    );
  }
}

/// A card with an icon and a title, like the sections in Settings.
class CoachCard extends StatelessWidget {
  const CoachCard({
    required this.child,
    this.title,
    this.icon,
    this.trailing,
    this.color,
    super.key,
  });

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: color,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: theme.colorScheme.primary, size: 20),
                    const SizedBox(width: AppTheme.space2),
                  ],
                  Expanded(
                    child: Text(title!, style: theme.textTheme.titleMedium),
                  ),
                  if (trailing != null)
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: trailing,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTheme.space3),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// A small rounded label.
class Pill extends StatelessWidget {
  const Pill(this.text, {this.icon, this.color, this.textColor, super.key});

  final String text;
  final IconData? icon;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = textColor ?? scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.space2 + 2,
        vertical: AppTheme.space1,
      ),
      decoration: BoxDecoration(
        color: color ?? scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// A progress ring with a label in the middle.
class RingProgress extends StatelessWidget {
  const RingProgress({
    required this.value,
    required this.label,
    this.size = 64,
    super.key,
  });

  final double value;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1)),
        duration: AppTheme.slow,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
            Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icons for cardio activities (same as the questionnaire).
IconData activityIcon(ActivityType a) => switch (a) {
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
