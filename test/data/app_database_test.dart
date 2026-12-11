import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypertrophy_os/data/database/app_database.dart';
import 'package:hypertrophy_os/domain/models/muscle_group.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'seeds all 14 muscle landmarks and initial exercises on create',
    () async {
      final landmarks = await db.select(db.muscleLandmarks).get();
      final exercises = await db.select(db.exercises).get();

      expect(landmarks.length, MuscleGroup.values.length);
      expect(exercises.length, greaterThanOrEqualTo(5));
    },
  );

  test(
    'cascades delete from workout_sessions to session_exercises and logged_sets',
    () async {
      await db
          .into(db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: 'sess_1',
              startedAt: DateTime.utc(2026, 12, 11, 8, 0),
            ),
          );

      await db
          .into(db.sessionExercises)
          .insert(
            SessionExercisesCompanion.insert(
              id: 'se_1',
              sessionId: 'sess_1',
              exerciseId: 'ex_bb_bench',
              sortOrder: 0,
            ),
          );

      await db
          .into(db.loggedSets)
          .insert(
            LoggedSetsCompanion.insert(
              id: 'set_1',
              sessionExerciseId: 'se_1',
              setNumber: 1,
              weightKg: 80.0,
              reps: 10,
              loggedAt: DateTime.utc(2026, 12, 11, 8, 5),
            ),
          );

      await (db.delete(
        db.workoutSessions,
      )..where((t) => t.id.equals('sess_1'))).go();

      final remainingExercises = await db.select(db.sessionExercises).get();
      final remainingSets = await db.select(db.loggedSets).get();

      expect(remainingExercises, isEmpty);
      expect(remainingSets, isEmpty);
    },
  );
}
