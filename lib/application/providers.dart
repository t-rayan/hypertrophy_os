import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/database/app_database.dart';
import '../data/repositories/workout_repository.dart';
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

final workoutHistoryProvider = StreamProvider<List<WorkoutSessionHistoryItem>>((
  ref,
) {
  final repo = ref.watch(workoutRepositoryProvider);
  return repo.watchWorkoutHistory();
});

final currentWeekVolumeProvider = FutureProvider<List<MuscleVolumeSummary>>((
  ref,
) async {
  final repo = ref.watch(workoutRepositoryProvider);
  final now = DateTime.now();
  final daysSinceMonday = now.weekday - DateTime.monday;
  final monday = DateTime(
    now.year,
    now.month,
    now.day,
  ).subtract(Duration(days: daysSinceMonday));
  final nextMonday = monday.add(const Duration(days: 7));

  return repo.getWeeklyVolumeSummary(weekStart: monday, weekEnd: nextMonday);
});
