import 'package:drift/drift.dart';

class MuscleLandmarks extends Table {
  TextColumn get muscleKey => text()();
  IntColumn get mev => integer()();
  IntColumn get mavLow => integer()();
  IntColumn get mavHigh => integer()();
  IntColumn get mrv => integer()();

  @override
  Set<Column> get primaryKey => {muscleKey};
}

class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get primaryMuscleKey => text()();
  TextColumn get secondaryMultipliersJson =>
      text().withDefault(const Constant('{}'))();
  IntColumn get defaultRepMin => integer().withDefault(const Constant(8))();
  IntColumn get defaultRepMax => integer().withDefault(const Constant(12))();
  RealColumn get defaultIncrementKg =>
      real().withDefault(const Constant(2.5))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class WorkoutSessions extends Table {
  TextColumn get id => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('in_progress'))();
  BoolColumn get isDeload => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class SessionExercises extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(WorkoutSessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class LoggedSets extends Table {
  TextColumn get id => text()();
  TextColumn get sessionExerciseId =>
      text().references(SessionExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get setNumber => integer()();
  RealColumn get weightKg => real()();
  IntColumn get reps => integer()();
  IntColumn get rir => integer().nullable()();
  BoolColumn get isWarmup => boolean().withDefault(const Constant(false))();
  DateTimeColumn get loggedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
