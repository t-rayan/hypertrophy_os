import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/active_workout_controller.dart';
import '../../application/providers.dart';
import '../theme/app_colors.dart';
import 'rest_timer_dock.dart';
import 'session_summary_sheet.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() =>
      _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  bool _isSaving = false;

  static const Set<String> _isolationExercises = {
    'Cable Lateral Raise',
    'Skull Crusher',
    'Barbell Curl',
  };

  int _restSecondsForExercise(String exerciseName) {
    return _isolationExercises.contains(exerciseName) ? 90 : 120;
  }

  Future<void> _openAddExerciseSheet() async {
    final selected = await showModalBottomSheet<MapEntry<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.of(sheetContext).size.height * 0.65;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Add Exercise',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.borderSubtle),
                Expanded(
                  child: ListView.separated(
                    itemCount: ActiveWorkoutController.starterExercises.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.borderSubtle),
                    itemBuilder: (context, index) {
                      final item =
                          ActiveWorkoutController.starterExercises[index];
                      return ListTile(
                        title: Text(
                          item.key,
                          style: const TextStyle(color: AppColors.textPrimary),
                        ),
                        subtitle: Text(
                          item.value,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.add_circle_outline,
                          color: AppColors.amberAccent,
                        ),
                        onTap: () => Navigator.of(sheetContext).pop(item),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selected == null) return;

    ref
        .read(activeWorkoutControllerProvider)
        .addExercise(
          exerciseName: selected.key,
          primaryMuscleLabel: selected.value,
        );
  }

  Future<void> _openLogSetDialog(WorkoutExerciseBlock block) async {
    final lastSet = block.sets.isNotEmpty ? block.sets.last : null;

    final result = await showDialog<_SetDialogResult>(
      context: context,
      builder: (_) => _LogSetDialog(
        exerciseName: block.exerciseName,
        initialWeightKg: lastSet != null ? lastSet.weightKg.toString() : '60',
        initialReps: lastSet != null ? lastSet.reps.toString() : '10',
        initialRir: lastSet != null ? lastSet.rir.toString() : '2',
        initialIsEffective: lastSet?.isEffectiveSet ?? true,
      ),
    );

    if (!mounted || result == null) return;

    ref
        .read(activeWorkoutControllerProvider)
        .addSet(
          exerciseBlockId: block.id,
          weightKg: result.weightKg,
          reps: result.reps,
          rir: result.rir,
          isEffectiveSet: result.isEffectiveSet,
          isCompleted: false,
        );
  }

  void _toggleSetCompleted(WorkoutExerciseBlock block, String setId) {
    final nowCompleted = ref
        .read(activeWorkoutControllerProvider)
        .toggleSetCompleted(block.id, setId);

    if (nowCompleted) {
      ref
          .read(restTimerNotifierProvider)
          .startRest(seconds: _restSecondsForExercise(block.exerciseName));
    }
  }

  void _deleteExercise(WorkoutExerciseBlock block) {
    ref.read(activeWorkoutControllerProvider).removeExercise(block.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Removed ${block.exerciseName}')));
  }

  Future<void> _finishSession() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();
    final controller = ref.read(activeWorkoutControllerProvider);
    final sessionTitle = controller.sessionTitle;
    final payload = controller.buildCompletedPayload();
    final sessionStartedAt = payload.startedAt ?? DateTime.now();

    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(workoutRepositoryProvider)
          .saveCompletedWorkout(
            startedAt: sessionStartedAt,
            exercises: payload.exercises,
          );
      ref.invalidate(currentWeekVolumeProvider);
      ref.invalidate(latestUnfinishedSessionProvider);
      ref.read(restTimerNotifierProvider).skip();
      controller.finishAndResetSession();

      if (!mounted) return;
      await showSessionSummaryModal(
        context: context,
        ref: ref,
        sessionTitle: sessionTitle,
        startedAt: sessionStartedAt,
        exercises: payload.exercises,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not save workout: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(activeWorkoutControllerProvider);
    final timerNotifier = ref.watch(restTimerNotifierProvider);
    final timerState = timerNotifier.state;

    if (!controller.isSessionActive) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.fitness_center,
                    size: 44,
                    color: AppColors.amberAccent,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Ready to Train',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Start a session, add exercises, and log sets with weight, reps, RIR, and effective set tracking.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.amberAccent,
                        foregroundColor: AppColors.titaniumBg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => controller.startSession(),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text(
                        'Start Workout Session',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _SessionSummaryBar(controller: controller),
          Expanded(
            child: Stack(
              children: [
                controller.exercises.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'No exercises in this session yet.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.amberAccent,
                                foregroundColor: AppColors.titaniumBg,
                              ),
                              onPressed: _openAddExerciseSheet,
                              icon: const Icon(Icons.add),
                              label: const Text('Add First Exercise'),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          timerState.isActive ? 96 : 24,
                        ),
                        itemCount: controller.exercises.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final block = controller.exercises[index];
                          return Dismissible(
                            key: ValueKey(block.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFEF4444,
                                ).withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(
                                    0xFFEF4444,
                                  ).withValues(alpha: 0.6),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    color: Color(0xFFEF4444),
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Delete',
                                    style: TextStyle(
                                      color: Color(0xFFEF4444),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            onDismissed: (_) => _deleteExercise(block),
                            child: _ExerciseCard(
                              block: block,
                              onAddSet: () => _openLogSetDialog(block),
                              onToggleCompleted: (setId) =>
                                  _toggleSetCompleted(block, setId),
                              onToggleEffective: (setId) => controller
                                  .toggleSetEffective(block.id, setId),
                              onDeleteSet: (setId) =>
                                  controller.removeSet(block.id, setId),
                            ),
                          );
                        },
                      ),
                if (timerState.isActive)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: RestTimerDock(
                      timerState: timerState,
                      onAdjustSeconds: timerNotifier.adjustSeconds,
                      onSkip: timerNotifier.skip,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: AppColors.surfaceCard,
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : _openAddExerciseSheet,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Exercise'),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.zoneOptimalMav,
                  foregroundColor: AppColors.titaniumBg,
                ),
                onPressed: _isSaving ? null : _finishSession,
                child: Text(
                  _isSaving ? 'Saving...' : 'Finish',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SetDialogResult {
  const _SetDialogResult({
    required this.weightKg,
    required this.reps,
    required this.rir,
    required this.isEffectiveSet,
  });

  final double weightKg;
  final int reps;
  final int rir;
  final bool isEffectiveSet;
}

class _LogSetDialog extends StatefulWidget {
  const _LogSetDialog({
    required this.exerciseName,
    required this.initialWeightKg,
    required this.initialReps,
    required this.initialRir,
    required this.initialIsEffective,
  });

  final String exerciseName;
  final String initialWeightKg;
  final String initialReps;
  final String initialRir;
  final bool initialIsEffective;

  @override
  State<_LogSetDialog> createState() => _LogSetDialogState();
}

class _LogSetDialogState extends State<_LogSetDialog> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _rirController;
  late bool _isEffective;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: widget.initialWeightKg);
    _repsController = TextEditingController(text: widget.initialReps);
    _rirController = TextEditingController(text: widget.initialRir);
    _isEffective = widget.initialIsEffective;
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _rirController.dispose();
    super.dispose();
  }

  void _submit() {
    final weight = double.tryParse(_weightController.text.trim()) ?? 0.0;
    final reps = int.tryParse(_repsController.text.trim()) ?? 0;
    final rir = int.tryParse(_rirController.text.trim()) ?? 2;

    Navigator.of(context).pop(
      _SetDialogResult(
        weightKg: weight,
        reps: reps,
        rir: rir,
        isEffectiveSet: _isEffective,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      title: Text(
        'Log Set — ${widget.exerciseName}',
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _weightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Weight (kg)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _repsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Reps'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rirController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'RIR (0–10)'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.amberAccent,
              title: const Text(
                'Effective Hypertrophy Set',
                style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
              ),
              value: _isEffective,
              onChanged: (val) => setState(() => _isEffective = val),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.amberAccent,
            foregroundColor: AppColors.titaniumBg,
          ),
          onPressed: _submit,
          child: const Text('Save Set'),
        ),
      ],
    );
  }
}

class _SessionSummaryBar extends StatelessWidget {
  const _SessionSummaryBar({required this.controller});

  final ActiveWorkoutController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _MetricPill(
            label: 'Effective Sets',
            value: '${controller.totalEffectiveSetsCount}',
            accent: AppColors.amberAccent,
          ),
          _MetricPill(
            label: 'Total Sets',
            value: '${controller.totalSetsCount}',
            accent: AppColors.textPrimary,
          ),
          _MetricPill(
            label: 'Tonnage',
            value: '${controller.totalVolumeKg.toStringAsFixed(0)} kg',
            accent: AppColors.zoneOptimalMav,
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.block,
    required this.onAddSet,
    required this.onToggleCompleted,
    required this.onToggleEffective,
    required this.onDeleteSet,
  });

  final WorkoutExerciseBlock block;
  final VoidCallback onAddSet;
  final ValueChanged<String> onToggleCompleted;
  final ValueChanged<String> onToggleEffective;
  final ValueChanged<String> onDeleteSet;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        block.exerciseName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${block.primaryMuscleLabel} · ${block.effectiveSetsCount} effective sets',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onAddSet,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Log Set'),
                ),
              ],
            ),
            if (block.sets.isNotEmpty) ...[
              const Divider(height: 18, color: AppColors.borderSubtle),
              ...block.sets.asMap().entries.map((entry) {
                final setIndex = entry.key + 1;
                final s = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(
                          'Set $setIndex',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${s.weightKg} kg × ${s.reps} reps · RIR ${s.rir}',
                          style: TextStyle(
                            color: s.isCompleted
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: s.isCompleted
                            ? 'Mark set incomplete'
                            : 'Complete set & start rest timer',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          s.isCompleted
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color: s.isCompleted
                              ? AppColors.zoneOptimalMav
                              : AppColors.textMuted,
                        ),
                        onPressed: () => onToggleCompleted(s.id),
                      ),
                      ActionChip(
                        label: Text(
                          s.isEffectiveSet ? 'Effective' : 'Warmup/Junk',
                          style: TextStyle(
                            fontSize: 11,
                            color: s.isEffectiveSet
                                ? AppColors.titaniumBg
                                : AppColors.textSecondary,
                          ),
                        ),
                        backgroundColor: s.isEffectiveSet
                            ? AppColors.amberAccent
                            : AppColors.surfaceElevated,
                        onPressed: () => onToggleEffective(s.id),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        color: AppColors.textMuted,
                        onPressed: () => onDeleteSet(s.id),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
