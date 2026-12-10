# Product Requirements Document (PRD): HypertrophyOS v1.0

| Attribute | Details |
| :--- | :--- |
| **Document ID** | `docs/01-PRD.md` |
| **Lifecycle Stage** | Phase 1B — Product Requirements |
| **Owner** | Product Manager (PM) |
| **Upstream Reference** | `docs/00-PRODUCT-BRIEF.md` |
| **Status** | Draft for Sign-Off |

---

## 1. Purpose & Product Scope
This Product Requirements Document defines the exact functional behavior, user stories, acceptance criteria, and non-functional constraints for **HypertrophyOS v1.0 (MVP)**. The objective of v1.0 is to deliver an offline-first mobile hypertrophy tracker capable of logging workouts rapidly on the gym floor, computing RIR-filtered effective muscle volume and tonnage, and generating deterministic double-progression targets for subsequent sessions.

---

## 2. User Stories & Acceptance Criteria

### Epic 1: Exercise Library & Anatomical Mapping (`FR-01`)
* **US-1.1 (Browse & Search Exercises):** As a lifter, I want to search and filter a pre-seeded exercise library by muscle group or movement pattern so I can find movements quickly.
  * *Acceptance Criteria:* Pre-seeded with at least 40 standard hypertrophy exercises; instant local text search ($< 50\text{ ms}$) with zero network dependency.
* **US-1.2 (Create Custom Exercises):** As a lifter, I want to create custom exercises with a primary muscle group and optional secondary muscle weights so my unique gym equipment is tracked accurately.
  * *Acceptance Criteria:* User can specify 1 primary muscle ($1.0$ volume coefficient) and 0–3 secondary muscles ($0.5$ volume coefficient).

### Epic 2: Workout Templates & Mesocycle Structure (`FR-02`)
* **US-2.1 (Manage Workout Templates):** As a lifter, I want to build reusable workout templates (e.g., Push A, Pull A, Legs A) with prescribed exercise order, target rep ranges (e.g., `8–12`), and target RIR (e.g., `2 RIR`).
  * *Acceptance Criteria:* Templates support reordering exercises, editing target sets/rep ranges, and starting an active workout session in 1 tap.
* **US-2.2 (Mesocycle Week Tracking):** As a lifter, I want to group training weeks into a named mesocycle (e.g., "Hypertrophy Block 1 — 6 Weeks") so weekly muscle volume resets cleanly every 7 days or training microcycle.

### Epic 3: High-Speed Active Workout Logger (`FR-03`)
* **US-3.1 (Pre-Filled Set Logging):** As a lifter in the gym, I want each set row pre-filled with my previous session's weight and recommended target reps/RIR so I only tap to confirm or adjust slightly.
  * *Acceptance Criteria:* Completing a set requires $\le 3$ taps; supports decimal weights (e.g., `0.25 kg` / `0.5 lb` increments), integer reps, RIR (`0` to `5+`), and set type (`Warm-up`, `Working`, `Myo-Rep/Drop`).
* **US-3.2 (Auto-Trigger Rest Timer):** As a lifter, I want an unobtrusive countdown rest timer to start automatically when I check off a working set so I maintain consistent inter-set recovery.
  * *Acceptance Criteria:* Configurable default rest duration per exercise (e.g., `120s–180s` compounds, `60s–90s` isolations) with `+15s / -15s` quick adjustments and local haptic/audio alert.
* **US-3.3 (Crash & Background Persistence):** As a lifter, I want every logged set saved immediately to local SQLite so switching apps or locking my phone never loses an active workout.

### Epic 4: Scientific Volume & Tonnage Analytics (`FR-04`)
* **US-4.1 (Stimulating Volume Calculation):** As a lifter, I want only working sets performed at **0–3 RIR** counted toward my weekly muscle volume so warm-ups and junk volume do not inflate my numbers.
  * *Acceptance Criteria:* Sets tagged `Warm-up` or logged with $\text{RIR} \ge 4$ contribute $0.0$ effective sets; sets at $0\text{–}3\text{ RIR}$ contribute $1.0$ to the primary muscle and $0.5$ to mapped secondary muscles.
* **US-4.2 (MEV / MAV / MRV Landmark Gauges):** As a lifter, I want a weekly dashboard showing each muscle group's accumulated effective sets against configurable Minimum Effective Volume (MEV), Maximum Adaptive Volume (MAV), and Maximum Recoverable Volume (MRV) thresholds.
  * *Acceptance Criteria:* Visual status indicators clearly distinguish $< \text{MEV}$ (Under-stimulated), $\text{MEV–MAV}$ (Optimal Growth Zone), $\text{MAV–MRV}$ (High Fatigue), and $> \text{MRV}$ (Overreaching).
* **US-4.3 (Effective Tonnage Tracking):** As a lifter, I want to view session and weekly effective tonnage ($\sum \text{Weight} \times \text{Reps}$ for sets at $0\text{–}3\text{ RIR}$) per exercise and muscle group.

### Epic 5: Automated Double-Progression Engine (`FR-05`)
* **US-5.1 (Next-Session Target Prescription):** As a lifter, I want the app to analyze my completed working sets at the end of a workout and prescribe next session's weight or rep goal using double-progression rules.
  * *Acceptance Criteria:* When all working sets hit the top of the prescribed rep range at or below target RIR, the engine recommends a load increment (e.g., `+2.5 kg` upper / `+5.0 kg` lower) and resets reps to the bottom of the range; otherwise, it prescribes adding `+1 rep` at the same load.

---

## 3. Non-Functional Requirements (`NFR`)
* **NFR-01 (100% Offline Operation):** All read/write operations execute locally via Drift SQLite with zero network calls required.
* **NFR-02 (UI Responsiveness):** Screen transitions and set completion actions must render within $16\text{ ms}$ ($60\text{ fps}$) on mid-range iOS and Android devices.
* **NFR-03 (Data Portability):** Users can export their full workout history as a local JSON/CSV backup file in v1.0.
* **NFR-04 (Unit System Flexibility):** Global toggle between Metric (`kg`) and Imperial (`lb`) units without corrupting historical records.

---

## 4. Explicit Out-of-Scope List (v1.0 Guardrails)
To prevent scope creep and protect v1.0 delivery speed, the following features are **strictly excluded**:
1. Cloud authentication, user accounts, and multi-device sync (deferred to v2.0 Supabase integration).
2. Web analytics dashboard (deferred to v2.0 Next.js client).
3. Calorie, macro, or body-weight nutrition tracking.
4. Social feeds, leaderboards, or workout sharing links.
5. External LLM/AI chat integration inside the mobile app (v1.0 uses deterministic rule-based coaching logic).

---

## 5. Phase 1B Sign-Off & Next Handoff
* **Upstream Artifact:** `docs/00-PRODUCT-BRIEF.md`
* **Next Artifact:** `docs/02-DOMAIN-SPEC.md` (Phase 2 — Sports Scientist mathematical formulas, muscle taxonomy, default MEV/MAV/MRV landmarks, and edge-case rules).