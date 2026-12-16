import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/services/user_features.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';

import '../helpers.dart';

void main() {
  final today = DateTime(2026, 12, 1);

  test('encodes the profile and the answers as numbers', () {
    final f = UserFeatures.of(
      sampleProfile(), // 23 years, male, 178 cm, 75.5 kg, beginner
      const TrainingProfile(
        lifestyle: Lifestyle(
          workSchedule: WorkSchedule.rotating,
          occupationActivity: OccupationActivity.physical,
          workHoursPerWeek: 45,
          sleepHours: 6,
          dailySteps: 12000,
        ),
        availability: [AvailableDay(1, 60), AvailableDay(3, 90)],
        injuries: [
          Injury(bodyArea: BodyArea.knee, severity: InjurySeverity.mild),
          Injury(bodyArea: BodyArea.lowerBack, severity: InjurySeverity.severe),
        ],
        activities: {
          ActivityType.running,
          ActivityType.cycling,
          ActivityType.tennis,
        },
        baselines: [
          StrengthBaseline(
            movement: Movement.squat,
            weightKg: 100,
            reps: 5,
            source: BaselineSource.reported,
          ),
          StrengthBaseline(
            movement: Movement.gobletSquat, // calibration: not a ratio feature
            weightKg: 16,
            reps: 10,
            rir: 3,
            source: BaselineSource.calibration,
          ),
        ],
      ),
      today,
    );
    expect(f['age'], 23);
    expect(f['sex_male'], 1);
    expect(f['experience'], 0);
    expect(f['days_per_week'], 2);
    expect(f['minutes_per_week'], 150);
    expect(f['session_minutes'], 75);
    expect(f['shift_work'], 1);
    expect(f['occupation_activity'], 2);
    expect(f['sleep_hours'], 6);
    expect(f['injury_count'], 2);
    expect(f['injury_max_severity'], 3);
    expect(f['cardio_count'], 2);
    expect(f['sport_count'], 1);
    // 100 × (1 + 5/30) / 75.5
    expect(f['strength_squat'], closeTo(1.545, 0.001));
    expect(f.containsKey('strength_goblet_squat'), isFalse);
    expect(f.containsKey('strength_deadlift'), isFalse);
  });

  test('unanswered questions are left out, not guessed', () {
    final f = UserFeatures.of(sampleProfile(), const TrainingProfile(), today);
    expect(f.containsKey('sleep_hours'), isFalse);
    expect(f.containsKey('session_minutes'), isFalse);
    expect(f['days_per_week'], 0);
    expect(f['injury_max_severity'], 0);
  });
}
