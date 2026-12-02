import 'dart:math' as math;

import '../models/enums.dart';
import '../models/training_enums.dart';

/// Daily energy expenditure split into its parts, plus the intake that
/// matches the goal. Every number is an estimate (kcal/day).
class EnergyEstimate {
  const EnergyEstimate({
    required this.bmr,
    required this.dailyLiving,
    required this.steps,
    required this.occupation,
    required this.training,
    required this.cardio,
    required this.targetIntake,
    required this.proteinGrams,
  });

  /// Resting expenditure, Mifflin–St Jeor.
  final double bmr;

  /// Basic daily living and digestion (sedentary factor 1.2 × BMR − BMR).
  final double dailyLiving;
  final double steps;
  final double occupation;
  final double training;
  final double cardio;
  final double targetIntake;
  final double proteinGrams;

  double get maintenance =>
      bmr + dailyLiving + steps + occupation + training + cardio;

  /// Negative for a deficit, positive for a surplus.
  double get balance => targetIntake - maintenance;
}

/// Everything the energy model needs; [withWeight] lets the projection
/// recompute expenditure as body weight changes.
class EnergyInputs {
  const EnergyInputs({
    required this.weightKg,
    required this.heightCm,
    required this.age,
    required this.sex,
    required this.goal,
    required this.dailySteps,
    required this.occupation,
    required this.workHoursPerWeek,
    required this.strengthSessionsPerWeek,
    required this.sessionMinutes,
    required this.cardioMetMinutesPerWeek,
  });

  final double weightKg;
  final double heightCm;
  final int age;
  final Sex sex;
  final Goal goal;
  final int dailySteps;
  final OccupationActivity occupation;
  final int workHoursPerWeek;
  final int strengthSessionsPerWeek;
  final int sessionMinutes;

  /// Σ (MET − 1) × minutes of the weekly cardio.
  final double cardioMetMinutesPerWeek;

  EnergyInputs withWeight(double kg) => EnergyInputs(
    weightKg: kg,
    heightCm: heightCm,
    age: age,
    sex: sex,
    goal: goal,
    dailySteps: dailySteps,
    occupation: occupation,
    workHoursPerWeek: workHoursPerWeek,
    strengthSessionsPerWeek: strengthSessionsPerWeek,
    sessionMinutes: sessionMinutes,
    cardioMetMinutesPerWeek: cardioMetMinutesPerWeek,
  );
}

/// Energy expenditure and intake estimates.
///
/// * BMR: Mifflin–St Jeor (Mifflin et al., 1990).
/// * Activity: net MET × kg × hours (Ainsworth et al., Compendium of Physical
///   Activities, 2011): walking ≈ 3.5 MET at ~100 steps/min, resistance
///   training ≈ 4 MET, standing work ≈ 2.3, physical work ≈ 3.3, sitting 1.3.
/// * Intake: fat loss −20 % (at most −500 kcal, never below BMR or 1200/1500
///   kcal); muscle gain +10 % (at most +350); strength +5 % (at most +200).
/// * Protein: 1.6 g/kg/day (Morton et al., 2018).
abstract final class EnergyModel {
  static const kcalPerKg = 7700.0;
  static const proteinPerKg = 1.6;

  /// Steps already covered by the sedentary factor.
  static const baselineSteps = 2500;

  static double bmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required Sex sex,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return base +
        switch (sex) {
          Sex.male => 5,
          Sex.female => -161,
          Sex.unspecified => -78, // the average of both
        };
  }

  static EnergyEstimate estimate(EnergyInputs i) {
    final kg = i.weightKg;
    final bmr = EnergyModel.bmr(
      weightKg: kg,
      heightCm: i.heightCm,
      age: i.age,
      sex: i.sex,
    );
    final living = bmr * 0.2;
    // ~100 steps per minute of walking at 3.5 MET (net 2.5).
    final walkingHours = math.max(0, i.dailySteps - baselineSteps) / 6000;
    final steps = 2.5 * kg * walkingHours;
    final occupationNetMet = switch (i.occupation) {
      OccupationActivity.sedentary => 0.0,
      OccupationActivity.standing => 1.0,
      OccupationActivity.physical => 2.0,
    };
    final workHoursPerDay = math.min(i.workHoursPerWeek, 84) / 7;
    final occupation = occupationNetMet * kg * workHoursPerDay;
    final training =
        3.0 * kg * (i.sessionMinutes / 60) * i.strengthSessionsPerWeek / 7;
    final cardio = kg * (i.cardioMetMinutesPerWeek / 60) / 7;
    final maintenance = bmr + living + steps + occupation + training + cardio;

    final floor = math.max(bmr, switch (i.sex) {
      Sex.male => 1500.0,
      Sex.female => 1200.0,
      Sex.unspecified => 1350.0,
    });
    final target = switch (i.goal) {
      Goal.fatLoss => math.max(
        floor,
        maintenance - math.min(500, maintenance * 0.2),
      ),
      Goal.muscleGain => maintenance + math.min(350, maintenance * 0.1),
      Goal.strength => maintenance + math.min(200, maintenance * 0.05),
      Goal.generalFitness => maintenance,
    };
    return EnergyEstimate(
      bmr: bmr,
      dailyLiving: living,
      steps: steps,
      occupation: occupation,
      training: training,
      cardio: cardio,
      targetIntake: target,
      proteinGrams: (kg * proteinPerKg / 5).round() * 5,
    );
  }
}
