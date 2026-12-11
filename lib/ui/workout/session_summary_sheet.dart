import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/calculators/progression_engine.dart';
import '../../domain/models/set_record.dart';
import '../theme/app_colors.dart';

class SessionSummaryExerciseResult {
  const SessionSummaryExerciseResult({
    required this.exerciseName,
    required this.effectiveSets,
    required this.totalSets,
    required this.tonnageKg,
    required this.recommendation,
  });

  final String exerciseName;
  final int effectiveSets;
  final int totalSets;
  final double tonnageKg;
  final ProgressionRecommendation recommendation;
}

Future<void> showSessionSummaryModal({
  required BuildContext context,
  required WidgetRef ref,
  required String sessionTitle,
  required DateTime startedAt,
  required List<CompletedExerciseInput> exercises,
}) async {
  final repo = ref.read(workoutRepositoryProvider);

  final results = <SessionSummaryExerciseResult>[];
  var totalEffectiveSets = 0;
  var totalSets = 0;
  var totalTonnageKg = 0.0;

  for (final ex in exercises) {
    var exEffective = 0;
    var exTotal = 0;
    var exTonnage = 0.0;
    final domainSets = <SetRecord>[];

    for (final s in ex.sets) {
      exTotal += 1;
      exTonnage += s.weightKg * s.reps;
      if (s.isEffectiveSet) {
        exEffective += 1;
      }
      domainSets.add(
        SetRecord(
          weightKg: s.weightKg,
          reps: s.reps,
          rir: s.rir,
          isWarmup: !s.isEffectiveSet,
        ),
      );
    }

    totalEffectiveSets += exEffective;
    totalSets += exTotal;
    totalTonnageKg += exTonnage;

    final recommendation = await repo.getProgressionForExerciseName(
      ex.exerciseName,
      sessionSets: domainSets,
    );

    results.add(
      SessionSummaryExerciseResult(
        exerciseName: ex.exerciseName,
        effectiveSets: exEffective,
        totalSets: exTotal,
        tonnageKg: exTonnage,
        recommendation: recommendation,
      ),
    );
  }

  if (!context.mounted) return;

  final duration = DateTime.now().difference(startedAt);
  final durationMinutes = duration.inMinutes < 1 ? 1 : duration.inMinutes;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
      final maxHeight = MediaQuery.of(sheetContext).size.height * 0.82;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: AppColors.zoneOptimalMav,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Session Summary · $sessionTitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Completed in $durationMinutes min · Next-session progression targets ready',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _SummaryStat(
                        label: 'Effective Sets',
                        value: '$totalEffectiveSets',
                        color: AppColors.amberAccent,
                      ),
                      _SummaryStat(
                        label: 'Total Sets',
                        value: '$totalSets',
                        color: AppColors.textPrimary,
                      ),
                      _SummaryStat(
                        label: 'Tonnage',
                        value: '${totalTonnageKg.toStringAsFixed(0)} kg',
                        color: AppColors.zoneOptimalMav,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Next Session Progression',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: results.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              'No exercises logged in this session.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: results.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = results[index];
                            final rec = item.recommendation;
                            final badgeText = rec.shouldIncreaseLoad
                                ? '+LOAD'
                                : 'HOLD LOAD';

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderSubtle,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.exerciseName,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.amberAccent
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.amberAccent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Next target: ${rec.suggestedWeightKg.toStringAsFixed(1)} kg · ${rec.suggestedReps} reps',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.amberAccent,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    rec.rationale,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.amberAccent,
                      foregroundColor: AppColors.titaniumBg,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
