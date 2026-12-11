import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/active_workout_controller.dart';
import '../../application/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../theme/app_colors.dart';
import 'active_workout_screen.dart';

class _SplitPreset {
  const _SplitPreset({
    required this.title,
    required this.subtitle,
    required this.musclesBadge,
    required this.starterExercises,
  });

  final String title;
  final String subtitle;
  final String musclesBadge;
  final List<MapEntry<String, String>> starterExercises;
}

class TrainScreen extends ConsumerWidget {
  const TrainScreen({super.key});

  static const List<_SplitPreset> _splitPresets = [
    _SplitPreset(
      title: 'Push / Pull / Legs',
      subtitle:
          'High-frequency hypertrophy split · Press, pull, and leg blocks',
      musclesBadge: 'Chest · Back · Quads · Delts',
      starterExercises: [
        MapEntry('Barbell Bench Press', 'Chest'),
        MapEntry('Incline Dumbbell Press', 'Chest'),
        MapEntry('Cable Lateral Raise', 'Side Delts'),
        MapEntry('Skull Crusher', 'Triceps'),
      ],
    ),
    _SplitPreset(
      title: 'Upper / Lower',
      subtitle: '4-day balanced split · Heavy compounds + targeted accessories',
      musclesBadge: 'Upper Body · Posterior & Quad Chain',
      starterExercises: [
        MapEntry('Barbell Bench Press', 'Chest'),
        MapEntry('Lat Pulldown', 'Lats'),
        MapEntry('Cable Row', 'Upper Back'),
        MapEntry('Barbell Curl', 'Biceps'),
      ],
    ),
    _SplitPreset(
      title: 'Full Body 3x',
      subtitle:
          'Every-other-day stimulus · Core compounds + high-leverage lifts',
      musclesBadge: 'Quads · Hamstrings · Push · Pull',
      starterExercises: [
        MapEntry('Hack Squat', 'Quads'),
        MapEntry('Romanian Deadlift', 'Hamstrings'),
        MapEntry('Seated Dumbbell Press', 'Front Delts'),
        MapEntry('Lat Pulldown', 'Lats'),
      ],
    ),
  ];

  void _startPresetSession(WidgetRef ref, _SplitPreset preset) {
    final controller = ref.read(activeWorkoutControllerProvider);
    controller.startSession(title: preset.title);
    for (final ex in preset.starterExercises) {
      controller.addExercise(
        exerciseName: ex.key,
        primaryMuscleLabel: ex.value,
      );
    }
  }

  Future<void> _discardUnfinished(
    BuildContext context,
    WidgetRef ref,
    String sessionId,
  ) async {
    await ref.read(workoutRepositoryProvider).discardSession(sessionId);
    ref.invalidate(latestUnfinishedSessionProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Unfinished session discarded')),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(activeWorkoutControllerProvider);
    if (controller.isSessionActive) {
      return const ActiveWorkoutScreen();
    }

    final unfinishedAsync = ref.watch(latestUnfinishedSessionProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        unfinishedAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (unfinished) {
            if (unfinished == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _RecoveryBanner(
                session: unfinished,
                onResume: () {
                  controller.startSession(
                    title: unfinished.isDeload
                        ? 'Deload Session (Recovered)'
                        : 'Recovered Session',
                  );
                  for (final name in unfinished.exerciseNames) {
                    controller.addExercise(
                      exerciseName: name,
                      primaryMuscleLabel: 'Hypertrophy',
                    );
                  }
                },
                onDiscard: () =>
                    _discardUnfinished(context, ref, unfinished.sessionId),
              ),
            );
          },
        ),
        const _MesocycleOverviewCard(),
        const SizedBox(height: 18),
        const Text(
          'Starter Splits',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Launch a structured split block or jump straight into a blank session.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final preset in _splitPresets) ...[
          _SplitCard(
            preset: preset,
            onStart: () => _startPresetSession(ref, preset),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => controller.startSession(title: 'Custom Session'),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Blank Session'),
          ),
        ),
      ],
    );
  }
}

class _RecoveryBanner extends StatelessWidget {
  const _RecoveryBanner({
    required this.session,
    required this.onResume,
    required this.onDiscard,
  });

  final UnfinishedSessionSummary session;
  final VoidCallback onResume;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final summaryText = session.exerciseNames.isEmpty
        ? '${session.effectiveSets} eff. sets · ${session.totalSets} total sets'
        : '${session.exerciseNames.join(' · ')} · ${session.effectiveSets} eff. sets';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amberAccent.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.restore, size: 18, color: AppColors.amberAccent),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Unfinished Session Detected',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            summaryText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.amberAccent,
                  foregroundColor: AppColors.titaniumBg,
                ),
                onPressed: onResume,
                icon: const Icon(Icons.play_arrow, size: 18),
                label: const Text(
                  'Resume',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: onDiscard,
                child: const Text(
                  'Discard',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MesocycleOverviewCard extends StatelessWidget {
  const _MesocycleOverviewCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ACTIVE MESOCYCLE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.amberAccent,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: const Text(
                    'MEV → MAV',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Hypertrophy Accumulation Block',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Double progression within target rep ranges at 0–3 RIR. Log effective sets to track fractional weekly volume.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.preset, required this.onStart});

  final _SplitPreset preset;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    preset.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.amberAccent,
                    foregroundColor: AppColors.titaniumBg,
                  ),
                  onPressed: onStart,
                  child: const Text(
                    'Start',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              preset.subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              preset.musclesBadge,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.amberAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
