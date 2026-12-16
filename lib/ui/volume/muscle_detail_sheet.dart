import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/providers.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/models/muscle_group.dart';

class MuscleDetailSheet extends ConsumerStatefulWidget {
  const MuscleDetailSheet({super.key, required this.summary});

  final MuscleVolumeSummary summary;

  static const Color _bgSheet = Color(0xFF141210);
  static const Color _bgCard = Color(0xFF1E1B18);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFFF9FAFB);
  static const Color _textMuted = Color(0xFF9CA3AF);

  @override
  ConsumerState<MuscleDetailSheet> createState() => _MuscleDetailSheetState();
}

class _MuscleDetailSheetState extends ConsumerState<MuscleDetailSheet> {
  late double _mev;
  late double _mavLow;
  late double _mavHigh;
  late double _mrv;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadFromLandmark(
      mev: widget.summary.landmark.mev,
      mavLow: widget.summary.landmark.mavLow,
      mavHigh: widget.summary.landmark.mavHigh,
      mrv: widget.summary.landmark.mrv,
    );
  }

  void _loadFromLandmark({
    required int mev,
    required int mavLow,
    required int mavHigh,
    required int mrv,
  }) {
    _mev = mev.toDouble().clamp(0.0, 30.0);
    _mavLow = mavLow.toDouble().clamp(_mev, 32.0);
    _mavHigh = mavHigh.toDouble().clamp(_mavLow, 35.0);
    _mrv = mrv.toDouble().clamp(_mavHigh, 40.0);
  }

  String _formatSets(num value) {
    final d = value.toDouble();
    if ((d - d.roundToDouble()).abs() < 0.05) {
      return d.toStringAsFixed(0);
    }
    return d.toStringAsFixed(1);
  }

  Future<void> _saveLandmarks() async {
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(workoutRepositoryProvider);
      await repo.saveMuscleLandmark(
        muscle: widget.summary.muscle,
        mev: _mev.round(),
        mavLow: _mavLow.round(),
        mavHigh: _mavHigh.round(),
        mrv: _mrv.round(),
      );
      ref.invalidate(microcycleVolumeProvider);
      ref.invalidate(currentWeekVolumeProvider);
      ref.invalidate(muscleVolumeBreakdownProvider(widget.summary.muscle));
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _resetToDefaults() async {
    final defaults = widget.summary.muscle.defaultLandmark;
    setState(() {
      _isSaving = true;
      _loadFromLandmark(
        mev: defaults.mev,
        mavLow: defaults.mavLow,
        mavHigh: defaults.mavHigh,
        mrv: defaults.mrv,
      );
    });
    try {
      final repo = ref.read(workoutRepositoryProvider);
      await repo.resetMuscleLandmark(widget.summary.muscle);
      ref.invalidate(microcycleVolumeProvider);
      ref.invalidate(currentWeekVolumeProvider);
      ref.invalidate(muscleVolumeBreakdownProvider(widget.summary.muscle));
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final breakdownAsync = ref.watch(
      muscleVolumeBreakdownProvider(widget.summary.muscle),
    );

    return Container(
      decoration: const BoxDecoration(
        color: MuscleDetailSheet._bgSheet,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.summary.muscle.displayName,
                      style: const TextStyle(
                        color: MuscleDetailSheet._textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${_formatSets(widget.summary.sets)} eff. sets',
                      style: const TextStyle(
                        color: MuscleDetailSheet._amber,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Exercise Volume Breakdown',
                  style: TextStyle(
                    color: MuscleDetailSheet._textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                breakdownAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: MuscleDetailSheet._amber,
                      ),
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Could not load breakdown: $err',
                      style: const TextStyle(
                        color: MuscleDetailSheet._textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: MuscleDetailSheet._bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'No effective sets logged for this muscle in the selected 7-day window.',
                          style: TextStyle(
                            color: MuscleDetailSheet._textMuted,
                            fontSize: 13,
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        for (final item in items)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: MuscleDetailSheet._bgCard,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.exerciseName,
                                        style: const TextStyle(
                                          color: MuscleDetailSheet._textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.isPrimary
                                            ? 'Direct (${item.multiplier.toStringAsFixed(1)}x) · ${item.effectiveSetsLogged} sets logged'
                                            : 'Secondary (${item.multiplier.toStringAsFixed(1)}x) · ${item.effectiveSetsLogged} sets logged',
                                        style: const TextStyle(
                                          color: MuscleDetailSheet._textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '+${_formatSets(item.contributedSets)} sets',
                                  style: TextStyle(
                                    color: item.isPrimary
                                        ? MuscleDetailSheet._amber
                                        : const Color(0xFF60A5FA),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Volume Landmarks (Weekly Sets)',
                      style: TextStyle(
                        color: MuscleDetailSheet._textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton(
                      onPressed: _isSaving ? null : _resetToDefaults,
                      style: TextButton.styleFrom(
                        foregroundColor: MuscleDetailSheet._textMuted,
                      ),
                      child: const Text('Reset Default'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _LandmarkSliderRow(
                  label: 'MEV',
                  subtitle: 'Minimum effective dose',
                  value: _mev,
                  min: 0,
                  max: 30,
                  divisions: 30,
                  onChanged: (v) {
                    setState(() {
                      _mev = v;
                      if (_mavLow < _mev) _mavLow = _mev;
                      if (_mavHigh < _mavLow) _mavHigh = _mavLow;
                      if (_mrv < _mavHigh) _mrv = _mavHigh;
                    });
                  },
                ),
                _LandmarkSliderRow(
                  label: 'MAV Low',
                  subtitle: 'Lower optimal growth range',
                  value: _mavLow,
                  min: 0,
                  max: 32,
                  divisions: 32,
                  onChanged: (v) {
                    setState(() {
                      _mavLow = v;
                      if (_mev > _mavLow) _mev = _mavLow;
                      if (_mavHigh < _mavLow) _mavHigh = _mavLow;
                      if (_mrv < _mavHigh) _mrv = _mavHigh;
                    });
                  },
                ),
                _LandmarkSliderRow(
                  label: 'MAV High',
                  subtitle: 'Upper optimal growth range',
                  value: _mavHigh,
                  min: 0,
                  max: 35,
                  divisions: 35,
                  onChanged: (v) {
                    setState(() {
                      _mavHigh = v;
                      if (_mavLow > _mavHigh) _mavLow = _mavHigh;
                      if (_mev > _mavLow) _mev = _mavLow;
                      if (_mrv < _mavHigh) _mrv = _mavHigh;
                    });
                  },
                ),
                _LandmarkSliderRow(
                  label: 'MRV',
                  subtitle: 'Maximum recoverable volume',
                  value: _mrv,
                  min: 2,
                  max: 40,
                  divisions: 38,
                  onChanged: (v) {
                    setState(() {
                      _mrv = v;
                      if (_mavHigh > _mrv) _mavHigh = _mrv;
                      if (_mavLow > _mavHigh) _mavLow = _mavHigh;
                      if (_mev > _mavLow) _mev = _mavLow;
                    });
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveLandmarks,
                    style: FilledButton.styleFrom(
                      backgroundColor: MuscleDetailSheet._amber,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Text(
                            'Save Landmarks',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LandmarkSliderRow extends StatelessWidget {
  const _LandmarkSliderRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: MuscleDetailSheet._bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: MuscleDetailSheet._textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: MuscleDetailSheet._textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              Text(
                '${value.round()} sets',
                style: const TextStyle(
                  color: MuscleDetailSheet._amber,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: MuscleDetailSheet._amber,
            inactiveColor: Colors.white12,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
