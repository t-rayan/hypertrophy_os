import 'dart:async';
import 'package:flutter/foundation.dart';

class RestTimerState {
  const RestTimerState({
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.isRunning,
  });

  const RestTimerState.idle()
    : totalSeconds = 0,
      remainingSeconds = 0,
      isRunning = false;

  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;

  bool get isActive => remainingSeconds > 0 || isRunning;

  double get progress {
    if (totalSeconds <= 0) return 0;
    return (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final safe = remainingSeconds < 0 ? 0 : remainingSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  RestTimerState copyWith({
    int? totalSeconds,
    int? remainingSeconds,
    bool? isRunning,
  }) {
    return RestTimerState(
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
    );
  }
}

class RestTimerNotifier extends ChangeNotifier {
  Timer? _ticker;
  RestTimerState _state = const RestTimerState.idle();

  RestTimerState get state => _state;

  void startRest({int seconds = 120}) {
    final duration = seconds <= 0 ? 60 : seconds;
    _cancelTicker();
    _state = RestTimerState(
      totalSeconds: duration,
      remainingSeconds: duration,
      isRunning: true,
    );
    _startTicker();
    notifyListeners();
  }

  void adjustSeconds(int delta) {
    if (!_state.isActive) return;
    final nextRemaining = _state.remainingSeconds + delta;
    if (nextRemaining <= 0) {
      skip();
      return;
    }
    final nextTotal = nextRemaining > _state.totalSeconds
        ? nextRemaining
        : _state.totalSeconds;
    _state = _state.copyWith(
      totalSeconds: nextTotal,
      remainingSeconds: nextRemaining,
    );
    notifyListeners();
  }

  void skip() {
    _cancelTicker();
    _state = const RestTimerState.idle();
    notifyListeners();
  }

  void _startTicker() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_state.isRunning) return;
      final next = _state.remainingSeconds - 1;
      if (next <= 0) {
        skip();
      } else {
        _state = _state.copyWith(remainingSeconds: next);
        notifyListeners();
      }
    });
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _cancelTicker();
    super.dispose();
  }
}
