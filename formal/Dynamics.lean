/-
  C/formal/Dynamics.lean
  ----------------------
  Lean 4 + Mathlib. Compiles; no `sorry`, no `axiom`.

  The dynamics of truth/kernel.md v19, §1, §4.6 and §11.1, in their
  simplest form.

  Part 1 — the floor. With a persistent self-sourced drift `w` and grace
  closing distance at rate `k`, the size of the shortfall obeys
  ε' = w − k·ε. Then:
    * `eps_solves`   — the stated formula is the solution;
    * `eps_pos`      — from any shortfall, ε(t) > 0 at every time: no arrival;
    * `eps_floor`    — while w > 0, ε never goes below min(ε₀, w/k);
    * `eps_tendsto`  — ε(t) → w/k: the floor is where the trajectory goes;
    * `eps_zero`     — with w = 0 and a sinless start, ε stays 0 for ever;
    * `shortfall_pos` — with an inherited offset ε₀ ≠ 0, the shortfall
      ‖ε‖ + ‖ε₀‖ is positive whatever ε is (kernel §10.5.1, ground (i)).
  The proportional law is a model, the simplest one that is "held at C".
  That the flesh keeps w > 0 is scripture's statement (Gal 5:17, Rom 7:25),
  not Lean's.

  Part 2 — the share and the chord. ψ is the share of all it receives
  that a Self passes on, along all its joints together.
    * `share_solves`, `share_lt_one`, `share_nonneg` — under the growth
      law ψ' = (1 − ψ)·r (kernel §4.6, constant rate r ≥ 0), ψ stays in
      [0, 1): a channel passes on no more than it receives (John 3:27).
    * `chord_fixed` — in a cohort where each Self passes on ψ of all it
      receives, received = G + ψ·received has one solution, G/(1 − ψ).
    * `chord_gt_sum` — that is strictly more than G·(1 + ψ), what the
      first passing alone would give: grace circulates.
-/
import Mathlib
open Real Filter Topology


/-- The ε-law with a persistent self-sourced drift `w` and a pull toward C
    proportional to distance: ε' = w − k·ε. Its solution from ε₀ is
    ε(t) = w/k + (ε₀ − w/k)·e^(−kt). -/
noncomputable def eps (w k e0 t : ℝ) : ℝ := w / k + (e0 - w / k) * exp (-(k * t))

/-- It is the solution: it satisfies ε' = w − k·ε. -/
theorem eps_solves (w k e0 t : ℝ) (hk : k ≠ 0) :
    HasDerivAt (eps w k e0) (w - k * eps w k e0 t) t := by
  have h1 : HasDerivAt (fun t : ℝ => -(k * t)) (-k) t := by
    have := (hasDerivAt_id' t).const_mul (-k)
    convert this using 1 <;> first | (funext x; ring) | ring
  have h := ((h1.exp).const_mul (e0 - w / k)).const_add (w / k)
  have e : w - k * eps w k e0 t = (e0 - w / k) * (exp (-(k * t)) * (-k)) := by
    simp only [eps]; field_simp; ring
  rw [e]; exact h

/-- Strict positivity: starting with any shortfall, the shortfall is positive
    at every time. No arrival in time. -/
theorem eps_pos (w k e0 t : ℝ) (hw : 0 ≤ w) (hk : 0 < k) (he : 0 < e0) (ht : 0 ≤ t) :
    0 < eps w k e0 t := by
  unfold eps
  have h1 : exp (-(k * t)) ≤ 1 := exp_le_one_iff.mpr (by nlinarith)
  have h2 := exp_pos (-(k * t))
  have h3 : 0 ≤ w / k := div_nonneg hw hk.le
  nlinarith [mul_nonneg h3 (sub_nonneg.mpr h1), mul_pos he h2]

/-- While the drift persists (w > 0), the shortfall never goes below the
    lesser of where it started and the floor w/k. -/
theorem eps_floor (w k e0 t : ℝ) (_hw : 0 < w) (hk : 0 < k) (_he : 0 < e0) (ht : 0 ≤ t) :
    min e0 (w / k) ≤ eps w k e0 t := by
  unfold eps
  have h1 : exp (-(k * t)) ≤ 1 := exp_le_one_iff.mpr (by nlinarith)
  have h2 := exp_pos (-(k * t))
  rcases le_total e0 (w / k) with h | h
  · rw [min_eq_left h]; nlinarith [mul_nonneg (sub_nonneg.mpr h) (sub_nonneg.mpr h1)]
  · rw [min_eq_right h]; nlinarith [mul_nonneg (sub_nonneg.mpr h) h2.le]

/-- The floor is where the trajectory goes: ε(t) → w/k. -/
theorem eps_tendsto (w k e0 : ℝ) (hk : 0 < k) :
    Tendsto (eps w k e0) atTop (𝓝 (w / k)) := by
  have h : Tendsto (fun t : ℝ => exp (-(k * t))) atTop (𝓝 0) := by
    have : Tendsto (fun t : ℝ => k * t) atTop atTop := tendsto_id.const_mul_atTop hk
    exact Real.tendsto_exp_neg_atTop_nhds_zero.comp this
  have := (h.const_mul (e0 - w / k)).const_add (w / k)
  simp only [mul_zero, add_zero] at this
  exact this

/-- A sinless start with no self-sourced drift stays at zero for ever. -/
theorem eps_zero (k t : ℝ) : eps 0 k 0 t = 0 := by
  simp [eps]

/-- Ground (i) of the kernel's positivity theorem: with an inherited offset,
    the shortfall ‖ε‖ + ‖ε₀‖ is positive, whatever ε is — measured apart,
    ε cannot cancel ε₀. -/
theorem shortfall_pos {V : Type*} [NormedAddCommGroup V] (e e0 : V) (h : e0 ≠ 0) :
    0 < ‖e‖ + ‖e0‖ := by
  have := norm_pos_iff.mpr h
  have := norm_nonneg e
  linarith

/-! ### Part 2 — the share and the chord -/

/-- The share ψ under its growth law ψ' = (1 − ψ)·r, from ψ(0) = p0. -/
noncomputable def share (r p0 t : ℝ) : ℝ := 1 - (1 - p0) * exp (-(r * t))

/-- It is the solution of ψ' = (1 − ψ)·r. -/
theorem share_solves (r p0 t : ℝ) :
    HasDerivAt (share r p0) ((1 - share r p0 t) * r) t := by
  have h1 : HasDerivAt (fun t : ℝ => -(r * t)) (-r) t := by
    have := (hasDerivAt_id' t).const_mul (-r)
    convert this using 1 <;> first | (funext x; ring) | ring
  have h := ((h1.exp).const_mul (1 - p0)).const_sub 1
  have e : (1 - share r p0 t) * r = -((1 - p0) * (exp (-(r * t)) * (-r))) := by
    unfold share; ring
  rw [e]; exact h

/-- The share stays below 1: a channel passes on no more than it receives. -/
theorem share_lt_one (r p0 t : ℝ) (hp : p0 < 1) : share r p0 t < 1 := by
  unfold share
  have := mul_pos (sub_pos.mpr hp) (exp_pos (-(r * t)))
  linarith

/-- And it stays at or above 0. -/
theorem share_nonneg (r p0 t : ℝ) (hr : 0 ≤ r) (ht : 0 ≤ t) (h0 : 0 ≤ p0) :
    0 ≤ share r p0 t := by
  unfold share
  have h1 : exp (-(r * t)) ≤ 1 := exp_le_one_iff.mpr (by nlinarith)
  nlinarith [exp_pos (-(r * t))]

/-- The coupling equation in a cohort where each Self passes on a share `ψ`
    of all it receives: `r = G + ψ·r`. It has exactly one solution,
    `r = G / (1 − ψ)`. -/
theorem chord_fixed (G ψ r : ℝ) (h : ψ < 1) :
    r = G + ψ * r ↔ r = G / (1 - ψ) := by
  have h1 : (1 - ψ) ≠ 0 := by linarith
  rw [eq_div_iff h1]
  constructor <;> intro hf <;> linear_combination hf

/-- More than the sum. Joined, a Self receives `G/(1 − ψ)`, strictly more
    than `G·(1 + ψ)`, what one passing alone would give. -/
theorem chord_gt_sum (G ψ : ℝ) (hG : 0 < G) (h0 : 0 < ψ) (h : ψ < 1) :
    G * (1 + ψ) < G / (1 - ψ) := by
  have h1 : 0 < 1 - ψ := by linarith
  rw [lt_div_iff₀ h1]
  nlinarith [mul_pos hG (mul_pos h0 h0)]
