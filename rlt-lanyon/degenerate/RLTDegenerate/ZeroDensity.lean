import RLTDirectional.Generic

/-!
# RLT-LANYON-001F — zero density: generic discontinuity of Euler-type directional fluxes

Two objects are kept apart:
* the intended rational flux, a function of `ρ ≠ 0` only (undefined at `ρ = 0`);
* the totalised Lean function given by the published definitions with `x / 0 = 0`.

The theorems here concern the totalised function. They are stated for any topological space `X`
carrying a state embedding `emb ρ m E` and component functions satisfying the Euler identities

  `Fm i (emb ρ m E) = m i (n·m ρ⁻¹) + n i ((γ-1)(E - (m·m) ρ⁻¹ / 2))`,
  `Fe (emb ρ m E) = (E + (γ-1)(E - (m·m) ρ⁻¹ / 2)) (n·m) ρ⁻¹`

(isothermal: `Fm i (emb ρ m) = m i (n·m ρ⁻¹) + n i (ρ vt²)`), with `ρ⁻¹` Lean's total inverse.
The model files prove these identities for the published fluxes as ring identities.

**Cancellation.** Componentwise blow-up can cancel (for example `γ = 3` with `m ∥ n`, or `γ = 1` with
`n·m = 0`). The proof therefore uses the linear functional `v · Fm` with `v = (n·m) m - c n`,
`c = (γ-1)|m|²/2`, whose `1/ρ` coefficient is `|v|²`; when `v = 0` it splits into three explicit
sub-cases (`m = 0`; `n·m = 0`; `n·m ≠ 0`), each with its own curve and functional. No parameter value
is exceptional.
-/

set_option linter.unusedSimpArgs false
set_option linter.unusedTactic false
set_option linter.unreachableTactic false

namespace RLTDegenerate

open Filter Topology Matrix RLTDirectional

variable {d : ℕ} {X : Type*} [TopologicalSpace X]

theorem continuousAt_lin {p : X} (F : Fin d → X → ℝ) (w : Fin d → ℝ) (h : ∀ i, ContinuousAt (F i) p) :
    ContinuousAt (fun x => ∑ i, w i * F i x) p := by
  show Tendsto _ _ _
  exact tendsto_finsetSum _ fun i _ => tendsto_const_nhds.mul (h i)

theorem sum_lin (v a b : Fin d → ℝ) (α β : ℝ) :
    ∑ i, v i * (a i * α + b i * β) = (v ⬝ᵥ a) * α + (v ⬝ᵥ b) * β := by
  simp only [dotProduct, mul_add, Finset.sum_add_distrib, Finset.sum_mul]
  congr 1 <;> refine Finset.sum_congr rfl fun i _ => by ring

/-- **Compressible**: no continuity at any zero-density state, for any `γ`, when `n ≠ 0`. -/
theorem compressible_not_continuous (emb : ℝ → (Fin d → ℝ) → ℝ → X)
    (hemb : ∀ (r : ℝ → ℝ) (mm : ℝ → Fin d → ℝ) (E : ℝ), Continuous r → Continuous mm →
      ContinuousAt (fun t => emb (r t) (mm t) E) 0)
    (Fm : Fin d → X → ℝ) (Fe : X → ℝ) (n : Fin d → ℝ) (γ : ℝ)
    (hFm : ∀ ρ m E i, Fm i (emb ρ m E) = m i * ((n ⬝ᵥ m) * ρ⁻¹) + n i * ((γ - 1) * (E - (m ⬝ᵥ m) * ρ⁻¹ / 2)))
    (hFe : ∀ ρ m E, Fe (emb ρ m E) = (E + (γ - 1) * (E - (m ⬝ᵥ m) * ρ⁻¹ / 2)) * (n ⬝ᵥ m) * ρ⁻¹)
    (hn : n ≠ 0) (m0 : Fin d → ℝ) (E0 : ℝ) :
    ¬ ((∀ i, ContinuousAt (Fm i) (emb 0 m0 E0)) ∧ ContinuousAt Fe (emb 0 m0 E0)) := by
  rintro ⟨hm, he⟩
  have hN : 0 < n ⬝ᵥ n := (nsq_pos_iff n).2 hn
  by_cases hv : (n ⬝ᵥ m0) • m0 - ((γ - 1) * (m0 ⬝ᵥ m0) / 2) • n ≠ 0
  · -- the functional v · Fm has 1/ρ coefficient |v|² along ρ = t
    generalize hvdef : (n ⬝ᵥ m0) • m0 - ((γ - 1) * (m0 ⬝ᵥ m0) / 2) • n = v at hv
    refine not_continuousAt_of_curve_mul (fun x => ∑ i, v i * Fm i x) (fun t => emb t m0 E0) _ (fun t => t)
      (fun t => v ⬝ᵥ v + t * ((γ - 1) * E0 * (v ⬝ᵥ n))) (hemb _ _ _ continuous_id continuous_const)
      rfl continuousAt_id rfl (by fun_prop) (by simpa using dotProduct_self_eq_zero.not.mpr hv)
      (fun t ht => ?_) (continuousAt_lin Fm v hm)
    simp only [hFm, sum_lin]
    have hvv : v ⬝ᵥ v = (n ⬝ᵥ m0) * (v ⬝ᵥ m0) - ((γ - 1) * (m0 ⬝ᵥ m0) / 2) * (v ⬝ᵥ n) := by
      conv_lhs => rw [← hvdef]
      rw [sub_dotProduct, smul_dotProduct, smul_dotProduct, smul_eq_mul, smul_eq_mul, hvdef,
        dotProduct_comm m0 v, dotProduct_comm n v]
    rw [hvv]; have := ht.ne'; field_simp; ring
  · simp only [ne_eq, not_not] at hv
    by_cases hm0 : m0 = 0
    · subst hm0
      by_cases hg3 : γ ≠ 3
      · -- along (t², t n): n · Fm is constant N² + N(γ-1)(E₀ - N/2); its value at ρ = 0 is N(γ-1)E₀
        refine not_continuousAt_of_curve (fun x => ∑ i, n i * Fm i x) (fun t => emb (t ^ 2) (t • n) E0) _
          (fun _ => (n ⬝ᵥ n) * (n ⬝ᵥ n) + (n ⬝ᵥ n) * ((γ - 1) * (E0 - (n ⬝ᵥ n) / 2))) (hemb _ _ _ (by fun_prop) (by fun_prop))
          (by simp) continuousAt_const ?_ (fun t ht => ?_) (continuousAt_lin Fm n hm)
        · simp only [hFm, sum_lin]; simp
          intro h
          have : (n ⬝ᵥ n) * (n ⬝ᵥ n) * (3 - γ) = 0 := by linarith
          rcases mul_eq_zero.mp this with h' | h'
          · exact hN.ne' (mul_self_eq_zero.mp h')
          · exact hg3 (by linarith)
        · simp only [hFm, sum_lin, dotProduct_smul, smul_dotProduct, smul_eq_mul]
          have := ht.ne'; field_simp
      · -- γ = 3: the energy component along (t², t a n), a ∈ {1, 2} chosen so that 3E₀ ≠ a²N
        simp only [ne_eq, not_not] at hg3
        obtain ⟨a, ha0, ha⟩ : ∃ a : ℝ, a ≠ 0 ∧ 3 * E0 - a ^ 2 * (n ⬝ᵥ n) ≠ 0 := by
          by_cases h1 : 3 * E0 - 1 ^ 2 * (n ⬝ᵥ n) = 0
          · exact ⟨2, by norm_num, by intro h2; nlinarith⟩
          · exact ⟨1, by norm_num, h1⟩
        refine not_continuousAt_of_curve_mul Fe (fun t => emb (t ^ 2) ((t * a) • n) E0) _ (fun t => t)
          (fun _ => (3 * E0 - a ^ 2 * (n ⬝ᵥ n)) * a * (n ⬝ᵥ n)) (hemb _ _ _ (by fun_prop) (by fun_prop)) (by simp)
          continuousAt_id rfl continuousAt_const (mul_ne_zero (mul_ne_zero ha ha0) hN.ne') (fun t ht => ?_) he
        rw [hFe, hg3]
        simp only [dotProduct_smul, smul_dotProduct, smul_eq_mul]
        have := ht.ne'; field_simp; ring
    · by_cases hs : n ⬝ᵥ m0 = 0
      · -- n·m₀ = 0 forces c = 0, hence γ = 1; m₀ · Fm along (t², m₀ + t n) has 1/ρ coefficient |m₀|² N
        have hQ : m0 ⬝ᵥ m0 ≠ 0 := fun h => hm0 (dotProduct_self_eq_zero.mp h)
        have hg1 : γ - 1 = 0 := by
          have h1 : ((γ - 1) * (m0 ⬝ᵥ m0) / 2) • n = 0 := by
            rw [hs, zero_smul, zero_sub, neg_eq_zero] at hv; exact hv
          rcases smul_eq_zero.mp h1 with h | h
          · have : (γ - 1) * (m0 ⬝ᵥ m0) = 0 := by linarith
            exact (mul_eq_zero.mp this).resolve_right hQ
          · exact absurd h hn
        refine not_continuousAt_of_curve_mul (fun x => ∑ i, m0 i * Fm i x) (fun t => emb (t ^ 2) (m0 + t • n) E0) _
          (fun t => t) (fun _ => (m0 ⬝ᵥ m0) * (n ⬝ᵥ n)) (hemb _ _ _ (by fun_prop) (by fun_prop)) (by simp)
          continuousAt_id rfl continuousAt_const (mul_ne_zero hQ hN.ne') (fun t ht => ?_) (continuousAt_lin Fm m0 hm)
        simp only [hFm]
        rw [sum_lin, hg1]
        have h1 : m0 ⬝ᵥ n = 0 := by rw [dotProduct_comm]; exact hs
        simp only [dotProduct_add, dotProduct_smul, smul_eq_mul, h1, hs]
        have := ht.ne'; field_simp; ring
      · -- n·m₀ ≠ 0: then γ ≠ 1 and the energy component along ρ = t blows up like 1/t²
        have hg1 : γ - 1 ≠ 0 := by
          intro h
          rw [h, zero_mul, zero_div, zero_smul, sub_zero] at hv
          rcases smul_eq_zero.mp hv with h' | h'
          · exact hs h'
          · exact hm0 h'
        have hQ : m0 ⬝ᵥ m0 ≠ 0 := fun h => hm0 (dotProduct_self_eq_zero.mp h)
        refine not_continuousAt_of_curve_mul Fe (fun t => emb t m0 E0) _ (fun t => t ^ 2)
          (fun t => (γ * E0 * t - (γ - 1) * (m0 ⬝ᵥ m0) / 2) * (n ⬝ᵥ m0)) (hemb _ _ _ continuous_id continuous_const) rfl
          (by fun_prop) (by simp) (by fun_prop) ?_ (fun t ht => ?_) he
        · simp only [mul_zero, zero_sub]
          exact mul_ne_zero (by
            intro h; have : (γ - 1) * (m0 ⬝ᵥ m0) = 0 := by linarith
            rcases mul_eq_zero.mp this with h' | h'
            · exact hg1 h'
            · exact hQ h') hs
        · rw [hFe]; have := ht.ne'; field_simp; ring

/-- **Isothermal**: no continuity of the momentum components at any zero-density state when `n ≠ 0`. -/
theorem isothermal_not_continuous (emb : ℝ → (Fin d → ℝ) → X)
    (hemb : ∀ (r : ℝ → ℝ) (mm : ℝ → Fin d → ℝ), Continuous r → Continuous mm →
      ContinuousAt (fun t => emb (r t) (mm t)) 0)
    (Fm : Fin d → X → ℝ) (n : Fin d → ℝ) (vt2 : ℝ)
    (hFm : ∀ ρ m i, Fm i (emb ρ m) = m i * ((n ⬝ᵥ m) * ρ⁻¹) + n i * (ρ * vt2))
    (hn : n ≠ 0) (m0 : Fin d → ℝ) :
    ¬ ∀ i, ContinuousAt (Fm i) (emb 0 m0) := by
  intro hm
  have hN : 0 < n ⬝ᵥ n := (nsq_pos_iff n).2 hn
  by_cases hm0 : m0 = 0
  · subst hm0
    refine not_continuousAt_of_curve (fun x => ∑ i, n i * Fm i x) (fun t => emb (t ^ 2) (t • n)) _
      (fun t => (n ⬝ᵥ n) * (n ⬝ᵥ n) + (n ⬝ᵥ n) * (t ^ 2 * vt2)) (hemb _ _ (by fun_prop) (by fun_prop)) (by simp) (by fun_prop)
      ?_ (fun t ht => ?_) (continuousAt_lin Fm n hm)
    · simp only [hFm, sum_lin]; simp; exact hn
    · simp only [hFm, sum_lin, dotProduct_smul, smul_eq_mul]
      have := ht.ne'; field_simp
  · have hQ : m0 ⬝ᵥ m0 ≠ 0 := fun h => hm0 (dotProduct_self_eq_zero.mp h)
    by_cases hs : n ⬝ᵥ m0 = 0
    · refine not_continuousAt_of_curve_mul (fun x => ∑ i, m0 i * Fm i x) (fun t => emb (t ^ 2) (m0 + t • n)) _
        (fun t => t) (fun _ => (m0 ⬝ᵥ m0) * (n ⬝ᵥ n)) (hemb _ _ (by fun_prop) (by fun_prop)) (by simp) continuousAt_id rfl
        continuousAt_const (mul_ne_zero hQ hN.ne') (fun t ht => ?_) (continuousAt_lin Fm m0 hm)
      simp only [hFm, sum_lin, dotProduct_add, dotProduct_smul, smul_eq_mul]
      have hs' : m0 ⬝ᵥ n = 0 := by rw [dotProduct_comm]; exact hs
      have h2 : n ⬝ᵥ m0 = 0 := hs
      rw [hs', h2]
      have := ht.ne'; field_simp; ring
    · refine not_continuousAt_of_curve_mul (fun x => ∑ i, ((n ⬝ᵥ m0) * m0 i) * Fm i x) (fun t => emb t m0) _
        (fun t => t) (fun t => (n ⬝ᵥ m0) * (n ⬝ᵥ m0) * (m0 ⬝ᵥ m0) + (n ⬝ᵥ m0) * (n ⬝ᵥ m0) * (t ^ 2 * vt2)) (hemb _ _ continuous_id continuous_const) rfl
        continuousAt_id rfl (by fun_prop) (by simp [hs, hQ]) (fun t ht => ?_)
        (continuousAt_lin Fm (fun i => (n ⬝ᵥ m0) * m0 i) hm)
      simp only [hFm, sum_lin]
      have e1 : (fun i => (n ⬝ᵥ m0) * m0 i) ⬝ᵥ m0 = (n ⬝ᵥ m0) * (m0 ⬝ᵥ m0) := by
        simp only [dotProduct, Finset.mul_sum, mul_assoc]
      have e2 : (fun i => (n ⬝ᵥ m0) * m0 i) ⬝ᵥ n = (n ⬝ᵥ m0) * (n ⬝ᵥ m0) := by
        conv_rhs => rw [dotProduct]
        simp only [dotProduct, Finset.mul_sum, mul_assoc, mul_comm (m0 _) (n _)]
      rw [e1, e2]
      have := ht.ne'; field_simp

end RLTDegenerate
