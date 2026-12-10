# AGENTS.md — AI Coding Guardrails & Repository Invariants

> **Scope:** Mandatory rules for any AI coding assistant (OpenCode, Claude Code, Copilot, Cursor) or developer modifying **HypertrophyOS v1.0**. Read `docs/md/00-PRODUCT-BRIEF.md` through `docs/md/04-ARCHITECTURE.md` before writing code.

---

## 1. Source-of-Truth Hierarchy
When resolving ambiguity, strictly obey this precedence order:
1. **`docs/md/02-DOMAIN-SPEC.md`** — Canonical math, 0–3 RIR stimulus rules, fractional multipliers, and double-progression algorithms.
2. **`docs/md/04-ARCHITECTURE.md`** — Layer boundaries, Drift SQLite schema, and canonical storage units.
3. **`docs/md/03-UX-FLOWS.md`** — "Kinetic Obsidian" design tokens, 3-tap logging ergonomics, and defensive states.
4. **`docs/md/01-PRD.md`** — Functional scope and v1.0 non-goals.

---

## 2. Non-Negotiable Architectural Invariants

1. **Pure Domain Isolation (`lib/domain/`):**
   * `lib/domain/` **MUST NOT** import `package:flutter/...`, `package:drift/...`, `package:flutter_riverpod/...`, or any platform I/O library.
   * Every calculator (`VolumeCalculator`, `ProgressionEngine`, `E1rmCalculator`) must consist of deterministic pure Dart functions taking immutable models and returning immutable results.
2. **Canonical Units in Storage & Domain:**
   * All weights in `lib/domain/` and `lib/data/` are stored and processed strictly in **kilograms (`double weightKg`)**.
   * Conversion to pounds (`lb = kg * 2.20462262`) is permitted **only** in `lib/ui/` formatting helpers.
   * All timestamps are stored as **UTC epoch milliseconds (`int`)**.
3. **14 Canonical Muscle Groups:**
   * Never invent ad-hoc muscle strings. Always reference the exact 14 keys defined in `docs/md/02-DOMAIN-SPEC.md §2`: `chest`, `lats`, `upperBack`, `anteriorDelts`, `lateralDelts`, `rearDelts`, `biceps`, `triceps`, `quads`, `hamstrings`, `glutes`, `calves`, `absCore`, `forearms`.
4. **Strict Stimulating Set Math:**
   * A set qualifies for volume and effective tonnage **if and only if** `setType != SetType.warmup` AND `reps > 0` AND `0.0 <= rir <= 3.0`.
   * Warm-ups and sets with `rir > 3.0` contribute `0.0` effective sets and `0.0` effective tonnage, while still counting toward raw session tonnage.
5. **Offline-First & Zero Network Calls:**
   * Do not add HTTP clients, analytics SDKs, cloud auth, or external telemetry packages to `pubspec.yaml`.
6. **Crash-Safe Write-Through Logging:**
   * Every confirmed set (`isCompleted = true`) and input edit inside an active workout must write immediately to Drift SQLite—never hold active workout state exclusively in RAM.

---

## 3. UI & "Kinetic Obsidian" Design Rules
* **Dark-First Palette:** Use exact hex tokens from `docs/md/03-UX-FLOWS.md §5` (`#0B0D10` canvas, `#14181F` surface, `#10B981` optimal MAV, `#F59E0B` high fatigue, `#EF4444` over-MRV).
* **Tabular Figures:** Enforce `FontFeature.tabularFigures()` on all weights, rep counts, timers, and weekly volume readouts.
* **Touch Targets:** Every interactive set checkbox, RIR selector, and rest timer button must have a minimum hit area of `48dp × 48dp`.

---

## 4. Mandatory Verification Commands
Before marking any milestone complete in `PLAN.md`, run and verify zero errors:
```bash
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```
* Never delete or weaken existing unit tests in `test/domain/` (especially Golden Vectors A, B, and C).
* Update `PLAN.md` checkboxes (`[ ]` $\rightarrow$ `[x]`) at the end of every completed milestone.