import 'dart:math' as math;

import '../coach/contracts.dart';
import 'fatigue_network_weights.dart';

/// A small neural network, trained in Keras, that classifies the user's
/// fatigue (low / medium / high). Same idea as the AND/OR neuron and the
/// MNIST network seen in class: `Dense(16, relu)` → `Dense(3, softmax)`.
///
/// The weights come from `tool/neural_classifier/entrenar_red_cansancio.ipynb`
/// (exported to `fatigue_network_weights.dart`), so inference runs in plain
/// Dart on every platform, web included, without a TFLite plugin.
///
/// Inputs, in this order: sleep hours, shift work (0/1), work hours per week,
/// occupation activity (0 sedentary, 1 standing, 2 physical) and the worst
/// injury (0 none … 3 severe).
abstract final class FatigueNetwork {
  static const inputs = [
    'sleep_hours',
    'shift_work',
    'work_hours_per_week',
    'occupation_activity',
    'injury_max_severity',
  ];

  /// Probabilities of low, medium and high fatigue (they add up to 1).
  static List<double> predict(List<double> raw) {
    assert(raw.length == inputs.length);
    // Normalise to [0, 1], like dividing the pixels by 255 in MNIST.
    final x = [
      for (var i = 0; i < raw.length; i++) raw[i] / fatigueInputMax[i],
    ];
    // Layer 1: h = relu(x · W1 + b1).
    final hidden = [
      for (var j = 0; j < fatigueB1.length; j++)
        math.max(0.0, _dot(x, fatigueW1, j) + fatigueB1[j]),
    ];
    // Layer 2: z = h · W2 + b2, then softmax.
    final logits = [
      for (var k = 0; k < fatigueB2.length; k++)
        _dot(hidden, fatigueW2, k) + fatigueB2[k],
    ];
    return softmax(logits);
  }

  /// Turns scores into probabilities. Subtracting the maximum first keeps
  /// `exp` from overflowing; the result is the same.
  static List<double> softmax(List<double> z) {
    final top = z.reduce(math.max);
    final e = [for (final v in z) math.exp(v - top)];
    final sum = e.fold(0.0, (a, b) => a + b);
    return [for (final v in e) v / sum];
  }

  /// Σ_i a[i] · w[i][column]
  static double _dot(List<double> a, List<List<double>> w, int column) {
    var s = 0.0;
    for (var i = 0; i < a.length; i++) {
      s += a[i] * w[i][column];
    }
    return s;
  }
}

/// [UserClassifier] that uses [FatigueNetwork] for fatigue. Time availability
/// is a direct formula (minutes per week vs. the WHO minimum), so it stays
/// with the rules. Without the lifestyle answers (no sleep hours) the network
/// has no input, so the rules answer alone.
class NeuralClassifier implements UserClassifier {
  const NeuralClassifier({this.fallback = const RuleBasedClassifier()});

  final UserClassifier fallback;

  @override
  UserClassification classify(ClassifierInput input) {
    final base = fallback.classify(input);
    final f = input.features;
    if (f['sleep_hours'] == null) return base;

    final probabilities = FatigueNetwork.predict([
      for (final name in FatigueNetwork.inputs) f[name] ?? 0,
    ]);
    var best = 0;
    for (var i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[best]) best = i;
    }
    return UserClassification(
      experience: base.experience,
      timeAvailability: base.timeAvailability,
      fatigue: Level3.values[best],
      source: 'neural_network',
      confidence: probabilities[best],
    );
  }
}
