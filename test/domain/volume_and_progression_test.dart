import 'package:flutter_test/flutter_test.dart';
import 'package:hypertrophy_os/domain/calculators/progression_engine.dart';
import 'package:hypertrophy_os/domain/calculators/volume_calculator.dart';
import 'package:hypertrophy_os/domain/models/muscle_group.dart';
import 'package:hypertrophy_os/domain/models/set_record.dart';

void main() {
  group('VolumeCalculator', () {
    const benchMapping = ExerciseMuscleMapping(
      primaryMuscle: MuscleGroup.chest,
      secondaryMultipliers: {
        MuscleGroup.triceps: 0.5,
        MuscleGroup.anteriorDelts: 0.5,
      },
    );

    test(
        'ignores warmups and sets with RIR > 3, credits primary 1.0 and secondary 0.5',
        () {
      final sets = [
        const SetRecord(
            weightKg: 40, reps: 10, rir: 5, isWarmup: true), // ignored
        const SetRecord(
            weightKg: 80,
            reps: 8,
            rir: 4,
            isWarmup: false), // ignored (junk volume)
        const SetRecord(
            weightKg: 80, reps: 9, rir: 2, isWarmup: false), // effective
        const SetRecord(
            weightKg: 80, reps: 8, rir: 1, isWarmup: false), // effective
        const SetRecord(
            weightKg: 80, reps: 7, rir: 0, isWarmup: false), // effective
      ];

      final volume = VolumeCalculator.calculateExerciseVolume(
        sets: sets,
        mapping: benchMapping,
      );

      expect(volume[MuscleGroup.chest], 3.0);
      expect(volume[MuscleGroup.triceps], 1.5);
      expect(volume[MuscleGroup.anteriorDelts], 1.5);
      expect(volume[MuscleGroup.lats], 0.0);
    });

    test('computes Epley e1RM accurately', () {
      expect(VolumeCalculator.calculateE1RM(weightKg: 100, reps: 1), 100.0);
      expect(
        VolumeCalculator.calculateE1RM(weightKg: 100, reps: 10),
        closeTo(133.33, 0.01),
      );
    });
  });

  group('ProgressionEngine', () {
    test(
        'increases load when all working sets hit rep ceiling within target RIR',
        () {
      final sets = [
        const SetRecord(weightKg: 70, reps: 12, rir: 2),
        const SetRecord(weightKg: 70, reps: 12, rir: 1),
        const SetRecord(weightKg: 70, reps: 12, rir: 1),
      ];

      final rec = ProgressionEngine.evaluateNextSession(
        lastSessionSets: sets,
        targetRepMin: 8,
        targetRepMax: 12,
        targetRir: 2,
        incrementKg: 2.5,
      );

      expect(rec.shouldIncreaseLoad, isTrue);
      expect(rec.suggestedWeightKg, 72.5);
      expect(rec.suggestedReps, 8);
    });

    test('holds weight and increments target reps when ceiling is not yet met',
        () {
      final sets = [
        const SetRecord(weightKg: 70, reps: 12, rir: 1),
        const SetRecord(weightKg: 70, reps: 10, rir: 1),
        const SetRecord(weightKg: 70, reps: 9, rir: 0),
      ];

      final rec = ProgressionEngine.evaluateNextSession(
        lastSessionSets: sets,
        targetRepMin: 8,
        targetRepMax: 12,
      );

      expect(rec.shouldIncreaseLoad, isFalse);
      expect(rec.suggestedWeightKg, 70.0);
      expect(rec.suggestedReps, 12);
    });
  });
}
