import 'dart:convert';
import 'package:drift/drift.dart';
import '../../domain/models/muscle_group.dart';
import '../database/app_database.dart';

class SeedExerciseData {
  final String id;
  final String name;
  final MuscleGroup primaryMuscle;
  final Map<MuscleGroup, double> secondaryMultipliers;
  final int repMin;
  final int repMax;
  final double incrementKg;

  const SeedExerciseData({
    required this.id,
    required this.name,
    required this.primaryMuscle,
    this.secondaryMultipliers = const {},
    this.repMin = 8,
    this.repMax = 12,
    this.incrementKg = 2.5,
  });
}

const List<SeedExerciseData> defaultExercises = [
  SeedExerciseData(
    id: 'ex_bb_bench',
    name: 'Barbell Bench Press',
    primaryMuscle: MuscleGroup.chest,
    secondaryMultipliers: {
      MuscleGroup.triceps: 0.5,
      MuscleGroup.anteriorDelts: 0.5,
    },
    repMin: 6,
    repMax: 10,
  ),
  SeedExerciseData(
    id: 'ex_inc_db_press',
    name: 'Incline Dumbbell Press',
    primaryMuscle: MuscleGroup.chest,
    secondaryMultipliers: {
      MuscleGroup.anteriorDelts: 0.5,
      MuscleGroup.triceps: 0.5,
    },
    repMin: 8,
    repMax: 12,
  ),
  SeedExerciseData(
    id: 'ex_lat_pulldown',
    name: 'Lat Pulldown',
    primaryMuscle: MuscleGroup.lats,
    secondaryMultipliers: {
      MuscleGroup.biceps: 0.5,
      MuscleGroup.upperBack: 0.25,
    },
    repMin: 8,
    repMax: 12,
  ),
  SeedExerciseData(
    id: 'ex_cable_row',
    name: 'Seated Cable Row',
    primaryMuscle: MuscleGroup.upperBack,
    secondaryMultipliers: {
      MuscleGroup.lats: 0.5,
      MuscleGroup.biceps: 0.5,
      MuscleGroup.rearDelts: 0.25,
    },
    repMin: 8,
    repMax: 12,
  ),
  SeedExerciseData(
    id: 'ex_lat_raise',
    name: 'Cable Lateral Raise',
    primaryMuscle: MuscleGroup.lateralDelts,
    repMin: 12,
    repMax: 20,
    incrementKg: 1.25,
  ),
  SeedExerciseData(
    id: 'ex_hack_squat',
    name: 'Hack Squat',
    primaryMuscle: MuscleGroup.quads,
    secondaryMultipliers: {MuscleGroup.glutes: 0.5},
    repMin: 8,
    repMax: 12,
    incrementKg: 5.0,
  ),
  SeedExerciseData(
    id: 'ex_rdl',
    name: 'Romanian Deadlift',
    primaryMuscle: MuscleGroup.hamstrings,
    secondaryMultipliers: {MuscleGroup.glutes: 0.5},
    repMin: 6,
    repMax: 10,
    incrementKg: 5.0,
  ),
];

Future<void> seedInitialDatabase(AppDatabase db) async {
  await db.batch((batch) {
    for (final muscle in MuscleGroup.values) {
      final lm = muscle.defaultLandmark;
      batch.insert(
        db.muscleLandmarks,
        MuscleLandmarksCompanion.insert(
          muscleKey: muscle.name,
          mev: lm.mev,
          mavLow: lm.mavLow,
          mavHigh: lm.mavHigh,
          mrv: lm.mrv,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }

    for (final ex in defaultExercises) {
      final encodedMap = jsonEncode({
        for (final entry in ex.secondaryMultipliers.entries)
          entry.key.name: entry.value,
      });
      batch.insert(
        db.exercises,
        ExercisesCompanion.insert(
          id: ex.id,
          name: ex.name,
          primaryMuscleKey: ex.primaryMuscle.name,
          secondaryMultipliersJson: Value(encodedMap),
          defaultRepMin: Value(ex.repMin),
          defaultRepMax: Value(ex.repMax),
          defaultIncrementKg: Value(ex.incrementKg),
          isCustom: const Value(false),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
  });
}
