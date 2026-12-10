import '../models/muscle_group.dart';
import '../models/set_record.dart';

enum VolumeZone {
  belowMev,
  maintainingToMev,
  optimalMav,
  approachingMrv,
  overMrv,
}

class VolumeCalculator {
  const VolumeCalculator._();

  /// Calculates fractional effective sets contributed by a list of sets
  /// for a single exercise across all 14 muscle groups.
  static Map<MuscleGroup, double> calculateExerciseVolume({
    required List<SetRecord> sets,
    required ExerciseMuscleMapping mapping,
  }) {
    final result = <MuscleGroup, double>{
      for (final muscle in MuscleGroup.values) muscle: 0.0,
    };

    final effectiveSetCount =
        sets.where((s) => s.isEffectiveHypertrophySet).length.toDouble();

    if (effectiveSetCount == 0.0) return result;

    // Primary muscle always receives 1.0 credit per effective set
    result[mapping.primaryMuscle] =
        (result[mapping.primaryMuscle] ?? 0.0) + effectiveSetCount;

    // Secondary muscles receive their fractional credit (e.g., 0.5 or 0.25)
    for (final entry in mapping.secondaryMultipliers.entries) {
      if (entry.key == mapping.primaryMuscle) continue;
      result[entry.key] =
          (result[entry.key] ?? 0.0) + (effectiveSetCount * entry.value);
    }

    return result;
  }

  /// Epley Estimated 1-Rep Max formula: weight * (1 + reps / 30).
  /// Returns exact weight if reps == 1, and 0.0 if reps <= 0.
  static double calculateE1RM({
    required double weightKg,
    required int reps,
  }) {
    if (weightKg <= 0 || reps <= 0) return 0.0;
    if (reps == 1) return weightKg;
    return weightKg * (1.0 + (reps / 30.0));
  }

  /// Classifies current weekly fractional sets against a muscle's VolumeLandmark.
  static VolumeZone classifyVolumeZone({
    required double weeklySets,
    required VolumeLandmark landmark,
  }) {
    if (weeklySets > landmark.mrv) return VolumeZone.overMrv;
    if (weeklySets > landmark.mavHigh) return VolumeZone.approachingMrv;
    if (weeklySets >= landmark.mavLow) return VolumeZone.optimalMav;
    if (weeklySets >= landmark.mev) return VolumeZone.maintainingToMev;
    return VolumeZone.belowMev;
  }
}
