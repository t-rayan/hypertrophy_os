import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../theme/app_colors.dart';

class HistoryTabView extends ConsumerWidget {
  const HistoryTabView({super.key});

  String _formatDateLabel(DateTime dt) {
    final local = dt.toLocal();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[local.month - 1];
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$month ${local.day}, ${local.year} · $hour:$minute';
  }

  void _refreshProviders(WidgetRef ref) {
    ref.invalidate(microcycleVolumeProvider);
    ref.invalidate(currentWeekVolumeProvider);
    ref.invalidate(muscleVolumeBreakdownProvider);
    ref.invalidate(latestUnfinishedSessionProvider);
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    WidgetRef ref,
    WorkoutSessionHistoryItem session,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text(
          'Delete Workout Session?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Remove ${_formatDateLabel(session.startedAt)} (${session.effectiveSets} effective sets)? This will also update your weekly volume gauges.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(workoutRepositoryProvider).deleteSession(session.sessionId);
    _refreshProviders(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Workout session deleted')),
        );
    }
  }

  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text(
          'Clear All History?',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Delete all recorded workout sessions, exercises, and sets from SQLite?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(workoutRepositoryProvider).clearAllWorkoutHistory();
    _refreshProviders(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('All workout history cleared')),
        );
    }
  }

  Future<void> _seedMesocycle(
    BuildContext context,
    WidgetRef ref, {
    required int weeks,
  }) async {
    final count = await ref
        .read(workoutRepositoryProvider)
        .seedMesocycleData(weeks: weeks, replaceExisting: true);
    _refreshProviders(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Loaded fresh $weeks-week mesocycle ($count sessions)',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(workoutHistoryProvider);

    return historyAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.amberAccent),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Failed to load history: $err',
            style: const TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (sessions) {
        if (sessions.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.history,
                    size: 44,
                    color: AppColors.amberAccent,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'No Completed Workouts Yet',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Finish a session in Train or seed a fresh 4-week / 6-week mesocycle to populate volume history.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _seedMesocycle(context, ref, weeks: 4),
                        icon: const Icon(Icons.auto_graph, size: 18),
                        label: const Text('Load 4-Week Meso'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.amberAccent,
                          side: const BorderSide(color: AppColors.amberAccent),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () => _seedMesocycle(context, ref, weeks: 6),
                        icon: const Icon(Icons.auto_graph, size: 18),
                        label: const Text('Load 6-Week Meso'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.amberAccent,
                          foregroundColor: AppColors.titaniumBg,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${sessions.length} Completed Sessions',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    color: AppColors.surfaceElevated,
                    icon: const Icon(
                      Icons.more_horiz,
                      color: AppColors.amberAccent,
                    ),
                    tooltip: 'Mesocycle Data & Cleanup',
                    onSelected: (value) {
                      if (value == 'seed_4') {
                        _seedMesocycle(context, ref, weeks: 4);
                      } else if (value == 'seed_6') {
                        _seedMesocycle(context, ref, weeks: 6);
                      } else if (value == 'clear_all') {
                        _confirmClearAll(context, ref);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'seed_4',
                        child: Text(
                          'Replace with Fresh 4-Week Meso',
                          style: TextStyle(color: AppColors.textPrimary),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'seed_6',
                        child: Text(
                          'Replace with Fresh 6-Week Meso',
                          style: TextStyle(color: AppColors.textPrimary),
                        ),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'clear_all',
                        child: Text(
                          'Clear All History',
                          style: TextStyle(color: Color(0xFFEF4444)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                itemCount: sessions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final session = sessions[index];
                  return _SessionHistoryCard(
                    item: session,
                    dateLabel: _formatDateLabel(session.startedAt),
                    onDelete: () =>
                        _confirmDeleteSession(context, ref, session),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SessionHistoryCard extends StatelessWidget {
  const _SessionHistoryCard({
    required this.item,
    required this.dateLabel,
    required this.onDelete,
  });

  final WorkoutSessionHistoryItem item;
  final String dateLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final exercisesSummary = item.exerciseNames.isEmpty
        ? 'No exercises logged'
        : item.exerciseNames.join(' · ');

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
                    dateLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (item.isDeload)
                  Container(
                    margin: const EdgeInsets.only(right: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.amberAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'DELOAD',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberAccent,
                      ),
                    ),
                  ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  tooltip: 'Delete session',
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              exercisesSummary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const Divider(height: 18, color: AppColors.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HistoryStat(
                  label: 'Effective Sets',
                  value: '${item.effectiveSets}',
                  valueColor: AppColors.amberAccent,
                ),
                _HistoryStat(
                  label: 'Total Sets',
                  value: '${item.totalSets}',
                  valueColor: AppColors.textPrimary,
                ),
                _HistoryStat(
                  label: 'Tonnage',
                  value: '${item.totalTonnageKg.toStringAsFixed(0)} kg',
                  valueColor: AppColors.zoneOptimalMav,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryStat extends StatelessWidget {
  const _HistoryStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: valueColor,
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
