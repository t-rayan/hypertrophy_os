import 'package:flutter/foundation.dart';
import '../data/repositories/workout_repository.dart';

class LoggedSetEntry {
  const LoggedSetEntry({
    required this.id,
    required this.weightKg,
    required this.reps,
    required this.rir,
    required this.isEffectiveSet,
    this.isCompleted = false,
  });

  final String id;
  final double weightKg;
  final int reps;
  final int rir;
  final bool isEffectiveSet;
  final bool isCompleted;

  LoggedSetEntry copyWith({
    double? weightKg,
    int? reps,
    int? rir,
    bool? isEffectiveSet,
    bool? isCompleted,
  }) {
    return LoggedSetEntry(
      id: id,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      rir: rir ?? this.rir,
      isEffectiveSet: isEffectiveSet ?? this.isEffectiveSet,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class WorkoutExerciseBlock {
  const WorkoutExerciseBlock({
    required this.id,
    required this.exerciseName,
    required this.primaryMuscleLabel,
    this.sets = const [],
  });

  final String id;
  final String exerciseName;
  final String primaryMuscleLabel;
  final List<LoggedSetEntry> sets;

  int get effectiveSetsCount => sets.where((s) => s.isEffectiveSet).length;

  double get totalVolumeKg =>
      sets.fold(0.0, (sum, s) => sum + (s.weightKg * s.reps));

  WorkoutExerciseBlock copyWith({
    String? exerciseName,
    String? primaryMuscleLabel,
    List<LoggedSetEntry>? sets,
  }) {
    return WorkoutExerciseBlock(
      id: id,
      exerciseName: exerciseName ?? this.exerciseName,
      primaryMuscleLabel: primaryMuscleLabel ?? this.primaryMuscleLabel,
      sets: sets ?? this.sets,
    );
  }
}

class CompletedWorkoutPayload {
  const CompletedWorkoutPayload({
    required this.startedAt,
    required this.exercises,
  });

  final DateTime? startedAt;
  final List<CompletedExerciseInput> exercises;
}

class ActiveWorkoutController extends ChangeNotifier {
  static const List<MapEntry<String, String>> starterExercises = [
    MapEntry('Barbell Bench Press', 'Chest'),
    MapEntry('Incline Dumbbell Press', 'Chest'),
    MapEntry('Lat Pulldown', 'Lats'),
    MapEntry('Cable Row', 'Upper Back'),
    MapEntry('Hack Squat', 'Quads'),
    MapEntry('Romanian Deadlift', 'Hamstrings'),
    MapEntry('Seated Dumbbell Press', 'Front Delts'),
    MapEntry('Cable Lateral Raise', 'Side Delts'),
    MapEntry('Skull Crusher', 'Triceps'),
    MapEntry('Barbell Curl', 'Biceps'),
  ];

  bool _isSessionActive = false;
  String _sessionTitle = 'Hypertrophy Session';
  DateTime? _startedAt;
  final List<WorkoutExerciseBlock> _exercises = [];

  bool get isSessionActive => _isSessionActive;
  String get sessionTitle => _sessionTitle;
  DateTime? get startedAt => _startedAt;
  List<WorkoutExerciseBlock> get exercises => List.unmodifiable(_exercises);

  int get totalSetsCount =>
      _exercises.fold(0, (sum, ex) => sum + ex.sets.length);

  int get totalEffectiveSetsCount =>
      _exercises.fold(0, (sum, ex) => sum + ex.effectiveSetsCount);

  double get totalVolumeKg =>
      _exercises.fold(0.0, (sum, ex) => sum + ex.totalVolumeKg);

  void startSession({String title = 'Hypertrophy Session'}) {
    _sessionTitle = title.trim().isEmpty ? 'Hypertrophy Session' : title.trim();
    _startedAt = DateTime.now();
    _isSessionActive = true;
    notifyListeners();
  }

  void addExercise({
    required String exerciseName,
    required String primaryMuscleLabel,
  }) {
    if (!_isSessionActive) {
      startSession();
    }
    final block = WorkoutExerciseBlock(
      id: '${DateTime.now().microsecondsSinceEpoch}_${_exercises.length}',
      exerciseName: exerciseName,
      primaryMuscleLabel: primaryMuscleLabel,
      sets: const [],
    );
    _exercises.add(block);
    notifyListeners();
  }

  void removeExercise(String exerciseBlockId) {
    _exercises.removeWhere((e) => e.id == exerciseBlockId);
    notifyListeners();
  }

  void addSet({
    required String exerciseBlockId,
    required double weightKg,
    required int reps,
    int rir = 2,
    bool isEffectiveSet = true,
    bool isCompleted = false,
  }) {
    final index = _exercises.indexWhere((e) => e.id == exerciseBlockId);
    if (index == -1) return;

    final current = _exercises[index];
    final previous = current.sets.isNotEmpty ? current.sets.last : null;
    final newSet = LoggedSetEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}_${current.sets.length}',
      weightKg: weightKg > 0 ? weightKg : (previous?.weightKg ?? 20.0),
      reps: reps > 0 ? reps : (previous?.reps ?? 10),
      rir: rir.clamp(0, 10),
      isEffectiveSet: isEffectiveSet,
      isCompleted: isCompleted,
    );

    _exercises[index] = current.copyWith(sets: [...current.sets, newSet]);
    notifyListeners();
  }

  bool toggleSetCompleted(String exerciseBlockId, String setId) {
    final exIndex = _exercises.indexWhere((e) => e.id == exerciseBlockId);
    if (exIndex == -1) return false;

    final ex = _exercises[exIndex];
    var nowCompleted = false;
    final updatedSets = ex.sets.map((s) {
      if (s.id != setId) return s;
      nowCompleted = !s.isCompleted;
      return s.copyWith(isCompleted: nowCompleted);
    }).toList();

    _exercises[exIndex] = ex.copyWith(sets: updatedSets);
    notifyListeners();
    return nowCompleted;
  }

  void toggleSetEffective(String exerciseBlockId, String setId) {
    final exIndex = _exercises.indexWhere((e) => e.id == exerciseBlockId);
    if (exIndex == -1) return;

    final ex = _exercises[exIndex];
    final updatedSets = ex.sets.map((s) {
      if (s.id != setId) return s;
      return s.copyWith(isEffectiveSet: !s.isEffectiveSet);
    }).toList();

    _exercises[exIndex] = ex.copyWith(sets: updatedSets);
    notifyListeners();
  }

  void removeSet(String exerciseBlockId, String setId) {
    final exIndex = _exercises.indexWhere((e) => e.id == exerciseBlockId);
    if (exIndex == -1) return;

    final ex = _exercises[exIndex];
    final updatedSets = ex.sets.where((s) => s.id != setId).toList();
    _exercises[exIndex] = ex.copyWith(sets: updatedSets);
    notifyListeners();
  }

  CompletedWorkoutPayload buildCompletedPayload() {
    return CompletedWorkoutPayload(
      startedAt: _startedAt,
      exercises: [
        for (final ex in _exercises)
          CompletedExerciseInput(
            exerciseName: ex.exerciseName,
            sets: [
              for (final s in ex.sets)
                CompletedSetInput(
                  weightKg: s.weightKg,
                  reps: s.reps,
                  rir: s.rir,
                  isEffectiveSet: s.isEffectiveSet,
                ),
            ],
          ),
      ],
    );
  }

  void finishAndResetSession() {
    _isSessionActive = false;
    _startedAt = null;
    _exercises.clear();
    notifyListeners();
  }
}
