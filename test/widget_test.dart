import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypertrophy_os/application/providers.dart';
import 'package:hypertrophy_os/data/database/app_database.dart';
import 'package:hypertrophy_os/data/repositories/workout_repository.dart';
import 'package:hypertrophy_os/domain/calculators/volume_calculator.dart';
import 'package:hypertrophy_os/domain/models/muscle_group.dart';
import 'package:hypertrophy_os/main.dart';

Future<void> _pumpFrames(
  WidgetTester tester, {
  int steps = 4,
  Duration stepDuration = const Duration(milliseconds: 100),
}) async {
  await tester.pump();
  for (var i = 0; i < steps; i++) {
    await tester.pump(stepDuration);
  }
}

Future<void> _disposeTestTree(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await _pumpFrames(
    tester,
    steps: 3,
    stepDuration: const Duration(milliseconds: 50),
  );
  await db.close();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('renders shell tabs and switches between Train and Volume', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    var closed = false;
    addTearDown(() async {
      if (!closed) {
        closed = true;
        await db.close();
      }
    });

    final sampleSummaries = [
      MuscleVolumeSummary(
        muscle: MuscleGroup.chest,
        sets: 12.0,
        zone: VolumeZone.optimalMav,
        landmark: const VolumeLandmark(
          mev: 8,
          mavLow: 12,
          mavHigh: 16,
          mrv: 20,
        ),
      ),
      MuscleVolumeSummary(
        muscle: MuscleGroup.lats,
        sets: 6.0,
        zone: VolumeZone.belowMev,
        landmark: const VolumeLandmark(
          mev: 10,
          mavLow: 14,
          mavHigh: 18,
          mrv: 22,
        ),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          currentWeekVolumeProvider.overrideWith(
            (ref) async => sampleSummaries,
          ),
        ],
        child: const HypertrophyOsApp(),
      ),
    );

    await _pumpFrames(tester);

    expect(find.text('HypertrophyOS'), findsOneWidget);
    expect(find.text('Train'), findsWidgets);
    expect(find.text('Volume'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Ready to Train'), findsOneWidget);
    expect(find.text('Start Workout Session'), findsOneWidget);

    await tester.tap(find.text('Volume'));
    await _pumpFrames(tester);

    expect(find.text(MuscleGroup.chest.name), findsOneWidget);
    expect(find.text('12.0 sets'), findsOneWidget);
    expect(find.text(MuscleGroup.lats.name), findsOneWidget);
    expect(find.text('6.0 sets'), findsOneWidget);

    closed = true;
    await _disposeTestTree(tester, db);
  });

  testWidgets(
    'starts session, adds exercise, logs and toggles set, and finishes',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      var closed = false;
      addTearDown(() async {
        if (!closed) {
          closed = true;
          await db.close();
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            currentWeekVolumeProvider.overrideWith((ref) async => const []),
          ],
          child: const HypertrophyOsApp(),
        ),
      );

      await _pumpFrames(tester);

      // Start workout session on Train tab
      await tester.tap(find.text('Start Workout Session'));
      await _pumpFrames(tester);

      expect(find.text('No exercises in this session yet.'), findsOneWidget);

      // Open exercise picker and select Barbell Bench Press
      await tester.tap(find.text('Add First Exercise'));
      await _pumpFrames(tester);

      expect(find.text('Add Exercise').last, findsOneWidget);
      await tester.tap(find.text('Barbell Bench Press'));
      await _pumpFrames(tester);

      expect(find.text('Barbell Bench Press'), findsOneWidget);

      // Open Log Set dialog and save default values (60 kg x 10 reps · RIR 2)
      await tester.tap(find.text('Log Set'));
      await _pumpFrames(tester);

      await tester.tap(find.text('Save Set'));
      await _pumpFrames(tester);

      expect(find.text('Set 1'), findsOneWidget);
      expect(find.text('60.0 kg × 10 reps · RIR 2'), findsOneWidget);
      expect(find.text('Effective'), findsOneWidget);

      // Toggle set status from Effective to Warmup/Junk
      await tester.tap(find.text('Effective'));
      await _pumpFrames(tester);

      expect(find.text('Warmup/Junk'), findsOneWidget);

      // Finish session and return to idle state
      await tester.tap(find.text('Finish'));
      await _pumpFrames(
        tester,
        steps: 6,
        stepDuration: const Duration(milliseconds: 100),
      );

      expect(find.text('Ready to Train'), findsOneWidget);

      closed = true;
      await _disposeTestTree(tester, db);
    },
  );
}
