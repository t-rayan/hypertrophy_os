# UX Flows, Wireframes & Design System (DOC-03): HypertrophyOS v1.0

| Attribute | Details |
| :--- | :--- |
| **Document ID** | `docs/03-UX-FLOWS.md` |
| **Lifecycle Stage** | Phase 3A — UI/UX Architecture & Design System |
| **Owner** | Lead Product / UI-UX Designer |
| **Upstream References** | `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md`, `docs/02-DOMAIN-SPEC.md` |
| **Status** | Draft for Sign-Off |

---

## 1. UX Design Philosophy: Gym-Floor Ergonomics
**HypertrophyOS** is engineered around one core physical constraint: **a fatigued lifter holding a phone in one hand between heavy sets.** Every screen flow and visual component obeys three strict rules:
1. **3-Tap Set Logging Ceiling:** Pre-filled targets from the Double-Progression engine allow logging a standard working set and triggering the rest timer in $\le 3$ taps ($< 5\text{ seconds}$).
2. **Thumb-Zone Ergonomics:** Primary actions (`Log Set`, `Rest Timer +/-`, `Finish Session`) sit in the bottom 45% of the viewport with minimum `48dp × 48dp` hit targets.
3. **Zero Glare / High Contrast ("Kinetic Obsidian"):** Deep charcoal-obsidian surfaces prevent gym-light glare while semantic accents communicate RIR intensity and MEV/MAV/MRV recovery status at a glance.

---

## 2. Information Architecture & Navigation Map

```text
HypertrophyOS Root Shell (Bottom Navigation Bar — 4 Destinations)
├── [1] Train (Today & Active Mesocycle)
│     ├── Mesocycle Header Card (Week X of Y, Microcycle Volume Summary)
│     ├── Scheduled Split Cards (e.g., Push A, Pull A, Legs A) ──► [Start Session]
│     └── Quick-Start Blank Workout ──► [Active Workout Logger Overlay]
├── [2] Volume (Weekly Muscle Radar)
│     ├── Microcycle Filter (Current 7-Day Window vs. Previous Weeks)
│     ├── 14-Muscle MEV / MAV / MRV Progress Bars (Sorted by Region or Fatigue)
│     └── Muscle Detail Bottom Sheet (Direct vs. Fractional Exercise Breakdown + Landmark Editor)
├── [3] History (Session Log & e1RM Trends)
│     ├── Completed Sessions Feed (Effective Sets, Effective Tonnage, Duration)
│     └── Exercise Progression Inspector (RIR-Adjusted e1RM Curve & Past Set Logs)
└── [4] Library (Templates, Exercises & Settings)
      ├── Workout Templates Builder (Reorder, Set Rep Ranges, Target RIR, Rest Seconds)
      ├── Exercise Catalog (Search, Filter by Muscle, Custom Exercise Creator)
      └── Global Preferences (kg/lb Unit Toggle, Default Bodyweight, JSON/CSV Backup Export)
```

> **Persistent Active Session Bar:** If a workout is in progress and the user navigates to `Volume`, `History`, or `Library`, a docked `56dp` live status bar remains pinned above the Bottom Navigation Bar displaying the active workout title, elapsed time, and active rest timer countdown. Tapping it restores the **Active Workout Logger** immediately.

---

## 3. Core User Flows & ASCII Screen Wireframes

### 3.1 Flow A: Launching & Logging a Workout ($\le 3$ Taps per Set)
1. **Entry (`Train` Tab):** User taps `Start Push A` on today's scheduled template.
2. **Pre-Fill Hydration:** App queries SQLite for the prior session's performance on each exercise, runs the Phase 2 Double-Progression Engine (`docs/02-DOMAIN-SPEC.md §6`), and populates ghost target values (e.g., `82.5 kg × 8 @ 2 RIR`).
3. **Set Execution & Confirmation:**
   * *Happy Path (Target Hit):* User taps the pre-filled Weight/Reps cell only if adjusting, taps the `RIR` pill (`2`), and taps the `✓` checkmark (`2 taps total`).
   * *Auto-Rest Trigger:* Checking off a working set immediately starts the floating rest timer dock (e.g., `02:30` for compounds) and persists the row to SQLite.
4. **Session Summary Modal:** Tapping `Finish` displays total Effective Sets gained per muscle, Effective Tonnage, and next-session progression badges (`+2.5 kg` / `+1 rep`).

```text
+--------------------------------------------------+
|  <  Push A — Hypertrophy Wk 3      [00:34:12]    |
|                                       [FINISH]   |
+--------------------------------------------------+
|  1. Flat Barbell Bench Press                     |
|     Target: 3 × 8–12 @ 2 RIR  |  ↑ +2.5kg Goal   |
|  +-----+----------+--------+-------+------+----+ |
|  | SET | PREVIOUS |   KG   | REPS  | RIR  | ✓  | |
|  +-----+----------+--------+-------+------+----+ |
|  |  W  | 40 × 12  |  40.0  |  12   |  5+  | ✓  | |
|  |  1  | 80 × 12  |  82.5  |   8   | [2]  | ✓  | |
|  |  2  | 80 × 12  |  82.5  |   8   | [2]  | [ ]| |
|  |  3  | 80 × 12  |  82.5  |   8   | [2]  | [ ]| |
|  +-----+----------+--------+-------+------+----+ |
|  [ + Add Set ]              [ Rest: 180s ]       |
+--------------------------------------------------+
|  2. Incline Dumbbell Press                       |
|     Target: 3 × 10–14 @ 2 RIR |  ↑ +1 Rep Goal   |
|  ...                                             |
+--------------------------------------------------+
|  REST TIMER:  02:14   [ -15s ]  [ +15s ]  [SKIP] |
+--------------------------------------------------+
```

### 3.2 Flow B: Inspecting Weekly Muscle Volume (`Volume` Tab)
1. **Scan:** User opens `Volume` to inspect current microcycle effective sets across all 14 canonical muscle groups (`docs/02-DOMAIN-SPEC.md §2`).
2. **Color-Coded Landmark Bar:** Each row renders a segmented horizontal bullet gauge showing `0` $\rightarrow$ `MEV` $\rightarrow$ `MAV` $\rightarrow$ `MRV`.
3. **Drill-Down:** Tapping `Triceps Brachii (11.5 / 14 sets)` opens a bottom sheet breaking down direct sets (`Cable Pushdown: 6.0 sets`) vs. fractional compound credit (`Flat Bench Press: 3.0 × 0.5 = 1.5 sets`, `Incline DB Press: 4.0 × 0.5 = 2.0 sets`), plus sliders to customize personal `MEV / MAV / MRV` thresholds.

```text
+--------------------------------------------------+
|  Weekly Volume Radar           [Week 3: Dec 7–13]|
|  Total Stimulating Sets: 68.5  |  Tonnage: 24.2t |
+--------------------------------------------------+
|  UPPER PUSH                                      |
|  Chest            14.0 / 18 MAV   [■■■■■■■□□] ●  |
|  Anterior Delts    7.5 / 10 MAV   [■■■■■■■□□] ●  |
|  Lateral Delts    12.0 / 22 MAV   [■■■■■□□□□] ●  |
|  Triceps          11.5 / 14 MAV   [■■■■■■■■□] ●  |
|                                                  |
|  UPPER PULL                                      |
|  Lats             16.0 / 20 MAV   [■■■■■■■■□] ●  |
|  Upper Back        5.0 /  6 MEV   [■■■□□□□□□] ○  |
|  Biceps           19.0 / 24 MRV   [■■■■■■■■■] ▲  |
+--------------------------------------------------+
|  Legend: ○ Under MEV   ● Optimal MAV   ▲ High/MRV|
+--------------------------------------------------+
```

### 3.3 Flow C: Customizing Exercises & Templates (`Library` Tab)
* **Create Custom Exercise:** User enters Name, Equipment (`Barbell`, `Dumbbell`, `Cable`, `Machine`, `Bodyweight`), selects 1 Primary Muscle (`1.0x`), toggles 0–3 Secondary Muscles (`0.5x` or `0.25x`), and sets default rest timer and progression step ($\Delta W$).
* **Edit Template:** Drag-and-drop exercise reordering, inline target rep-range picker (`[min] – [max]`), and target RIR selector (`0` to `3`).

---

## 4. Edge Cases & Defensive UX States

| Scenario / Edge Case | Required UX Behavior |
| :--- | :--- |
| **First-Launch Empty State** | Seed 45 standard exercises and 3 starter splits (`Push/Pull/Legs`, `Upper/Lower`, `Full Body 3x`) automatically on first boot so the user can start a workout in 2 taps without manual setup. |
| **App Crash / Battery Death Mid-Set** | Every confirmed set (`✓`) and draft input change writes asynchronously to Drift SQLite (`isCompleted = false` on the session row). Relaunching the app opens a non-blocking banner: *"Resume unfinished Push A workout?"* |
| **Warm-Up & Junk Volume Feedback** | Tapping `W` on a set row dims the row subtly and displays a `0.0 Vol` pill; logging `RIR 4+` on a working set shows an amber `Junk Vol (0.0)` tooltip so the lifter understands why it did not increment weekly volume. |
| **Over-MRV Fatigue Warning** | When any muscle exceeds its `MRV` threshold ($V_{\text{week}, m} > \text{MRV}$), its Volume bar turns Crimson (`#EF4444`) and displays a subtle `Consider Deload (-30% sets)` advisory badge. |

---

## 5. "Kinetic Obsidian" Design Token System

### 5.1 Color Palette (Dark-First High Contrast)

| Token Name | Hex Value | Usage & Semantic Meaning |
| :--- | :--- | :--- |
| `bgCanvas` | `#0B0D10` | Primary OLED-friendly obsidian background canvas |
| `bgSurface` | `#14181F` | Elevated exercise cards, bottom sheets, and nav bar |
| `bgSurfaceElevated` | `#1E242E` | Active set input cells, modal headers, and pressed states |
| `borderSubtle` | `#2A323F` | `1dp` hairline card borders and table dividers |
| `textPrimary` | `#F8FAFC` | Primary headings, active weights, and rep counts (WCAG AAA) |
| `textSecondary` | `#94A3B8` | Previous session ghost values, muscle subtitles, and labels |
| `accentPrimary` | `#38BDF8` | Primary interactive CTAs, active tab indicator, and timer progress |
| `statusUnderMev` | `#64748B` | Below MEV volume gauge fill (under-stimulated / maintenance) |
| `statusOptimalMav` | `#10B981` | Optimal growth zone (`MEV` to `MAV_high`) & confirmed set checkmark |
| `statusHighFatigue` | `#F59E0B` | Approaching MRV (`MAV_high` to `MRV`) & `0–1 RIR` high-effort pill |
| `statusOverMrv` | `#EF4444` | Over-MRV warning, failure (`0 RIR`), and destructive actions |

### 5.2 Typography & Numeric Alignment
* **Primary UI Font:** `Inter` (or system sans-serif fallback) for crisp readability at small sizes.
* **Numeric Data Font:** `JetBrains Mono` or `Inter` with `fontFeatures: [FontFeature.tabularFigures()]` enforced on **all** weights, rep counts, timers, and volume totals so digits never jitter horizontally while counting down or editing.
* **Type Scale:**
  * `displayTimer`: `28sp` Bold, `tabular-nums` (Active rest timer)
  * `titleScreen`: `20sp` SemiBold (Screen headers)
  * `titleCard`: `16sp` SemiBold (Exercise names)
  * `inputNumber`: `16sp` Bold, `tabular-nums` (Weight & Rep input fields)
  * `bodyMeta`: `12sp` Medium (Previous session ghost text, muscle tags)

### 5.3 Spacing, Radii & Touch Targets
* **Grid Base:** `4dp` spatial grid (`8dp` tight gap, `12dp` element spacing, `16dp` card padding and screen margins).
* **Corner Radii:** `12dp` on exercise cards, `8dp` on set input boxes and RIR pills, `999dp` (pill) on status badges.
* **Minimum Touch Target:** `48dp × 48dp` enforced on all set checkboxes, RIR selectors, and rest timer controls.

---

## 6. Phase 3A Sign-Off & Next Handoff
* **Upstream Artifacts:** `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md`, `docs/02-DOMAIN-SPEC.md`
* **Next Artifact:** `docs/04-ARCHITECTURE.md` (Phase 3B — Tech Lead system architecture, Drift SQLite relational schema, Riverpod state management layers, and clean folder structure).