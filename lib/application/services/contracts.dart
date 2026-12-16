/// The seams between this part of the app (plan, tracking, predictions) and
/// the goals onboarding + classification built in the other repository.
///
/// The app works end to end with the simple implementations below. To plug
/// in the real ones, implement these interfaces and register them in
/// `application/container.dart` (see docs/INTEGRATION.md).
library;

import '../models/enums.dart';
import '../models/training_enums.dart';
import '../models/training_profile.dart';
import '../models/user_profile.dart';

// ------------------------------------------------------------- step 3: profile

enum Level3 { low, medium, high }

/// The user's profile class, e.g. "beginner with little time and a lot of
/// fatigue". The plan generator only needs these three dimensions.
class UserClassification {
  const UserClassification({
    required this.experience,
    required this.timeAvailability,
    required this.fatigue,
    this.source = 'rules',
    this.confidence,
  });

  final ExperienceLevel experience;
  final Level3 timeAvailability;
  final Level3 fatigue;

  /// Which classifier produced it ("rules", "decision_tree", …).
  final String source;

  /// How sure the classifier is of [fatigue] (0–1), when it can tell (the
  /// neural network gives a probability; the rules cannot). Not stored.
  final double? confidence;

  /// Stable text form, stored with the plan: `beginner|low|high`.
  String get code =>
      '${experience.dbValue}|${timeAvailability.name}|${fatigue.name}';

  static UserClassification fromCode(String code, {String source = 'rules'}) {
    final [level, time, fatigue] = code.split('|');
    return UserClassification(
      experience: ExperienceLevel.fromDb(level),
      timeAvailability: Level3.values.byName(time),
      fatigue: Level3.values.byName(fatigue),
      source: source,
    );
  }
}

/// What a classifier receives: the stored data and its numeric encoding
/// (`UserFeatures`).
class ClassifierInput {
  const ClassifierInput({
    required this.profile,
    required this.training,
    required this.features,
  });

  final UserProfile profile;
  final TrainingProfile training;
  final Map<String, double> features;
}

/// Step 3 (classification). Replace [RuleBasedClassifier] with the trained
/// decision tree.
abstract interface class UserClassifier {
  UserClassification classify(ClassifierInput input);
}

/// Expert rules, used until the decision tree is plugged in. They are also a
/// natural source of labels for the synthetic training data.
///
/// * Time: < 150 min/week is low (the WHO minimum of activity), < 270 medium.
/// * Fatigue points: sleep < 6 h (+2) or < 7 h (+1) [adults need 7 h or more,
///   Watson et al. 2015]; night or rotating shifts (+1); > 55 work hours
///   (+2) or > 45 (+1); physical job (+1); a severe injury (+1).
///   3+ points is high, 1–2 medium.
class RuleBasedClassifier implements UserClassifier {
  const RuleBasedClassifier();

  @override
  UserClassification classify(ClassifierInput input) {
    final f = input.features;
    final minutes = f['minutes_per_week'] ?? 0;
    final days = f['days_per_week'] ?? 0;
    final time = minutes < 150 || days <= 1
        ? Level3.low
        : minutes < 270
        ? Level3.medium
        : Level3.high;

    var points = 0;
    final sleep = f['sleep_hours'];
    if (sleep != null) points += sleep < 6 ? 2 : (sleep < 7 ? 1 : 0);
    if ((f['shift_work'] ?? 0) > 0) points += 1;
    final hours = f['work_hours_per_week'] ?? 0;
    points += hours > 55 ? 2 : (hours > 45 ? 1 : 0);
    if ((f['occupation_activity'] ?? 0) >= 2) points += 1;
    if ((f['injury_max_severity'] ?? 0) >= 3) points += 1;
    final fatigue = points >= 3
        ? Level3.high
        : points >= 1
        ? Level3.medium
        : Level3.low;

    return UserClassification(
      experience: input.profile.experienceLevel,
      timeAvailability: time,
      fatigue: fatigue,
    );
  }
}

// ---------------------------------------------------------------- step 2: goals

/// One goal from the goals onboarding. Targets are optional; without one the
/// app uses a science-based default (see `GoalTargets`).
class UserGoal {
  const UserGoal({
    required this.kind,
    this.targetBodyWeightKg,
    this.targetLift,
    this.targetLiftKg,
  });

  final Goal kind;
  final double? targetBodyWeightKg;
  final Movement? targetLift;

  /// Target estimated 1RM for [targetLift].
  final double? targetLiftKg;
}

/// Step 2 (goals onboarding). The first goal is the primary one.
abstract interface class GoalSource {
  Future<List<UserGoal>> goalsFor(UserProfile profile);
}

/// Until the goals onboarding exists: the single goal stored in `profile`.
class ProfileGoalSource implements GoalSource {
  const ProfileGoalSource();

  @override
  Future<List<UserGoal>> goalsFor(UserProfile profile) async => [
    UserGoal(kind: profile.goal),
  ];
}

// ------------------------------------------------ step 3 extra: weekly status

enum WeeklyStatus { progressing, stalled, overtrainingRisk }

/// One week of tracking, built by this app from the check-ins and logged
/// sets; the input for a weekly-status classifier.
class WeekSummary {
  const WeekSummary({
    required this.weekStart,
    required this.plannedSessions,
    required this.completedSessions,
    required this.skippedSessions,
    required this.volumeKg,
    required this.tooHeavyCount,
    required this.weightIncreases,
  });

  final DateTime weekStart;
  final int plannedSessions;
  final int completedSessions;
  final int skippedSessions;

  /// Sum of weight × reps logged that week.
  final double volumeKg;

  /// "Too heavy" answers that week.
  final int tooHeavyCount;

  /// Exercises done with more weight than the time before.
  final int weightIncreases;
}

/// Optional (step 3 extra): progressing / stalled / overtraining risk. The
/// Progress tab shows it when one is registered.
abstract interface class WeeklyStatusClassifier {
  WeeklyStatus classify(List<WeekSummary> weeksOldestFirst);
}
