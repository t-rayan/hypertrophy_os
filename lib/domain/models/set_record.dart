import 'muscle_group.dart';

class ExerciseMuscleMapping {
  final MuscleGroup primaryMuscle;
  final Map<MuscleGroup, double> secondaryMultipliers;

  const ExerciseMuscleMapping({
    required this.primaryMuscle,
    this.secondaryMultipliers = const {},
  });
}

class SetRecord {
  final double weightKg;
  final int reps;
  final int? rir; // 0 to 10; null if unrated
  final bool isWarmup;

  const SetRecord({
    required this.weightKg,
    required this.reps,
    this.rir,
    this.isWarmup = false,
  });

  /// A set counts as an effective hypertrophy stimulus if it is not a warm-up,
  /// has at least 1 rep, and was taken within 0–3 RIR (or unrated working set).
  bool get isEffectiveHypertrophySet {
    if (isWarmup || reps <= 0) return false;
    if (rir == null) return true;
    return rir! >= 0 && rir! <= 3;
  }

  double get tonnage => isWarmup ? 0.0 : weightKg * reps;
}
