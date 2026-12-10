# Exercise Science & Domain Specification (DOC-02): HypertrophyOS v1.0

| Attribute | Details |
| :--- | :--- |
| **Document ID** | `docs/02-DOMAIN-SPEC.md` |
| **Lifecycle Stage** | Phase 2 — Domain Modeling & Scientific Rules |
| **Owners** | Sports Scientist (SME) & Tech Lead |
| **Upstream References** | `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md` |
| **Status** | Approved |

---

## 1. Purpose & Architectural Mandate
This specification defines the exact, deterministic mathematical rules governing **HypertrophyOS v1.0**. Every formula, threshold, enum, and edge case in this document must be implemented inside `lib/domain/` as **pure Dart functions** with zero dependencies on Flutter widgets or Drift SQLite storage, and verified via automated unit tests (`flutter test`).

---

## 2. Canonical Muscle Group Taxonomy (`MuscleGroup`)
All exercises, fractional volume multipliers, and weekly MEV/MAV/MRV landmarks must reference the following **14 canonical muscle group identifiers**:

| Enum Key (`MuscleGroup`) | Display Name | Region | Default Weekly MEV | Default Weekly MAV | Default Weekly MRV |
| :--- | :--- | :--- | :---: | :---: | :---: |
| `chest` | Chest (Pectorals) | Upper Push | 8 | 12–18 | 22 |
| `lats` | Lats (Latissimus Dorsi) | Upper Pull | 8 | 14–20 | 25 |
| `upperBack` | Upper Back (Traps / Rhomboids) | Upper Pull | 6 | 12–18 | 22 |
| `anteriorDelts` | Anterior Deltoids | Upper Push | 0 | 6–10 | 14 |
| `lateralDelts` | Lateral Deltoids | Upper Push | 8 | 16–22 | 26 |
| `rearDelts` | Rear Deltoids | Upper Pull | 6 | 12–18 | 22 |
| `biceps` | Biceps Brachii | Upper Pull | 6 | 14–20 | 24 |
| `triceps` | Triceps Brachii | Upper Push | 6 | 10–14 | 18 |
| `quads` | Quadriceps | Lower Push | 8 | 12–18 | 20 |
| `hamstrings` | Hamstrings | Lower Pull | 6 | 10–16 | 20 |
| `glutes` | Glutes | Lower Pull | 4 | 8–14 | 18 |
| `calves` | Calves (Gastroc / Soleus) | Lower | 6 | 10–16 | 20 |
| `absCore` | Abs & Core | Core | 4 | 8–14 | 18 |
| `forearms` | Forearms & Grip | Upper Pull | 2 | 6–10 | 14 |

> **Invariant Rule:** Users may customize their personal `MEV`, `MAV_low`, `MAV_high`, and `MRV` values per muscle group in settings, subject to: $0 \le \text{MEV} \le \text{MAV}_{\text{low}} \le \text{MAV}_{\text{high}} \le \text{MRV}$.

---

## 3. Stimulating Set & Fractional Volume Model

### 3.1 Set Qualification Rules
Each logged set $s$ contains:
* `setType`: `warmup` | `working` | `myoDrop`
* `weightKg`: double ($\ge 0.0$, stored internally in kilograms)
* `reps`: integer ($\ge 0$)
* `rir`: double or integer ($0.0 \le \text{rir} \le 10.0$, where $0$ = muscular failure)

A set's **Stimulus Qualification Multiplier ($Q_s$)** is defined as:
$$Q_s = \begin{cases} 0.0 & \text{if } \text{setType} == \text{warmup} \\ 0.0 & \text{if } \text{reps} == 0 \text{ or } \text{rir} > 3.0 \\ 1.0 & \text{if } \text{setType} \in \{\text{working}, \text{myoDrop}\} \text{ and } 0.0 \le \text{rir} \le 3.0 \end{cases}$$

### 3.2 Fractional Muscle Volume Distribution
Each exercise $e$ maps to:
* Exactly **1 primary muscle** $m_p$ with coefficient $c_p = 1.0$.
* **0 to 3 secondary muscles** $m_{s,i}$ with coefficient $c_{s,i} \in \{0.25, 0.50\}$.

For any set $s$ performed on exercise $e$, the **Effective Set Volume ($V_{s,m}$)** credited to muscle $m$ is:
$$V_{s,m} = Q_s \times c_{e,m}$$

#### Canonical Compound Mapping Examples
* **Flat Barbell Bench Press:** `chest: 1.0`, `anteriorDelts: 0.5`, `triceps: 0.5`
* **Pull-Up / Lat Pulldown:** `lats: 1.0`, `biceps: 0.5`, `rearDelts: 0.25`
* **Barbell Back Squat:** `quads: 1.0`, `glutes: 0.5`, `absCore: 0.25`
* **Romanian Deadlift (RDL):** `hamstrings: 1.0`, `glutes: 0.5`, `upperBack: 0.25`
* **Dumbbell Lateral Raise:** `lateralDelts: 1.0` (no secondary muscles)

---

## 4. Tonnage & Estimated 1RM Formulas

### 4.1 Load Resolution (External vs. Bodyweight Exercises)
All weights are persisted in canonical **kilograms (`kg`)** at full floating-point precision and converted to pounds (`lb = kg * 2.20462262`) strictly in the presentation layer.
* **Standard Weighted Exercise:** $\text{EffectiveLoad}_s = \text{weightKg}_s$
* **Bodyweight / Assisted Exercise:** $\text{EffectiveLoad}_s = \max(0.0, \text{userBodyweightKg} + \text{addedWeightKg}_s)$ (where `addedWeightKg` is negative for machine/band assistance).

### 4.2 Raw vs. Effective Tonnage
* **Raw Session Tonnage:** $\sum_{\forall s} (\text{EffectiveLoad}_s \times \text{reps}_s)$
* **Effective (Stimulating) Tonnage:** $\sum_{\forall s} (Q_s \times \text{EffectiveLoad}_s \times \text{reps}_s)$
  *(Warm-up sets and sets with $\text{RIR} > 3$ contribute $0.0\text{ kg}$ to Effective Tonnage.)*

### 4.3 Estimated 1-Rep Max ($\text{e1RM}$)
For qualifying working sets ($Q_s = 1.0$ and $1 \le \text{reps}_s \le 15$), effective repetitions to failure are $R_{\text{eff}} = \text{reps}_s + \text{rir}_s$, and $\text{e1RM}$ is computed via the RIR-adjusted Epley equation:
$$\text{e1RM}_s = \begin{cases} \text{EffectiveLoad}_s & \text{if } R_{\text{eff}} \le 1.0 \\ \text{EffectiveLoad}_s \times \left(1 + \frac{R_{\text{eff}}}{30.0}\right) & \text{if } R_{\text{eff}} > 1.0 \end{cases}$$

---

## 5. Weekly Volume Landmark Classification
Given a muscle group's accumulated weekly effective sets $V_{\text{week}, m} = \sum V_{s,m}$ over the active 7-day microcycle:

| Volume Zone | Condition | Coaching Status & UI Badge |
| :--- | :--- | :--- |
| **Maintenance / Below MEV** | $V_{\text{week}, m} < \text{MEV}$ | `underMeV` — Below growth threshold; add 1–2 sets next week if recovered. |
| **Optimal Growth (MEV–MAV)** | $\text{MEV} \le V_{\text{week}, m} \le \text{MAV}_{\text{high}}$ | `optimalGrowth` — Productive hypertrophy zone. |
| **High Fatigue (MAV–MRV)** | $\text{MAV}_{\text{high}} < V_{\text{week}, m} \le \text{MRV}$ | `highFatigue` — Approaching recovery ceiling; monitor soreness & performance. |
| **Overreaching (> MRV)** | $V_{\text{week}, m} > \text{MRV}$ | `overMrv` — Exceeds recoverable volume; trigger deload or reduce sets. |

---

## 6. Deterministic Double-Progression Engine
Each template exercise prescription specifies:
* Target Rep Range: $[R_{\min}, R_{\max}]$ (e.g., `[8, 12]`)
* Target RIR Ceiling: $\text{RIR}_{\text{target}}$ (e.g., `2.0`)
* Load Increment Step ($\Delta W$): `2.5 kg` for upper-body compounds, `5.0 kg` for lower-body compounds, `1.25 kg` for isolations (user-overridable).

At session completion, evaluate all logged **working sets** ($S_{\text{work}}$, excluding `warmup`):

1. **Rule 1 — Load Progression (`increaseLoad`):**
   * *Condition:* $S_{\text{work}}$ is non-empty, AND **every** working set satisfies $\text{reps}_s \ge R_{\max}$ AND $\text{rir}_s \le \text{RIR}_{\text{target}}$.
   * *Prescription:* Next load = $\text{currentWeightKg} + \Delta W$; Next rep target = $R_{\min}$ across all sets.
2. **Rule 2 — Rep Progression (`increaseReps`):**
   * *Condition:* Rule 1 is false, AND **every** working set satisfies $\text{reps}_s \ge R_{\min}$ AND $\text{rir}_s \le \text{RIR}_{\text{target}} + 1.0$.
   * *Prescription:* Next load = $\text{currentWeightKg}$; Next rep target = $\min(R_{\max}, \lfloor\text{mean}(\text{reps})\rfloor + 1)$.
3. **Rule 3 — Consolidate / Hold (`holdTarget`):**
   * *Condition:* At least one working set fell below $R_{\min}$ OR exceeded $\text{RIR}_{\text{target}} + 1.0$, without severe regression.
   * *Prescription:* Next load = $\text{currentWeightKg}$; Repeat previous rep target.
4. **Rule 4 — Fatigue / Deload Flag (`reduceLoad`):**
   * *Condition:* Average reps across working sets dropped by $\ge 2$ reps compared to the prior session at the same or lower load while $\text{rir}_s \le 1.0$.
   * *Prescription:* Flag local fatigue; recommend $-10\%$ load deload or $-1$ working set.

---

## 7. Golden Unit-Test Verification Vectors (`test/domain/`)
OpenCode must encode the following deterministic test vectors directly into `test/domain/`:

1. **Vector A (Warm-up & Junk Volume Filtering):**
   * *Input:* Flat Barbell Bench Press (`chest: 1.0, anteriorDelts: 0.5, triceps: 0.5`):
     * Set 1 (`warmup`): `40 kg × 12 reps @ 5 RIR`
     * Set 2 (`working`): `80 kg × 10 reps @ 4 RIR` (junk volume)
     * Set 3 (`working`): `80 kg × 10 reps @ 2 RIR`
     * Set 4 (`working`): `80 kg × 9 reps @ 1 RIR`
   * *Expected Output:*
     * Effective Sets: `chest = 2.0`, `anteriorDelts = 1.0`, `triceps = 1.0`
     * Raw Tonnage: `480 + 800 + 800 + 720 = 2,800.0 kg`
     * Effective Tonnage: `0 + 0 + 800 + 720 = 1,520.0 kg`
2. **Vector B (Double Progression — Load Jump):**
   * *Input:* Prescription `3 sets × 8–12 reps @ 2 RIR`, step $\Delta W = 2.5\text{ kg}$. Logged working sets at `70.0 kg`: `12 @ 2 RIR`, `12 @ 2 RIR`, `12 @ 1 RIR`.
   * *Expected Output:* Action = `increaseLoad`, Next Load = `72.5 kg`, Next Target Reps = `8`.
3. **Vector C (Double Progression — Rep Climb):**
   * *Input:* Same prescription (`8–12 reps @ 2 RIR`). Logged working sets at `70.0 kg`: `11 @ 2 RIR`, `10 @ 2 RIR`, `9 @ 1 RIR`.
   * *Expected Output:* Action = `increaseReps`, Next Load = `70.0 kg`, Next Target Reps = `11`.

---

## 8. Phase 2 Sign-Off & Next Handoff
* **Upstream Artifacts:** `docs/00-PRODUCT-BRIEF.md`, `docs/01-PRD.md`
* **Next Artifact:** `docs/03-UX-FLOWS.md` (Phase 3A — UI/UX Designer screen flows, 3-tap logging interaction map, and "Kinetic Obsidian" design token system).