import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/calculators/volume_calculator.dart';
import '../../domain/models/muscle_group.dart';
import 'muscle_detail_sheet.dart';

class VolumeScreen extends ConsumerWidget {
  const VolumeScreen({super.key, this.onMuscleTap});

  final void Function(MuscleVolumeSummary summary)? onMuscleTap;

  static const Color _bgCanvas = Color(0xFF0C0B0A);
  static const Color _bgCard = Color(0xFF161412);
  static const Color _bgTrack = Color(0xFF23201D);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFFF9FAFB);
  static const Color _textMuted = Color(0xFF9CA3AF);

  void _openMuscleDetail(BuildContext context, MuscleVolumeSummary summary) {
    if (onMuscleTap != null) {
      onMuscleTap!(summary);
      return;
    }
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MuscleDetailSheet(summary: summary),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offsetWeeks = ref.watch(microcycleOffsetProvider);
    final window = microcycleWindowForOffset(offsetWeeks);
    final volumeAsync = ref.watch(microcycleVolumeProvider);

    return Scaffold(
      backgroundColor: _bgCanvas,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Volume',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        if (offsetWeeks != 0)
                          TextButton.icon(
                            onPressed: () {
                              ref
                                      .read(microcycleOffsetProvider.notifier)
                                      .state =
                                  0;
                            },
                            icon: const Icon(Icons.today, size: 16),
                            label: const Text('Current'),
                            style: TextButton.styleFrom(
                              foregroundColor: _amber,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MicrocycleSelectorBar(
                      offsetWeeks: offsetWeeks,
                      start: window.start,
                      end: window.end,
                      onPrevious: () {
                        ref.read(microcycleOffsetProvider.notifier).state =
                            offsetWeeks - 1;
                      },
                      onNext: () {
                        ref.read(microcycleOffsetProvider.notifier).state =
                            offsetWeeks + 1;
                      },
                    ),
                    const SizedBox(height: 12),
                    const _LandmarkLegend(),
                  ],
                ),
              ),
            ),
            volumeAsync.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: _amber)),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Could not load weekly volume',
                          style: TextStyle(
                            color: _textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$err',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _textMuted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () =>
                              ref.invalidate(microcycleVolumeProvider),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _amber,
                            side: const BorderSide(color: _amber),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              data: (summaries) {
                final items = summaries.isNotEmpty
                    ? summaries
                    : [
                        for (final m in MuscleGroup.values)
                          MuscleVolumeSummary(
                            muscle: m,
                            sets: 0.0,
                            landmark: m.defaultLandmark,
                            zone: VolumeCalculator.classifyVolumeZone(
                              weeklySets: 0.0,
                              landmark: m.defaultLandmark,
                            ),
                          ),
                      ];

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _MuscleBulletGaugeCard(
                        summary: item,
                        onTap: () => _openMuscleDetail(context, item),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MicrocycleSelectorBar extends StatelessWidget {
  const _MicrocycleSelectorBar({
    required this.offsetWeeks,
    required this.start,
    required this.end,
    required this.onPrevious,
    required this.onNext,
  });

  final int offsetWeeks;
  final DateTime start;
  final DateTime end;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  String _formatShortDate(DateTime dt) {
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
    return '${months[dt.month - 1]} ${dt.day}';
  }

  String _windowLabel() {
    if (offsetWeeks == 0) return 'Current 7-Day Window';
    if (offsetWeeks == -1) return 'Previous 7-Day Window';
    if (offsetWeeks < -1) return '${offsetWeeks.abs()} Weeks Ago';
    return '+$offsetWeeks Weeks Ahead';
  }

  @override
  Widget build(BuildContext context) {
    final inclusiveEnd = end.subtract(const Duration(days: 1));
    final rangeText =
        '${_formatShortDate(start)} – ${_formatShortDate(inclusiveEnd)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: VolumeScreen._bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(
              Icons.chevron_left,
              color: VolumeScreen._textPrimary,
            ),
            tooltip: 'Previous 7 days',
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  _windowLabel(),
                  style: const TextStyle(
                    color: VolumeScreen._amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  rangeText,
                  style: const TextStyle(
                    color: VolumeScreen._textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(
              Icons.chevron_right,
              color: VolumeScreen._textPrimary,
            ),
            tooltip: 'Next 7 days',
          ),
        ],
      ),
    );
  }
}

class _LandmarkLegend extends StatelessWidget {
  const _LandmarkLegend();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '14 Muscles • Fractional Effective Sets',
          style: TextStyle(color: VolumeScreen._textMuted, fontSize: 12),
        ),
        Text(
          'MEV  |  MAV  |  MRV',
          style: TextStyle(
            color: VolumeScreen._textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _MuscleBulletGaugeCard extends StatelessWidget {
  const _MuscleBulletGaugeCard({required this.summary, this.onTap});

  final MuscleVolumeSummary summary;
  final VoidCallback? onTap;

  Color _zoneColor(VolumeZone zone) {
    switch (zone) {
      case VolumeZone.belowMev:
        return const Color(0xFF60A5FA);
      case VolumeZone.maintainingToMev:
        return const Color(0xFF38BDF8);
      case VolumeZone.optimalMav:
        return VolumeScreen._amber;
      case VolumeZone.approachingMrv:
        return const Color(0xFFFB923C);
      case VolumeZone.overMrv:
        return const Color(0xFFEF4444);
    }
  }

  String _zoneLabel(VolumeZone zone) {
    switch (zone) {
      case VolumeZone.belowMev:
        return 'Below MEV';
      case VolumeZone.maintainingToMev:
        return 'Building to MEV';
      case VolumeZone.optimalMav:
        return 'Optimal MAV';
      case VolumeZone.approachingMrv:
        return 'High / Near MRV';
      case VolumeZone.overMrv:
        return 'Over MRV';
    }
  }

  String _formatSets(num value) {
    final d = value.toDouble();
    if ((d - d.roundToDouble()).abs() < 0.05) {
      return d.toStringAsFixed(0);
    }
    return d.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final zoneColor = _zoneColor(summary.zone);
    final lm = summary.landmark;
    final maxScale = (lm.mrv.toDouble() * 1.15).clamp(10.0, 40.0);

    double fraction(num v) => (v.toDouble() / maxScale).clamp(0.0, 1.0);

    return Material(
      color: VolumeScreen._bgCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      summary.muscle.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: VolumeScreen._textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatSets(summary.sets)} sets',
                    softWrap: false,
                    style: TextStyle(
                      color: zoneColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: zoneColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _zoneLabel(summary.zone),
                      softWrap: false,
                      style: TextStyle(
                        color: zoneColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 20,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final fillW = w * fraction(summary.sets);
                    final mevX = w * fraction(lm.mev);
                    final mavLowX = w * fraction(lm.mavLow);
                    final mavHighX = w * fraction(lm.mavHigh);
                    final mrvX = w * fraction(lm.mrv);

                    return Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 10,
                          width: w,
                          decoration: BoxDecoration(
                            color: VolumeScreen._bgTrack,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        Positioned(
                          left: mavLowX.clamp(0.0, w),
                          width: (mavHighX - mavLowX).clamp(2.0, w),
                          child: Container(
                            height: 10,
                            color: VolumeScreen._amber.withValues(alpha: 0.16),
                          ),
                        ),
                        Container(
                          height: 10,
                          width: fillW,
                          decoration: BoxDecoration(
                            color: zoneColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        _ThresholdTick(x: mevX, color: Colors.white54),
                        _ThresholdTick(x: mrvX, color: const Color(0xFFEF4444)),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'MEV ${_formatSets(lm.mev)} · MAV ${_formatSets(lm.mavLow)}–${_formatSets(lm.mavHigh)} · MRV ${_formatSets(lm.mrv)}',
                style: const TextStyle(
                  color: VolumeScreen._textMuted,
                  fontSize: 11,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThresholdTick extends StatelessWidget {
  const _ThresholdTick({required this.x, required this.color});

  final double x;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: (x - 1).clamp(0.0, double.infinity),
      child: Container(width: 2, height: 18, color: color),
    );
  }
}
