import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../domain/calculators/progression_engine.dart';
import '../../domain/calculators/volume_calculator.dart';
import '../../domain/models/muscle_group.dart';
import '../../domain/models/set_record.dart';
import '../database/app_database.dart';

class MuscleVolumeSummary {
  final MuscleGroup muscle;
  final double sets;
  final VolumeLandmark landmark;
  final VolumeZone zone;

  const MuscleVolumeSummary({
    required this.muscle,
    required this.sets,
    required this.landmark,
    required this.zone,
  });
}

class WorkoutRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  WorkoutRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  MuscleGroup? _parseMuscleKey(String key) {
    for (final m in MuscleGroup.values) {
      if (m.name == key) return m;
    }
    return null;
  }

  ExerciseMuscleMapping _mapExercise(Exercise row) {
    final primary = _parseMuscleKey(row.primaryMuscleKey) ?? MuscleGroup.chest;
    final decoded = jsonDecode(row.secondaryMultipliersJson);
    final secondary = <MuscleGroup, double>{};

    if (decoded is Map<String, dynamic>) {
      for (final entry in decoded.entries) {
        final muscle = _parseMuscleKey(entry.key);
        final mult = (entry.value as num?)?.toDouble();
        if (muscle != null && mult != null && mult > 0) {
          secondary[muscle] = mult;
        }
      }
    }

    return ExerciseMuscleMapping(
      primaryMuscle: primary,
      secondaryMultipliers: secondary,
    );
  }

  Future<String> startSession({
    DateTime? startedAt,
    bool isDeload = false,
  }) async {
    final id = 'sess_${_uuid.v4()}';
    await _db
        .into(_db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: id,
            startedAt: startedAt ?? DateTime.now(),
            isDeload: Value(isDeload),
          ),
        );
    return id;
  }

  Future<String> addExerciseToSession({
    required String sessionId,
    required String exerciseId,
    required int sortOrder,
  }) async {
    final id = 'se_${_uuid.v4()}';
    await _db
        .into(_db.sessionExercises)
        .insert(
          SessionExercisesCompanion.insert(
            id: id,
            sessionId: sessionId,
            exerciseId: exerciseId,
            sortOrder: sortOrder,
          ),
        );
    return id;
  }

  Future<String> logSet({
    required String sessionExerciseId,
    required int setNumber,
    required double weightKg,
    required int reps,
    int? rir,
    bool isWarmup = false,
    DateTime? loggedAt,
  }) async {
    final id = 'set_${_uuid.v4()}';
    await _db
        .into(_db.loggedSets)
        .insert(
          LoggedSetsCompanion.insert(
            id: id,
            sessionExerciseId: sessionExerciseId,
            setNumber: setNumber,
            weightKg: weightKg,
            reps: reps,
            rir: Value(rir),
            isWarmup: Value(isWarmup),
            loggedAt: loggedAt ?? DateTime.now(),
          ),
        );
    return id;
  }

  /// Computes weekly fractional sets and volume zone for all 14 muscles
  /// for sets logged from [weekStart] (inclusive) to [weekEnd] (exclusive).
  Future<List<MuscleVolumeSummary>> getWeeklyVolumeSummary({
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    final landmarkRows = await _db.select(_db.muscleLandmarks).get();
    final landmarksByMuscle = <MuscleGroup, VolumeLandmark>{
      for (final m in MuscleGroup.values) m: m.defaultLandmark,
    };
    for (final row in landmarkRows) {
      final muscle = _parseMuscleKey(row.muscleKey);
      if (muscle != null) {
        landmarksByMuscle[muscle] = VolumeLandmark(
          mev: row.mev,
          mavLow: row.mavLow,
          mavHigh: row.mavHigh,
          mrv: row.mrv,
        );
      }
    }

    final totals = <MuscleGroup, double>{
      for (final m in MuscleGroup.values) m: 0.0,
    };

    final query =
        _db.select(_db.loggedSets).join([
          innerJoin(
            _db.sessionExercises,
            _db.sessionExercises.id.equalsExp(_db.loggedSets.sessionExerciseId),
          ),
          innerJoin(
            _db.exercises,
            _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
          ),
        ])..where(
          _db.loggedSets.loggedAt.isBiggerOrEqualValue(weekStart) &
              _db.loggedSets.loggedAt.isSmallerThanValue(weekEnd),
        );

    final rows = await query.get();

    // Group logged sets by sessionExerciseId so each exercise's sets are
    // evaluated together with its ExerciseMuscleMapping.
    final setsBySessionExercise = <String, List<SetRecord>>{};
    final mappingBySessionExercise = <String, ExerciseMuscleMapping>{};

    for (final row in rows) {
      final setRow = row.readTable(_db.loggedSets);
      final seRow = row.readTable(_db.sessionExercises);
      final exRow = row.readTable(_db.exercises);

      mappingBySessionExercise[seRow.id] = _mapExercise(exRow);
      setsBySessionExercise
          .putIfAbsent(seRow.id, () => [])
          .add(
            SetRecord(
              weightKg: setRow.weightKg,
              reps: setRow.reps,
              rir: setRow.rir,
              isWarmup: setRow.isWarmup,
            ),
          );
    }

    for (final entry in setsBySessionExercise.entries) {
      final mapping = mappingBySessionExercise[entry.key];
      if (mapping == null) continue;
      final contribution = VolumeCalculator.calculateExerciseVolume(
        sets: entry.value,
        mapping: mapping,
      );
      for (final muscle in MuscleGroup.values) {
        totals[muscle] =
            (totals[muscle] ?? 0.0) + (contribution[muscle] ?? 0.0);
      }
    }

    return [
      for (final muscle in MuscleGroup.values)
        () {
          final sets = totals[muscle] ?? 0.0;
          final lm = landmarksByMuscle[muscle] ?? muscle.defaultLandmark;
          return MuscleVolumeSummary(
            muscle: muscle,
            sets: sets,
            landmark: lm,
            zone: VolumeCalculator.classifyVolumeZone(
              weeklySets: sets,
              landmark: lm,
            ),
          );
        }(),
    ];
  }

  Future<ProgressionRecommendation> getProgressionForExercise(
    String exerciseId,
  ) async {
    final exRow = await (_db.select(
      _db.exercises,
    )..where((t) => t.id.equals(exerciseId))).getSingle();

    final setRows =
        await (_db.select(_db.loggedSets).join([
                innerJoin(
                  _db.sessionExercises,
                  _db.sessionExercises.id.equalsExp(
                    _db.loggedSets.sessionExerciseId,
                  ),
                ),
              ])
              ..where(_db.sessionExercises.exerciseId.equals(exerciseId))
              ..orderBy([OrderingTerm.desc(_db.loggedSets.loggedAt)]))
            .get();

    final sets = setRows
        .map((r) => r.readTable(_db.loggedSets))
        .map(
          (s) => SetRecord(
            weightKg: s.weightKg,
            reps: s.reps,
            rir: s.rir,
            isWarmup: s.isWarmup,
          ),
        )
        .toList()
        .reversed
        .toList();

    return ProgressionEngine.evaluateNextSession(
      lastSessionSets: sets,
      targetRepMin: exRow.defaultRepMin,
      targetRepMax: exRow.defaultRepMax,
      incrementKg: exRow.defaultIncrementKg,
    );
  }
}
