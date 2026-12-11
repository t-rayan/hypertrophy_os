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

class CompletedSetInput {
  final double weightKg;
  final int reps;
  final int rir;
  final bool isEffectiveSet;

  const CompletedSetInput({
    required this.weightKg,
    required this.reps,
    required this.rir,
    required this.isEffectiveSet,
  });
}

class CompletedExerciseInput {
  final String exerciseName;
  final List<CompletedSetInput> sets;

  const CompletedExerciseInput({
    required this.exerciseName,
    required this.sets,
  });
}

class WorkoutSessionHistoryItem {
  final String sessionId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final bool isDeload;
  final int totalSets;
  final int effectiveSets;
  final double totalTonnageKg;
  final List<String> exerciseNames;

  const WorkoutSessionHistoryItem({
    required this.sessionId,
    required this.startedAt,
    required this.completedAt,
    required this.isDeload,
    required this.totalSets,
    required this.effectiveSets,
    required this.totalTonnageKg,
    required this.exerciseNames,
  });
}

class UnfinishedSessionSummary {
  final String sessionId;
  final DateTime startedAt;
  final bool isDeload;
  final int totalSets;
  final int effectiveSets;
  final List<String> exerciseNames;

  const UnfinishedSessionSummary({
    required this.sessionId,
    required this.startedAt,
    required this.isDeload,
    required this.totalSets,
    required this.effectiveSets,
    required this.exerciseNames,
  });
}

class _SessionAccumulator {
  _SessionAccumulator({
    required this.sessionId,
    required this.startedAt,
    required this.completedAt,
    required this.isDeload,
  });

  final String sessionId;
  final DateTime startedAt;
  final DateTime? completedAt;
  final bool isDeload;
  final Map<String, String> exerciseOrder = {};
  int totalSets = 0;
  int effectiveSets = 0;
  double totalTonnageKg = 0.0;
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

  Future<String> saveCompletedWorkout({
    DateTime? startedAt,
    bool isDeload = false,
    required List<CompletedExerciseInput> exercises,
  }) async {
    return _db.transaction(() async {
      final sessionTime = startedAt ?? DateTime.now();
      final sessionId = await startSession(
        startedAt: sessionTime,
        isDeload: isDeload,
      );

      final allExercises = await _db.select(_db.exercises).get();
      final byLowerName = <String, Exercise>{
        for (final ex in allExercises) ex.name.trim().toLowerCase(): ex,
      };

      var sortOrder = 0;
      for (final exBlock in exercises) {
        final matched =
            byLowerName[exBlock.exerciseName.trim().toLowerCase()] ??
            (allExercises.isNotEmpty ? allExercises.first : null);

        String exerciseId;
        if (matched != null) {
          exerciseId = matched.id;
        } else {
          exerciseId = 'ex_${_uuid.v4()}';
          await _db
              .into(_db.exercises)
              .insert(
                ExercisesCompanion.insert(
                  id: exerciseId,
                  name: exBlock.exerciseName,
                  primaryMuscleKey: MuscleGroup.chest.name,
                  secondaryMultipliersJson: Value(
                    jsonEncode(<String, double>{}),
                  ),
                  defaultRepMin: const Value(8),
                  defaultRepMax: const Value(12),
                  defaultIncrementKg: const Value(2.5),
                  isCustom: const Value(true),
                ),
              );
        }

        final sessionExerciseId = await addExerciseToSession(
          sessionId: sessionId,
          exerciseId: exerciseId,
          sortOrder: sortOrder++,
        );

        for (var i = 0; i < exBlock.sets.length; i++) {
          final s = exBlock.sets[i];
          await logSet(
            sessionExerciseId: sessionExerciseId,
            setNumber: i + 1,
            weightKg: s.weightKg,
            reps: s.reps,
            rir: s.rir,
            isWarmup: !s.isEffectiveSet,
            loggedAt: DateTime.now(),
          );
        }
      }

      await (_db.update(
        _db.workoutSessions,
      )..where((t) => t.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          status: const Value('completed'),
          completedAt: Value(DateTime.now()),
        ),
      );

      return sessionId;
    });
  }

  Stream<List<WorkoutSessionHistoryItem>> watchWorkoutHistory() {
    final query =
        _db.select(_db.workoutSessions).join([
            leftOuterJoin(
              _db.sessionExercises,
              _db.sessionExercises.sessionId.equalsExp(_db.workoutSessions.id),
            ),
            leftOuterJoin(
              _db.exercises,
              _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
            ),
            leftOuterJoin(
              _db.loggedSets,
              _db.loggedSets.sessionExerciseId.equalsExp(
                _db.sessionExercises.id,
              ),
            ),
          ])
          ..where(
            _db.workoutSessions.status.equals('completed') |
                _db.workoutSessions.completedAt.isNotNull(),
          )
          ..orderBy([
            OrderingTerm.desc(_db.workoutSessions.startedAt),
            OrderingTerm.asc(_db.sessionExercises.sortOrder),
            OrderingTerm.asc(_db.loggedSets.setNumber),
          ]);

    return query.watch().map((rows) {
      final grouped = <String, _SessionAccumulator>{};

      for (final row in rows) {
        final session = row.readTable(_db.workoutSessions);
        final se = row.readTableOrNull(_db.sessionExercises);
        final exercise = row.readTableOrNull(_db.exercises);
        final setRow = row.readTableOrNull(_db.loggedSets);

        final acc = grouped.putIfAbsent(
          session.id,
          () => _SessionAccumulator(
            sessionId: session.id,
            startedAt: session.startedAt,
            completedAt: session.completedAt,
            isDeload: session.isDeload,
          ),
        );

        if (se != null && exercise != null) {
          acc.exerciseOrder.putIfAbsent(se.id, () => exercise.name);
        }

        if (setRow != null) {
          acc.totalSets += 1;
          if (!setRow.isWarmup) {
            acc.effectiveSets += 1;
          }
          acc.totalTonnageKg += setRow.weightKg * setRow.reps;
        }
      }

      return [
        for (final acc in grouped.values)
          WorkoutSessionHistoryItem(
            sessionId: acc.sessionId,
            startedAt: acc.startedAt,
            completedAt: acc.completedAt,
            isDeload: acc.isDeload,
            totalSets: acc.totalSets,
            effectiveSets: acc.effectiveSets,
            totalTonnageKg: acc.totalTonnageKg,
            exerciseNames: acc.exerciseOrder.values.toList(),
          ),
      ];
    });
  }

  Future<UnfinishedSessionSummary?> getLatestUnfinishedSession() async {
    final rows =
        await (_db.select(_db.workoutSessions).join([
                leftOuterJoin(
                  _db.sessionExercises,
                  _db.sessionExercises.sessionId.equalsExp(
                    _db.workoutSessions.id,
                  ),
                ),
                leftOuterJoin(
                  _db.exercises,
                  _db.exercises.id.equalsExp(_db.sessionExercises.exerciseId),
                ),
                leftOuterJoin(
                  _db.loggedSets,
                  _db.loggedSets.sessionExerciseId.equalsExp(
                    _db.sessionExercises.id,
                  ),
                ),
              ])
              ..where(
                _db.workoutSessions.status.equals('in_progress') &
                    _db.workoutSessions.completedAt.isNull(),
              )
              ..orderBy([
                OrderingTerm.desc(_db.workoutSessions.startedAt),
                OrderingTerm.asc(_db.sessionExercises.sortOrder),
                OrderingTerm.asc(_db.loggedSets.setNumber),
              ]))
            .get();

    if (rows.isEmpty) return null;

    final firstSession = rows.first.readTable(_db.workoutSessions);
    final exerciseOrder = <String, String>{};
    var totalSets = 0;
    var effectiveSets = 0;

    for (final row in rows) {
      final session = row.readTable(_db.workoutSessions);
      if (session.id != firstSession.id) continue;

      final se = row.readTableOrNull(_db.sessionExercises);
      final ex = row.readTableOrNull(_db.exercises);
      final setRow = row.readTableOrNull(_db.loggedSets);

      if (se != null && ex != null) {
        exerciseOrder.putIfAbsent(se.id, () => ex.name);
      }
      if (setRow != null) {
        totalSets += 1;
        if (!setRow.isWarmup) {
          effectiveSets += 1;
        }
      }
    }

    return UnfinishedSessionSummary(
      sessionId: firstSession.id,
      startedAt: firstSession.startedAt,
      isDeload: firstSession.isDeload,
      totalSets: totalSets,
      effectiveSets: effectiveSets,
      exerciseNames: exerciseOrder.values.toList(),
    );
  }

  Future<void> discardSession(String sessionId) async {
    await (_db.delete(
      _db.workoutSessions,
    )..where((t) => t.id.equals(sessionId))).go();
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

  Future<ProgressionRecommendation> getProgressionForExerciseName(
    String exerciseName, {
    required List<SetRecord> sessionSets,
  }) async {
    final normalized = exerciseName.trim().toLowerCase();
    final allExercises = await _db.select(_db.exercises).get();
    Exercise? exRow;
    for (final candidate in allExercises) {
      if (candidate.name.trim().toLowerCase() == normalized) {
        exRow = candidate;
        break;
      }
    }

    final targetRepMin = exRow?.defaultRepMin ?? 8;
    final targetRepMax = exRow?.defaultRepMax ?? 12;
    final incrementKg = exRow?.defaultIncrementKg ?? 2.5;

    List<SetRecord> sets = sessionSets;
    if (exRow != null) {
      final setRows =
          await (_db.select(_db.loggedSets).join([
                  innerJoin(
                    _db.sessionExercises,
                    _db.sessionExercises.id.equalsExp(
                      _db.loggedSets.sessionExerciseId,
                    ),
                  ),
                ])
                ..where(_db.sessionExercises.exerciseId.equals(exRow.id))
                ..orderBy([OrderingTerm.desc(_db.loggedSets.loggedAt)]))
              .get();

      if (setRows.isNotEmpty) {
        sets = setRows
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
      }
    }

    return ProgressionEngine.evaluateNextSession(
      lastSessionSets: sets,
      targetRepMin: targetRepMin,
      targetRepMax: targetRepMax,
      incrementKg: incrementKg,
    );
  }
}
