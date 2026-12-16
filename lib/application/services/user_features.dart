import '../models/enums.dart';
import '../models/training_enums.dart';
import '../models/training_profile.dart';
import '../models/user_profile.dart';

/// Turns the stored user data into numbers, the input of the classification
/// and prediction steps. One place decides how every answer is encoded, so
/// those steps never read the database or the UI.
///
/// Missing values (e.g. a lift the user did not enter) are left out of the
/// map instead of being guessed.
abstract final class UserFeatures {
  static Map<String, double> of(
    UserProfile profile,
    TrainingProfile training,
    DateTime today,
  ) {
    final lifestyle = training.lifestyle;
    final features = <String, double>{
      'age': profile.ageOn(today).toDouble(),
      'sex_male': profile.sex == Sex.male ? 1 : 0,
      'sex_female': profile.sex == Sex.female ? 1 : 0,
      'height_cm': profile.heightCm,
      'weight_kg': profile.bodyWeightKg,
      'bmi': profile.bmi,
      'experience': profile.experienceLevel.index.toDouble(), // 0, 1, 2
      'days_per_week': training.daysPerWeek.toDouble(),
      'minutes_per_week': training.minutesPerWeek.toDouble(),
      'injury_count': training.injuries.length.toDouble(),
      // 0 = none, 1 = mild, 2 = moderate, 3 = severe.
      'injury_max_severity': training.injuries.fold(
        0,
        (max, i) => i.severity.index + 1 > max ? i.severity.index + 1 : max,
      ),
      'cardio_count': training.activities
          .where((a) => a.kind == ActivityKind.cardio)
          .length
          .toDouble(),
      'sport_count': training.activities
          .where((a) => a.kind == ActivityKind.sport)
          .length
          .toDouble(),
    };
    if (training.daysPerWeek > 0) {
      features['session_minutes'] =
          training.minutesPerWeek / training.daysPerWeek;
    }
    if (lifestyle != null) {
      features.addAll({
        'work_hours_per_week': lifestyle.workHoursPerWeek.toDouble(),
        // 0 = sedentary, 1 = standing, 2 = physical.
        'occupation_activity': lifestyle.occupationActivity.index.toDouble(),
        'shift_work':
            const {
              WorkSchedule.night,
              WorkSchedule.rotating,
            }.contains(lifestyle.workSchedule)
            ? 1
            : 0,
        'sleep_hours': lifestyle.sleepHours,
        'daily_steps': lifestyle.dailySteps.toDouble(),
      });
    }
    // Relative strength: estimated 1RM / body weight, per barbell lift.
    for (final b in training.baselines) {
      if (b.movement.kind != MovementKind.compound) continue;
      features['strength_${b.movement.dbValue}'] =
          b.estimatedOneRepMaxKg / profile.bodyWeightKg;
    }
    return features;
  }
}
