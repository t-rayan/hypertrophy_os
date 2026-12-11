import 'package:flutter/material.dart';
import '../../state/rest_timer_notifier.dart';
import '../theme/app_colors.dart';

class RestTimerDock extends StatelessWidget {
  const RestTimerDock({
    super.key,
    required this.timerState,
    required this.onAdjustSeconds,
    required this.onSkip,
  });

  final RestTimerState timerState;
  final ValueChanged<int> onAdjustSeconds;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    if (!timerState.isActive) {
      return const SizedBox.shrink();
    }

    return Material(
      elevation: 6,
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.amberAccent.withValues(alpha: 0.65),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: AppColors.amberAccent,
                ),
                const SizedBox(width: 8),
                const Text(
                  'REST',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  timerState.formattedRemaining,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.amberAccent,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                _TimerActionChip(
                  label: '-15s',
                  onTap: () => onAdjustSeconds(-15),
                ),
                const SizedBox(width: 6),
                _TimerActionChip(
                  label: '+15s',
                  onTap: () => onAdjustSeconds(15),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: timerState.progress,
                minHeight: 4,
                backgroundColor: AppColors.borderSubtle,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.amberAccent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimerActionChip extends StatelessWidget {
  const _TimerActionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
