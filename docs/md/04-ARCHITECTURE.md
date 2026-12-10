# System Architecture & Data Specification (DOC-04): HypertrophyOS v1.0

| Attribute | Details |
| :--- | :--- |
| **Document ID** | `docs/04-ARCHITECTURE.md` |
| **Lifecycle Stage** | Phase 3B — System Architecture & Data Design |
| **Owner** | Tech Lead |
| **Upstream References** | `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md`, `docs/02-DOMAIN-SPEC.md`, `docs/03-UX-FLOWS.md` |
| **Status** | Approved |

---

## 1. Architectural Strategy & Layered Boundaries
**HypertrophyOS v1.0** is engineered as a **100% offline-first Flutter application** backed by **Drift (SQLite)** for relational local storage and **Riverpod** for reactive state management. To prevent AI drift and keep business logic deterministic, the codebase enforces a strict 4-layer unidirectional architecture:

```text
┌──────────────────────────────────────────────────────────┐
│  1. PRESENTATION LAYER (lib/ui/)                         │
│     Kinetic Obsidian Screens, Widgets & Theme Tokens     │
└────────────────────────────┬─────────────────────────────┘
                             │ watches providers / calls methods
                             ▼
┌──────────────────────────────────────────────────────────┐
│  2. STATE / APPLICATION LAYER (lib/state/)               │
│     Riverpod Notifiers (ActiveWorkout, RestTimer, Volume)│
└────────────────────────────┬─────────────────────────────┘
                             │ invokes pure functions & repos
                             ▼
┌──────────────────────────────────────────────────────────┐
│  3. DOMAIN LAYER (lib/domain/ — Pure Dart ONLY)          │
│     0–3 RIR Math, Fractional Sets, Double Progression    │
└────────────────────────────┬─────────────────────────────┘
                             │ persists & queries via interfaces
                             ▼
┌──────────────────────────────────────────────────────────┐
│  4. DATA LAYER (lib/data/)                               │
│     Drift SQLite Tables, DAOs, Seeders & JSON/CSV Export │
└──────────────────────────────────────────────────────────┘
```

### Architectural Invariants
* **Pure Domain Isolation:** Files inside `lib/domain/` must **never** import `package:flutter/...` or `package:drift/...`. All scientific calculations from `docs/02-DOMAIN-SPEC.md` execute as pure Dart functions tested via `flutter test`.
* **Canonical Storage Units:** All weights are persisted in kilograms (`REAL`) and timestamps as UTC epoch milliseconds (`INTEGER`). Imperial (`lb`) conversion happens strictly in UI formatters.
* **Crash-Safe Immediate Persistence:** Confirming a set (`✓`) writes immediately to SQLite (`< 5 ms`), ensuring zero data loss if the OS terminates the app mid-workout.

---

## 2. Clean Repository Folder Structure

```text
hypertrophy_os/
├── AGENTS.md                        # AI coding agent guardrails & invariants
├── PLAN.md                          # Phased build checklist & progress log
├── pubspec.yaml                     # flutter_riverpod, drift, sqlite3_flutter_libs, uuid
├── docs/
│   ├── 00-PRODUCT-BRIEF.md
│   ├── 01-PRD.md
│   ├── 02-DOMAIN-SPEC.md
│   ├── 03-UX-FLOWS.md
│   └── 04-ARCHITECTURE.md
├── lib/
│   ├── main.dart                      # App bootstrap, Drift DB init, ProviderScope
│   ├── domain/
│   │   ├── enums/                     # MuscleGroup (14), SetType, ProgressionAction, VolumeZone
│   │   ├── models/                    # Pure Dart immutable domain entities
│   │   └── engines/                   # VolumeCalculator, ProgressionEngine, E1rmCalculator
│   ├── data/
│   │   ├── db/                        # AppDatabase (Drift), tables, DAOs, schema migrations
│   │   ├── seed/                      # 45+ pre-seeded hypertrophy exercises & starter splits
│   │   ├── export/                    # Local JSON & CSV backup exporter
│   │   └── repositories/              # Concrete repository implementations
│   ├── state/
│   │   ├── active_workout_notifier.dart
│   │   ├── rest_timer_notifier.dart
│   │   ├── volume_providers.dart
│   │   └── settings_notifier.dart
│   └── ui/
│       ├── theme/                     # Kinetic Obsidian palette, typography & spacing
│       ├── widgets/                   # SetRowWidget, MuscleVolumeBar, RestTimerDock
│       └── screens/                   # TrainScreen, VolumeScreen, HistoryScreen, LibraryScreen, ActiveWorkoutScreen
└── test/
    ├── domain/                        # Golden unit tests (Vectors A, B, C & boundary rules)
    └── data/                          # In-memory Drift SQLite & repository integration tests
```

---

## 3. Relational Database Schema (Drift / SQLite)

### 3.1 Program & Exercise Definitions
* **`mesocycles`**
  * `id` (`TEXT` PK, UUID), `name` (`TEXT` NOT NULL), `durationWeeks` (`INTEGER` DEFAULT `6`), `startDateEpochMs` (`INTEGER` NOT NULL), `isActive` (`INTEGER` DEFAULT `1`)
* **`workout_templates`**
  * `id` (`TEXT` PK, UUID), `mesocycleId` (`TEXT` FK -> `mesocycles.id` ON DELETE SET NULL), `title` (`TEXT` NOT NULL), `sortOrder` (`INTEGER` DEFAULT `0`)
* **`exercises`**
  * `id` (`TEXT` PK, UUID), `name` (`TEXT` NOT NULL UNIQUE), `equipment` (`TEXT` NOT NULL), `isBodyweight` (`INTEGER` DEFAULT `0`), `defaultRestSeconds` (`INTEGER` DEFAULT `120`), `progressionStepKg` (`REAL` DEFAULT `2.5`), `isCustom` (`INTEGER` DEFAULT `0`)
* **`exercise_muscle_mappings`**
  * `id` (`TEXT` PK, UUID), `exerciseId` (`TEXT` FK -> `exercises.id` ON DELETE CASCADE), `muscleKey` (`TEXT` NOT NULL — 14 canonical `MuscleGroup` keys), `multiplier` (`REAL` NOT NULL — `1.0`, `0.5`, or `0.25`)
  * *Unique Constraint:* `(exerciseId, muscleKey)`
* **`template_exercise_prescriptions`**
  * `id` (`TEXT` PK, UUID), `templateId` (`TEXT` FK -> `workout_templates.id` ON DELETE CASCADE), `exerciseId` (`TEXT` FK -> `exercises.id` ON DELETE RESTRICT), `sortOrder` (`INTEGER` NOT NULL), `targetSets` (`INTEGER` DEFAULT `3`), `minReps` (`INTEGER` DEFAULT `8`), `maxReps` (`INTEGER` DEFAULT `12`), `targetRir` (`REAL` DEFAULT `2.0`), `nextSuggestedWeightKg` (`REAL` NULLABLE), `nextSuggestedReps` (`INTEGER` NULLABLE)

### 3.2 Workout Execution & Volume Telemetry
* **`workout_sessions`**
  * `id` (`TEXT` PK, UUID), `templateId` (`TEXT` FK -> `workout_templates.id` ON DELETE SET NULL), `mesocycleId` (`TEXT` FK -> `mesocycles.id` ON DELETE SET NULL), `title` (`TEXT` NOT NULL), `startedAtEpochMs` (`INTEGER` NOT NULL), `completedAtEpochMs` (`INTEGER` NULLABLE), `isCompleted` (`INTEGER` DEFAULT `0`)
* **`logged_sets`**
  * `id` (`TEXT` PK, UUID), `sessionId` (`TEXT` FK -> `workout_sessions.id` ON DELETE CASCADE), `exerciseId` (`TEXT` FK -> `exercises.id` ON DELETE RESTRICT), `setIndex` (`INTEGER` NOT NULL), `setType` (`TEXT` NOT NULL — `warmup` | `working` | `myoDrop`), `weightKg` (`REAL` NOT NULL), `reps` (`INTEGER` NOT NULL), `rir` (`REAL` NOT NULL), `isCompleted` (`INTEGER` DEFAULT `0`), `loggedAtEpochMs` (`INTEGER` NOT NULL)
* **`muscle_volume_landmarks`**
  * `muscleKey` (`TEXT` PK — 14 canonical `MuscleGroup` keys), `mevSets` (`REAL` NOT NULL), `mavLowSets` (`REAL` NOT NULL), `mavHighSets` (`REAL` NOT NULL), `mrvSets` (`REAL` NOT NULL)
* **`user_preferences`**
  * `id` (`INTEGER` PK DEFAULT `1`), `useImperialUnits` (`INTEGER` DEFAULT `0`), `bodyweightKg` (`REAL` DEFAULT `75.0`), `autoStartRestTimer` (`INTEGER` DEFAULT `1`)

---

## 4. State Flow & Crash-Recovery Lifecycle
1. **Session Launch:** Starting a template inserts an active `workout_sessions` row (`isCompleted = 0`) and pre-populates draft `logged_sets` using `nextSuggestedWeightKg` and `nextSuggestedReps` (or prior session history).
2. **Write-Through Set Logging:** Tapping `✓` on a set commits `isCompleted = 1` and `loggedAtEpochMs` directly to SQLite, triggers `RestTimerNotifier`, and invalidates reactive `volume_providers` streams.
3. **Crash / App-Kill Recovery:** On app launch, `ActiveWorkoutNotifier` queries for any row in `workout_sessions` where `isCompleted == 0`. If present, a non-blocking banner allows instant resumption with zero lost sets.
4. **Session Completion & Progression Update:** Finishing a workout sets `isCompleted = 1`, records `completedAtEpochMs`, runs `ProgressionEngine` across all working sets per exercise, and writes updated `nextSuggestedWeightKg` and `nextSuggestedReps` back to `template_exercise_prescriptions`.

---

## 5. Phase 3B Sign-Off & Next Handoff
* **Upstream Artifacts:** `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md`, `docs/02-DOMAIN-SPEC.md`, `docs/03-UX-FLOWS.md`
* **Next Step (Phase 4 — Implementation Prep):** Generate `AGENTS.md` and `PLAN.md` to enforce coding guardrails and step-by-step build milestones before scaffolding the Flutter project.