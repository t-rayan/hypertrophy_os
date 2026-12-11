# PLAN.md — HypertrophyOS v1.0 Execution & Milestone Checklist

> **Workflow Rule:** Execute milestones sequentially. Complete every acceptance criterion and pass `flutter analyze` + `flutter test` before advancing to the next milestone.

---

## Milestone 0: Specification & Architecture Lock (Completed)
- [x] `docs/md/00-PRODUCT-BRIEF.md` — Vision, problem statement, target user, and v1.0 scope.
- [x] `docs/md/01-PRD.md` — Functional requirements, non-goals, and user stories.
- [x] `docs/md/02-DOMAIN-SPEC.md` — 14 muscle groups, MEV/MAV/MRV landmarks, 0–3 RIR math, double-progression rules, and golden test vectors.
- [x] `docs/md/03-UX-FLOWS.md` — 4-tab navigation, 3-tap active logger wireframe, defensive UX states, and Kinetic Obsidian design tokens.
- [x] `docs/md/04-ARCHITECTURE.md` — 4-layer architecture, repository layout, and Drift SQLite schema.
- [x] `AGENTS.md` & `PLAN.md` — AI guardrails and build roadmap.

---

## Milestone 1: Flutter Project Scaffold & Tooling
- [x] Initialize Flutter project (`hypertrophy_os`) with clean folder structure (`lib/domain`, `lib/data`, `lib/state`, `lib/ui`, `test/domain`, `test/data`).
- [x] Configure `pubspec.yaml` with `flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `uuid`, and dev dependencies `drift_dev`, `build_runner`, `flutter_test`.
- [x] Verify baseline build compiles cleanly with `flutter analyze`.

---

## Milestone 2: Pure Dart Domain Engine & Golden Unit Tests (`lib/domain/`)
- [x] Implement canonical enums: `MuscleGroup` (all 14 muscles with default MEV/MAV/MRV), `SetType`, `VolumeZone`, and `ProgressionAction`.
- [x] Implement immutable domain models (`ExerciseModel`, `LoggedSetModel`, `VolumeLandmarkModel`, `ProgressionPrescription`).
- [x] Implement `VolumeCalculator` (0–3 RIR stimulus qualification, fractional muscle volume distribution, raw vs. effective tonnage).
- [x] Implement `E1rmCalculator` (RIR-adjusted Epley formula with bodyweight load resolution).
- [x] Implement `ProgressionEngine` (4-rule deterministic double-progression evaluator).
- [x] Encode and pass all unit tests in `test/domain/`, including **Golden Vectors A, B, and C** from `docs/md/02-DOMAIN-SPEC.md §7`.

---

## Milestone 3: Drift SQLite Database, Seed Data & Repositories (`lib/data/`)
- [x] Define Drift tables and foreign keys matching `docs/md/04-ARCHITECTURE.md §3` (`mesocycles`, `workout_templates`, `exercises`, `exercise_muscle_mappings`, `template_exercise_prescriptions`, `workout_sessions`, `logged_sets`, `muscle_volume_landmarks`, `user_preferences`).
- [x] Run `dart run build_runner build` to generate `app_database.g.dart`.
- [x] Implement first-launch database seeder with 45+ canonical hypertrophy exercises, accurate primary/secondary muscle multipliers, default 14-muscle landmarks, and 3 starter splits (`Push/Pull/Legs`, `Upper/Lower`, `Full Body 3x`).
- [x] Implement concrete repositories (`WorkoutRepository`, `VolumeRepository`, `ExerciseRepository`, `SettingsRepository`) and local JSON/CSV export utility.
- [x] Pass in-memory Drift SQLite integration tests in `test/data/`.

---

## Milestone 4: Kinetic Obsidian Theme & Core UI Shell (`lib/ui/theme/`)
- [x] Implement `AppColors`, `AppTypography` (with `tabularFigures` enforced on numeric styles), and `AppTheme` (`ThemeData.dark()`).
- [x] Build the 4-tab root navigation shell (`Train`, `Volume`, `History`, `Library`) with the docked `56dp` persistent active-session bar.

---

## Milestone 5: Active Workout Logger & Rest Timer (`Train` Tab + Logger Overlay)
- [ ] Build `ActiveWorkoutNotifier` and `RestTimerNotifier` in `lib/state/`.
- [ ] Build `TrainScreen` showing active mesocycle progress, scheduled split cards, and crash-recovery resume banner for unfinished sessions (`isCompleted == false`).
- [ ] Build `ActiveWorkoutScreen` with pre-filled double-progression targets, `W` (warm-up) toggle, `0–5+` RIR selector pills, immediate SQLite write-through on `✓`, and floating rest timer dock (`-15s`, `+15s`, `Skip`).
- [ ] Build post-workout Session Summary modal triggering `ProgressionEngine` updates for the next session.

---

## Milestone 6: Weekly Volume Radar, History & Library (`Volume`, `History`, `Library` Tabs)
- [ ] Build `VolumeScreen` with 7-day microcycle selector and color-coded MEV/MAV/MRV bullet gauges for all 14 muscle groups.
- [ ] Build Muscle Detail bottom sheet showing direct vs. fractional exercise set breakdown and personal MEV/MAV/MRV landmark sliders.
- [ ] Build `HistoryScreen` with completed session feed, effective tonnage stats, and RIR-adjusted `e1RM` progression trend view.
- [ ] Build `LibraryScreen` with custom exercise creator (1 primary + 0–3 secondary muscles), template editor, `kg/lb` unit toggle, and JSON/CSV backup export.

---

## Milestone 7: End-to-End Verification & Release Hardening
- [ ] Verify offline flight-mode operation across full workout lifecycle (start $\rightarrow$ log sets $\rightarrow$ force-close app $\rightarrow$ resume $\rightarrow$ finish $\rightarrow$ verify Volume & next-session targets).
- [ ] Confirm `flutter analyze` reports zero warnings/errors and `flutter test` passes 100%.