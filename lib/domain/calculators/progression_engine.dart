import '../models/set_record.dart';

class ProgressionRecommendation {
  final double suggestedWeightKg;
  final int suggestedReps;
  final bool shouldIncreaseLoad;
  final String rationale;

  const ProgressionRecommendation({
    required this.suggestedWeightKg,
    required this.suggestedReps,
    required this.shouldIncreaseLoad,
    required this.rationale,
  });
}

class ProgressionEngine {
  const ProgressionEngine._();

  /// Evaluates the previous session's working sets against a rep range (e.g., 8–12).
  /// If all working sets hit >= [targetRepMax] with RIR <= [targetRir], increases load
  /// by [incrementKg] and resets target reps to [targetRepMin].
  static ProgressionRecommendation evaluateNextSession({
    required List<SetRecord> lastSessionSets,
    required int targetRepMin,
    required int targetRepMax,
    int targetRir = 2,
    double incrementKg = 2.5,
  }) {
    final workingSets = lastSessionSets.where((s) => !s.isWarmup).toList();

    if (workingSets.isEmpty) {
      return ProgressionRecommendation(
        suggestedWeightKg: 0.0,
        suggestedReps: targetRepMin,
        shouldIncreaseLoad: false,
        rationale:
            'No prior working sets logged. Start with conservative load.',
      );
    }

    final topWeight =
        workingSets.map((s) => s.weightKg).reduce((a, b) => a > b ? a : b);

    final allSetsHitCeiling = workingSets.every((s) {
      final hitReps = s.reps >= targetRepMax;
      final hitEffort = s.rir == null || s.rir! <= targetRir;
      return hitReps && hitEffort;
    });

    if (allSetsHitCeiling) {
      final nextWeight = topWeight + incrementKg;
      return ProgressionRecommendation(
        suggestedWeightKg: nextWeight,
        suggestedReps: targetRepMin,
        shouldIncreaseLoad: true,
        rationale:
            'Hit $targetRepMax reps across all sets within RIR $targetRir. Add ${incrementKg}kg.',
      );
    }

    final bestReps =
        workingSets.map((s) => s.reps).reduce((a, b) => a > b ? a : b);
    final nextRepTarget = (bestReps + 1).clamp(targetRepMin, targetRepMax);

    return ProgressionRecommendation(
      suggestedWeightKg: topWeight,
      suggestedReps: nextRepTarget,
      shouldIncreaseLoad: false,
      rationale: 'Keep ${topWeight}kg and push for $nextRepTarget reps.',
    );
  }
}
