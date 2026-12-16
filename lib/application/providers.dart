import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/database/app_database.dart';
import '../data/repositories/workout_repository.dart';
import '../domain/models/muscle_group.dart';
import '../state/rest_timer_notifier.dart';
import 'active_workout_controller.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return WorkoutRepository(db);
});

final activeWorkoutControllerProvider =
    ChangeNotifierProvider<ActiveWorkoutController>((ref) {
      return ActiveWorkoutController();
    });

final restTimerNotifierProvider = ChangeNotifierProvider<RestTimerNotifier>((
  ref,
) {
  return RestTimerNotifier();
});

final workoutHistoryProvider = StreamProvider<List<WorkoutSessionHistoryItem>>((
  ref,
) {
  final repo = ref.watch(workoutRepositoryProvider);
  return repo.watchWorkoutHistory();
});

final latestUnfinishedSessionProvider =
    FutureProvider<UnfinishedSessionSummary?>((ref) async {
      final repo = ref.watch(workoutRepositoryProvider);
      return repo.getLatestUnfinishedSession();
    });

/// 0 = current 7-day Monday-to-Monday microcycle, -1 = previous 7 days, etc.
final microcycleOffsetProvider = StateProvider<int>((ref) => 0);

({DateTime start, DateTime end}) microcycleWindowForOffset(
  int offsetWeeks, {
  DateTime? now,
}) {
  final reference = now ?? DateTime.now();
  final daysSinceMonday = reference.weekday - DateTime.monday;
  final currentMonday = DateTime(
    reference.year,
    reference.month,
    reference.day,
  ).subtract(Duration(days: daysSinceMonday));

  final start = currentMonday.add(Duration(days: offsetWeeks * 7));
  final end = start.add(const Duration(days: 7));
  return (start: start, end: end);
}

final microcycleVolumeProvider = FutureProvider<List<MuscleVolumeSummary>>((
  ref,
) async {
  final repo = ref.watch(workoutRepositoryProvider);
  final offsetWeeks = ref.watch(microcycleOffsetProvider);
  final window = microcycleWindowForOffset(offsetWeeks);

  return repo.getWeeklyVolumeSummary(
    weekStart: window.start,
    weekEnd: window.end,
  );
});

final muscleVolumeBreakdownProvider =
    FutureProvider.family<List<MuscleExerciseContribution>, MuscleGroup>((
      ref,
      muscle,
    ) async {
      final repo = ref.watch(workoutRepositoryProvider);
      final offsetWeeks = ref.watch(microcycleOffsetProvider);
      final window = microcycleWindowForOffset(offsetWeeks);

      return repo.getMuscleVolumeBreakdown(
        muscle: muscle,
        weekStart: window.start,
        weekEnd: window.end,
      );
    });

final currentWeekVolumeProvider = FutureProvider<List<MuscleVolumeSummary>>((
  ref,
) async {
  final repo = ref.watch(workoutRepositoryProvider);
  final window = microcycleWindowForOffset(0);

  return repo.getWeeklyVolumeSummary(
    weekStart: window.start,
    weekEnd: window.end,
  );
});
