import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hypertrophy_os/ui/workout/train_screen.dart';
import '../../application/active_workout_controller.dart';
import '../../application/providers.dart';
import '../history/history_tab_view.dart';
import '../theme/app_colors.dart';
import '../workout/active_workout_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _currentIndex = 0;

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeController = ref.watch(activeWorkoutControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.titaniumBg,
      appBar: AppBar(
        backgroundColor: AppColors.titaniumBg,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.amberAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'HypertrophyOS',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          TrainScreen(),
          _VolumeTabView(),
          HistoryTabView(),
          _LibraryTabView(),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _DockedActiveSessionBar(
              controller: activeController,
              isOnTrainTab: _currentIndex == 0,
              onOpenTrain: () => _selectTab(0),
            ),
            NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: _selectTab,
              backgroundColor: AppColors.surfaceCard,
              indicatorColor: AppColors.amberAccent.withValues(alpha: 0.18),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.fitness_center_outlined),
                  selectedIcon: Icon(
                    Icons.fitness_center,
                    color: AppColors.amberAccent,
                  ),
                  label: 'Train',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(
                    Icons.bar_chart,
                    color: AppColors.amberAccent,
                  ),
                  label: 'Volume',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(
                    Icons.history,
                    color: AppColors.amberAccent,
                  ),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.library_books_outlined),
                  selectedIcon: Icon(
                    Icons.library_books,
                    color: AppColors.amberAccent,
                  ),
                  label: 'Library',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DockedActiveSessionBar extends StatelessWidget {
  const _DockedActiveSessionBar({
    required this.controller,
    required this.isOnTrainTab,
    required this.onOpenTrain,
  });

  final ActiveWorkoutController controller;
  final bool isOnTrainTab;
  final VoidCallback onOpenTrain;

  @override
  Widget build(BuildContext context) {
    final isActive = controller.isSessionActive;

    return Material(
      color: AppColors.surfaceElevated,
      child: InkWell(
        onTap: isOnTrainTab ? null : onOpenTrain,
        child: Container(
          height: 56,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            border: Border(
              top: BorderSide(
                color: isActive
                    ? AppColors.amberAccent.withValues(alpha: 0.55)
                    : AppColors.borderSubtle,
              ),
              bottom: const BorderSide(color: AppColors.borderSubtle),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.zoneOptimalMav
                      : AppColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: isActive
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.sessionTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${controller.totalEffectiveSetsCount} eff. sets · ${controller.totalSetsCount} total · ${controller.totalVolumeKg.toStringAsFixed(0)} kg',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.amberAccent,
                            ),
                          ),
                        ],
                      )
                    : const Text(
                        'No active workout · Tap Train to start',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
              ),
              if (!isOnTrainTab) ...[
                const SizedBox(width: 8),
                Text(
                  isActive ? 'Resume' : 'Train',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.amberAccent,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppColors.amberAccent,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _VolumeTabView extends ConsumerWidget {
  const _VolumeTabView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklyVolumeAsync = ref.watch(currentWeekVolumeProvider);

    return weeklyVolumeAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.amberAccent),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Failed to load weekly volume: $err',
            style: const TextStyle(color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (summaries) {
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: summaries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = summaries[index];
            return Card(
              child: ListTile(
                title: Text(
                  item.muscle.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'MEV ${item.landmark.mev} · MAV ${item.landmark.mavLow}–${item.landmark.mavHigh} · MRV ${item.landmark.mrv}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${item.sets.toStringAsFixed(1)} sets',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberAccent,
                      ),
                    ),
                    Text(
                      item.zone.name,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _LibraryTabView extends StatelessWidget {
  const _LibraryTabView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.library_books, size: 42, color: AppColors.amberAccent),
            SizedBox(height: 12),
            Text(
              'Exercise & Landmark Library',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Manage exercises, muscle multipliers, and MEV / MAV / MRV landmarks.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
