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

class MuscleExerciseContribution {
  final String exerciseId;
  final String exerciseName;
  final bool isPrimary;
  final double multiplier;
  final int effectiveSetsLogged;
  final double contributedSets;

  const MuscleExerciseContribution({
    required this.exerciseId,
    required this.exerciseName,
    required this.isPrimary,
    required this.multiplier,
    required this.effectiveSetsLogged,
    required this.contributedSets,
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

class _ExerciseContributionAcc {
  _ExerciseContributionAcc({
    required this.exerciseId,
    required this.exerciseName,
    required this.isPrimary,
    required this.multiplier,
  });

  final String exerciseId;
  final String exerciseName;
  final bool isPrimary;
  final double multiplier;
  int effectiveSetsLogged = 0;
  double contributedSets = 0.0;
}

class _SeedExerciseSpec {
  const _SeedExerciseSpec({
    required this.name,
    required this.primaryMuscle,
    required this.secondaryMultipliers,
    required this.baseWeightKg,
    required this.incrementKg,
    required this.repMin,
    required this.repMax,
    required this.baseWorkingSets,
  });

  final String name;
  final MuscleGroup primaryMuscle;
  final Map<MuscleGroup, double> secondaryMultipliers;
  final double baseWeightKg;
  final double incrementKg;
  final int repMin;
  final int repMax;
  final int baseWorkingSets;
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
            loggedAt: sessionTime,
          );
        }
      }

      await (_db.update(
        _db.workoutSessions,
      )..where((t) => t.id.equals(sessionId))).write(
        WorkoutSessionsCompanion(
          status: const Value('completed'),
          completedAt: Value(sessionTime.add(const Duration(minutes: 55))),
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
    await deleteSession(sessionId);
  }

  Future<void> deleteSession(String sessionId) async {
    await _db.transaction(() async {
      final seRows = await (_db.select(
        _db.sessionExercises,
      )..where((t) => t.sessionId.equals(sessionId))).get();
      final seIds = seRows.map((e) => e.id).toList();

      if (seIds.isNotEmpty) {
        await (_db.delete(
          _db.loggedSets,
        )..where((t) => t.sessionExerciseId.isIn(seIds))).go();
      }

      await (_db.delete(
        _db.sessionExercises,
      )..where((t) => t.sessionId.equals(sessionId))).go();

      await (_db.delete(
        _db.workoutSessions,
      )..where((t) => t.id.equals(sessionId))).go();
    });
  }

  Future<void> clearAllWorkoutHistory() async {
    await _db.transaction(() async {
      await _db.delete(_db.loggedSets).go();
      await _db.delete(_db.sessionExercises).go();
      await _db.delete(_db.workoutSessions).go();
    });
  }

  Future<int> seedMesocycleData({
    int weeks = 6,
    bool replaceExisting = true,
  }) async {
    final pushDay = <_SeedExerciseSpec>[
      const _SeedExerciseSpec(
        name: 'Barbell Bench Press',
        primaryMuscle: MuscleGroup.chest,
        secondaryMultipliers: {
          MuscleGroup.anteriorDelts: 0.5,
          MuscleGroup.triceps: 0.5,
        },
        baseWeightKg: 75.0,
        incrementKg: 2.5,
        repMin: 6,
        repMax: 10,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'Incline Dumbbell Press',
        primaryMuscle: MuscleGroup.chest,
        secondaryMultipliers: {
          MuscleGroup.anteriorDelts: 0.5,
          MuscleGroup.triceps: 0.5,
        },
        baseWeightKg: 28.0,
        incrementKg: 2.0,
        repMin: 8,
        repMax: 12,
        baseWorkingSets: 3,
      ),
      const _SeedExerciseSpec(
        name: 'Seated Dumbbell Overhead Press',
        primaryMuscle: MuscleGroup.anteriorDelts,
        secondaryMultipliers: {
          MuscleGroup.lateralDelts: 0.5,
          MuscleGroup.triceps: 0.5,
        },
        baseWeightKg: 22.0,
        incrementKg: 2.0,
        repMin: 8,
        repMax: 12,
        baseWorkingSets: 3,
      ),
      const _SeedExerciseSpec(
        name: 'Cable Lateral Raise',
        primaryMuscle: MuscleGroup.lateralDelts,
        secondaryMultipliers: {},
        baseWeightKg: 10.0,
        incrementKg: 1.25,
        repMin: 12,
        repMax: 16,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'EZ-Bar Skull Crusher',
        primaryMuscle: MuscleGroup.triceps,
        secondaryMultipliers: {},
        baseWeightKg: 30.0,
        incrementKg: 2.5,
        repMin: 10,
        repMax: 14,
        baseWorkingSets: 3,
      ),
    ];

    final pullDay = <_SeedExerciseSpec>[
      const _SeedExerciseSpec(
        name: 'Lat Pulldown',
        primaryMuscle: MuscleGroup.lats,
        secondaryMultipliers: {
          MuscleGroup.biceps: 0.5,
          MuscleGroup.upperBack: 0.5,
          MuscleGroup.forearms: 0.5,
        },
        baseWeightKg: 65.0,
        incrementKg: 2.5,
        repMin: 8,
        repMax: 12,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'Chest-Supported Cable Row',
        primaryMuscle: MuscleGroup.upperBack,
        secondaryMultipliers: {
          MuscleGroup.lats: 0.5,
          MuscleGroup.biceps: 0.5,
          MuscleGroup.rearDelts: 0.5,
        },
        baseWeightKg: 60.0,
        incrementKg: 2.5,
        repMin: 8,
        repMax: 12,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'Reverse Pec Deck',
        primaryMuscle: MuscleGroup.rearDelts,
        secondaryMultipliers: {MuscleGroup.upperBack: 0.5},
        baseWeightKg: 35.0,
        incrementKg: 2.5,
        repMin: 12,
        repMax: 16,
        baseWorkingSets: 3,
      ),
      const _SeedExerciseSpec(
        name: 'Incline Dumbbell Curl',
        primaryMuscle: MuscleGroup.biceps,
        secondaryMultipliers: {MuscleGroup.forearms: 0.5},
        baseWeightKg: 14.0,
        incrementKg: 1.0,
        repMin: 10,
        repMax: 14,
        baseWorkingSets: 4,
      ),
    ];

    final legsDay = <_SeedExerciseSpec>[
      const _SeedExerciseSpec(
        name: 'Hack Squat',
        primaryMuscle: MuscleGroup.quads,
        secondaryMultipliers: {MuscleGroup.glutes: 0.5},
        baseWeightKg: 100.0,
        incrementKg: 5.0,
        repMin: 6,
        repMax: 10,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'Romanian Deadlift',
        primaryMuscle: MuscleGroup.hamstrings,
        secondaryMultipliers: {
          MuscleGroup.glutes: 0.5,
          MuscleGroup.upperBack: 0.5,
          MuscleGroup.forearms: 0.5,
        },
        baseWeightKg: 95.0,
        incrementKg: 5.0,
        repMin: 6,
        repMax: 10,
        baseWorkingSets: 3,
      ),
      const _SeedExerciseSpec(
        name: 'Seated Leg Curl',
        primaryMuscle: MuscleGroup.hamstrings,
        secondaryMultipliers: {},
        baseWeightKg: 45.0,
        incrementKg: 2.5,
        repMin: 10,
        repMax: 14,
        baseWorkingSets: 3,
      ),
      const _SeedExerciseSpec(
        name: 'Standing Calf Raise',
        primaryMuscle: MuscleGroup.calves,
        secondaryMultipliers: {},
        baseWeightKg: 70.0,
        incrementKg: 5.0,
        repMin: 10,
        repMax: 15,
        baseWorkingSets: 4,
      ),
      const _SeedExerciseSpec(
        name: 'Hanging Leg Raise',
        primaryMuscle: MuscleGroup.absCore,
        secondaryMultipliers: {},
        baseWeightKg: 10.0,
        incrementKg: 1.25,
        repMin: 10,
        repMax: 15,
        baseWorkingSets: 3,
      ),
    ];

    return _db.transaction(() async {
      if (replaceExisting) {
        await _db.delete(_db.loggedSets).go();
        await _db.delete(_db.sessionExercises).go();
        await _db.delete(_db.workoutSessions).go();
      }

      final existingExercises = await _db.select(_db.exercises).get();
      final byLowerName = <String, Exercise>{
        for (final ex in existingExercises) ex.name.trim().toLowerCase(): ex,
      };

      Future<String> ensureExerciseId(_SeedExerciseSpec spec) async {
        final found = byLowerName[spec.name.trim().toLowerCase()];
        if (found != null) return found.id;

        final newId = 'ex_${_uuid.v4()}';
        final secondaryJson = jsonEncode({
          for (final entry in spec.secondaryMultipliers.entries)
            entry.key.name: entry.value,
        });
        await _db
            .into(_db.exercises)
            .insert(
              ExercisesCompanion.insert(
                id: newId,
                name: spec.name,
                primaryMuscleKey: spec.primaryMuscle.name,
                secondaryMultipliersJson: Value(secondaryJson),
                defaultRepMin: Value(spec.repMin),
                defaultRepMax: Value(spec.repMax),
                defaultIncrementKg: Value(spec.incrementKg),
                isCustom: const Value(false),
              ),
            );
        byLowerName[spec.name.trim().toLowerCase()] = Exercise(
          id: newId,
          name: spec.name,
          primaryMuscleKey: spec.primaryMuscle.name,
          secondaryMultipliersJson: secondaryJson,
          defaultRepMin: spec.repMin,
          defaultRepMax: spec.repMax,
          defaultIncrementKg: spec.incrementKg,
          isCustom: false,
        );
        return newId;
      }

      final now = DateTime.now();
      final daysSinceMonday = now.weekday - DateTime.monday;
      final currentMonday = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: daysSinceMonday));

      var createdSessions = 0;

      for (var weekIndex = 0; weekIndex < weeks; weekIndex++) {
        final offsetFromCurrent = weekIndex - (weeks - 1);
        final weekMonday = currentMonday.add(
          Duration(days: offsetFromCurrent * 7),
        );
        final isDeloadWeek = weekIndex == weeks - 1;
        final accumulationStep = isDeloadWeek
            ? (weekIndex - 1).clamp(0, 5)
            : weekIndex;

        final schedule =
            <(int dayOffset, int hour, List<_SeedExerciseSpec> plan)>[
              (0, 17, pushDay),
              (1, 17, pullDay),
              (2, 17, legsDay),
              (4, 17, pushDay),
              (5, 10, pullDay),
            ];

        for (var dayIdx = 0; dayIdx < schedule.length; dayIdx++) {
          final (dayOffset, hour, plan) = schedule[dayIdx];
          final sessionStart = weekMonday.add(
            Duration(days: dayOffset, hours: hour),
          );

          if (sessionStart.isAfter(now)) continue;

          final sessionId = await startSession(
            startedAt: sessionStart,
            isDeload: isDeloadWeek,
          );
          createdSessions++;

          for (var exIdx = 0; exIdx < plan.length; exIdx++) {
            final spec = plan[exIdx];
            final exerciseId = await ensureExerciseId(spec);
            final seId = await addExerciseToSession(
              sessionId: sessionId,
              exerciseId: exerciseId,
              sortOrder: exIdx,
            );

            final weight = isDeloadWeek
                ? spec.baseWeightKg
                : spec.baseWeightKg +
                      (spec.incrementKg * (accumulationStep ~/ 2));

            final workingSetsCount = isDeloadWeek
                ? 2
                : (spec.baseWorkingSets + (accumulationStep >= 2 ? 1 : 0));

            final rirTarget = isDeloadWeek
                ? 4
                : (3 - accumulationStep).clamp(1, 3);

            var setNumber = 1;

            if (spec.secondaryMultipliers.isNotEmpty) {
              await logSet(
                sessionExerciseId: seId,
                setNumber: setNumber++,
                weightKg: (weight * 0.6).roundToDouble(),
                reps: 8,
                rir: 5,
                isWarmup: true,
                loggedAt: sessionStart.add(Duration(minutes: exIdx * 10 + 1)),
              );
            }

            for (var s = 0; s < workingSetsCount; s++) {
              final reps = isDeloadWeek
                  ? spec.repMin
                  : (spec.repMin + (accumulationStep % 3) - (s > 1 ? 1 : 0))
                        .clamp(spec.repMin, spec.repMax);

              await logSet(
                sessionExerciseId: seId,
                setNumber: setNumber++,
                weightKg: weight,
                reps: reps,
                rir: rirTarget,
                isWarmup: false,
                loggedAt: sessionStart.add(
                  Duration(minutes: exIdx * 10 + 3 + s * 2),
                ),
              );
            }
          }

          await (_db.update(
            _db.workoutSessions,
          )..where((t) => t.id.equals(sessionId))).write(
            WorkoutSessionsCompanion(
              status: const Value('completed'),
              completedAt: Value(sessionStart.add(const Duration(minutes: 60))),
            ),
          );
        }
      }

      return createdSessions;
    });
  }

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

  Future<List<MuscleExerciseContribution>> getMuscleVolumeBreakdown({
    required MuscleGroup muscle,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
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

    final setsBySe = <String, List<SetRecord>>{};
    final exBySe = <String, Exercise>{};

    for (final row in rows) {
      final setRow = row.readTable(_db.loggedSets);
      final seRow = row.readTable(_db.sessionExercises);
      final exRow = row.readTable(_db.exercises);

      exBySe[seRow.id] = exRow;
      setsBySe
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

    final accByExercise = <String, _ExerciseContributionAcc>{};

    for (final entry in setsBySe.entries) {
      final exRow = exBySe[entry.key];
      if (exRow == null) continue;

      final mapping = _mapExercise(exRow);
      final isPrimary = mapping.primaryMuscle == muscle;
      final secondaryMult = mapping.secondaryMultipliers[muscle] ?? 0.0;

      if (!isPrimary && secondaryMult <= 0.0) continue;

      final multiplier = isPrimary ? 1.0 : secondaryMult;
      final effectiveSets = entry.value.where((s) => !s.isWarmup).toList();
      if (effectiveSets.isEmpty) continue;

      final perExerciseVolume = VolumeCalculator.calculateExerciseVolume(
        sets: effectiveSets,
        mapping: mapping,
      );
      final addedSets = perExerciseVolume[muscle] ?? 0.0;

      final acc = accByExercise.putIfAbsent(
        exRow.id,
        () => _ExerciseContributionAcc(
          exerciseId: exRow.id,
          exerciseName: exRow.name,
          isPrimary: isPrimary,
          multiplier: multiplier,
        ),
      );
      acc.effectiveSetsLogged += effectiveSets.length;
      acc.contributedSets += addedSets;
    }

    final result = [
      for (final acc in accByExercise.values)
        MuscleExerciseContribution(
          exerciseId: acc.exerciseId,
          exerciseName: acc.exerciseName,
          isPrimary: acc.isPrimary,
          multiplier: acc.multiplier,
          effectiveSetsLogged: acc.effectiveSetsLogged,
          contributedSets: acc.contributedSets,
        ),
    ];

    result.sort((a, b) {
      if (a.isPrimary != b.isPrimary) {
        return a.isPrimary ? -1 : 1;
      }
      return b.contributedSets.compareTo(a.contributedSets);
    });

    return result;
  }

  Future<void> saveMuscleLandmark({
    required MuscleGroup muscle,
    required int mev,
    required int mavLow,
    required int mavHigh,
    required int mrv,
  }) async {
    await _db
        .into(_db.muscleLandmarks)
        .insertOnConflictUpdate(
          MuscleLandmarksCompanion.insert(
            muscleKey: muscle.name,
            mev: mev,
            mavLow: mavLow,
            mavHigh: mavHigh,
            mrv: mrv,
          ),
        );
  }

  Future<void> resetMuscleLandmark(MuscleGroup muscle) async {
    final defaults = muscle.defaultLandmark;
    await saveMuscleLandmark(
      muscle: muscle,
      mev: defaults.mev,
      mavLow: defaults.mavLow,
      mavHigh: defaults.mavHigh,
      mrv: defaults.mrv,
    );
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
