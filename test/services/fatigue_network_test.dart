import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/application/services/fatigue_network.dart';
import 'package:gym_tracker/application/services/fatigue_network_weights.dart';
import 'package:gym_tracker/application/services/user_features.dart';
import 'package:gym_tracker/application/services/contracts.dart';
import 'package:gym_tracker/application/models/training_enums.dart';
import 'package:gym_tracker/application/models/training_profile.dart';

import '../helpers.dart';

TrainingProfile _training({Lifestyle? lifestyle}) => TrainingProfile(
  lifestyle: lifestyle,
  availability: const [AvailableDay(1, 60), AvailableDay(3, 60)],
  injuries: const [],
  activities: const {},
  baselines: const [],
);

ClassifierInput _input(TrainingProfile t) {
  final profile = sampleProfile();
  return ClassifierInput(
    profile: profile,
    training: t,
    features: UserFeatures.of(profile, t, DateTime(2026, 12, 16)),
  );
}

void main() {
  test('Dart gives the same probabilities as Keras', () {
    for (var i = 0; i < fatigueKerasCases.length; i++) {
      final dart = FatigueNetwork.predict(fatigueKerasCases[i]);
      for (var k = 0; k < 3; k++) {
        expect(dart[k], closeTo(fatigueKerasProbabilities[i][k], 1e-4));
      }
    }
  });

  test('softmax adds up to 1 and keeps the order', () {
    final p = FatigueNetwork.softmax([1, 3, 2]);
    expect(p.fold(0.0, (a, b) => a + b), closeTo(1, 1e-12));
    expect(p[1] > p[2] && p[2] > p[0], isTrue);
  });

  test('clear cases match the expert rules', () {
    // 8 h sleep, day shift, 40 h, sedentary, no injury -> low.
    expect(_argmax(FatigueNetwork.predict([8, 0, 40, 0, 0])), 0);
    // 5 h sleep, night shift, 60 h, physical job, severe injury -> high.
    expect(_argmax(FatigueNetwork.predict([5, 1, 60, 2, 3])), 2);
  });

  test('uses the network when there are lifestyle answers', () {
    final c = const NeuralClassifier().classify(
      _input(
        _training(
          lifestyle: const Lifestyle(
            workSchedule: WorkSchedule.day,
            occupationActivity: OccupationActivity.sedentary,
            workHoursPerWeek: 40,
            sleepHours: 8,
            dailySteps: 8000,
          ),
        ),
      ),
    );
    expect(c.source, 'neural_network');
    expect(c.fatigue, Level3.low);
    expect(c.confidence, greaterThan(.5));
  });

  test('falls back to the rules without lifestyle answers', () {
    final c = const NeuralClassifier().classify(_input(_training()));
    expect(c.source, 'rules');
    expect(c.confidence, isNull);
  });

  test('test accuracy recorded by the notebook is high', () {
    expect(fatigueTestAccuracy, greaterThan(.9));
  });
}

int _argmax(List<double> p) {
  var best = 0;
  for (var i = 1; i < p.length; i++) {
    if (p[i] > p[best]) best = i;
  }
  return best;
}
