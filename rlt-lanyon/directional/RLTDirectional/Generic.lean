import RLTHyperbolicity.Generic

/-!
# RLT-LANYON-001E — reusable lemmas for arbitrary directions

* `nsq n = ∑ nᵢ²` and `nsq_pos_iff`: `n ≠ 0 ↔ 0 < nsq n` (no division by `|n|` anywhere).
* `matCLM_add`, `matCLM_smul`: the Jacobian-as-linear-map is linear in the matrix, so directional
  derivatives are obtained by composing the 001D coordinate-derivative theorems.
* `cols_linearIndependent`, `subfamily_linearIndependent`: columns of an invertible eigenvector matrix
  (and any subfamily, e.g. the advective block) are linearly independent.
* `zero_realDiagonalizable`: the zero matrix has a real eigenbasis.
* `not_continuousAt_of_curve_mul`, `not_continuousAt_of_curve`: discontinuity along a curve
  (blow-up, or a limit different from the value). Used for the `ρ = 0` question.
-/

namespace RLTDirectional

open Matrix RLTHyperbolicity Filter Topology

variable {k n : ℕ}

/-- `n · n`. -/
def nsq (v : Fin k → ℝ) : ℝ := ∑ i, v i * v i

theorem nsq_nonneg (v : Fin k → ℝ) : 0 ≤ nsq v :=
  Finset.sum_nonneg fun i _ => mul_self_nonneg (v i)

theorem nsq_pos_iff (v : Fin k → ℝ) : 0 < nsq v ↔ v ≠ 0 := by
  constructor
  · intro h h0; simp [nsq, h0] at h
  · intro hv
    obtain ⟨i, hi⟩ := Function.ne_iff.mp hv
    exact lt_of_lt_of_le (mul_self_pos.mpr hi)
      (Finset.single_le_sum (f := fun j => v j * v j) (fun j _ => mul_self_nonneg (v j)) (Finset.mem_univ i))

theorem nsq_eq_zero_iff (v : Fin k → ℝ) : nsq v = 0 ↔ v = 0 := by
  rw [← not_iff_not]
  change nsq v ≠ 0 ↔ v ≠ 0
  rw [← nsq_pos_iff]; exact ⟨fun h => lt_of_le_of_ne (nsq_nonneg v) (Ne.symm h), ne_of_gt⟩

theorem nsq_single (i : Fin k) : nsq (Pi.single i (1 : ℝ)) = 1 := by
  simp [nsq, Pi.single_apply]

theorem matCLM_add (A B : Matrix (Fin n) (Fin n) ℝ) : matCLM (A + B) = matCLM A + matCLM B := by
  ext v i; simp [Matrix.add_mulVec]

theorem matCLM_smul (c : ℝ) (A : Matrix (Fin n) (Fin n) ℝ) : matCLM (c • A) = c • matCLM A := by
  ext v i; simp [Matrix.smul_mulVec]

theorem cols_linearIndependent {R : Matrix (Fin n) (Fin n) ℝ} (hR : R.det ≠ 0) :
    LinearIndependent ℝ (fun j => fun i => R i j) := by
  exact Matrix.linearIndependent_cols_of_det_ne_zero hR

theorem subfamily_linearIndependent {R : Matrix (Fin n) (Fin n) ℝ} (hR : R.det ≠ 0) {ι : Type*}
    (f : ι → Fin n) (hf : Function.Injective f) :
    LinearIndependent ℝ (fun j => fun i => R i (f j)) :=
  (cols_linearIndependent hR).comp f hf

/-- Assemble `A R = R diag(d)` from the column eigen-equations. -/
theorem mul_diagonal_of_cols {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ}
    (h : ∀ j, A *ᵥ (fun i => R i j) = d j • (fun i => R i j)) : A * R = R * Matrix.diagonal d := by
  ext i j
  have := congrFun (h j) i
  simp only [Matrix.mulVec, dotProduct, Pi.smul_apply, smul_eq_mul] at this
  rw [Matrix.mul_apply, this, Matrix.mul_diagonal]; ring

theorem zero_realDiagonalizable : RealDiagonalizable (0 : Matrix (Fin n) (Fin n) ℝ) :=
  ⟨1, 0, by simp, by simp⟩

/-- **Discontinuity test (blow-up).** If `f (γ t) · w t = g t` for `t > 0`, where `γ → p`,
`w → 0` and `g → g 0 ≠ 0`, then `f` is not continuous at `p`. -/
theorem not_continuousAt_of_curve_mul {E : Type*} [TopologicalSpace E] (f : E → ℝ) (γ : ℝ → E) (p : E)
    (w g : ℝ → ℝ) (hγ : ContinuousAt γ 0) (hγ0 : γ 0 = p) (hw : ContinuousAt w 0) (hw0 : w 0 = 0)
    (hg : ContinuousAt g 0) (hg0 : g 0 ≠ 0) (h : ∀ t : ℝ, 0 < t → f (γ t) * w t = g t) :
    ¬ ContinuousAt f p := by
  intro hc
  have h1 : Tendsto (fun t => f (γ t) * w t) (𝓝 0) (𝓝 (f p * 0)) := by
    have hf : Tendsto (fun t => f (γ t)) (𝓝 0) (𝓝 (f p)) := by
      simpa [Function.comp_def, hγ0] using (hc.comp_of_eq hγ hγ0).tendsto
    have hw' : Tendsto w (𝓝 0) (𝓝 0) := by simpa [hw0] using hw.tendsto
    exact hf.mul hw'
  have h2 : Tendsto (fun t => f (γ t) * w t) (𝓝[>] 0) (𝓝 (g 0)) := by
    refine (hg.tendsto.mono_left nhdsWithin_le_nhds).congr' ?_
    filter_upwards [self_mem_nhdsWithin] with t (ht : 0 < t)
    exact (h t ht).symm
  have := tendsto_nhds_unique h2 (h1.mono_left nhdsWithin_le_nhds)
  simp at this
  exact hg0 this

/-- **Discontinuity test (wrong limit).** If `f (γ t) = g t` for `t > 0`, where `γ → p` and
`g → g 0 ≠ f p`, then `f` is not continuous at `p`. -/
theorem not_continuousAt_of_curve {E : Type*} [TopologicalSpace E] (f : E → ℝ) (γ : ℝ → E) (p : E)
    (g : ℝ → ℝ) (hγ : ContinuousAt γ 0) (hγ0 : γ 0 = p) (hg : ContinuousAt g 0) (hne : g 0 ≠ f p)
    (h : ∀ t : ℝ, 0 < t → f (γ t) = g t) : ¬ ContinuousAt f p := by
  intro hc
  have h1 : Tendsto (fun t => f (γ t)) (𝓝 0) (𝓝 (f p)) := by
    simpa [Function.comp_def, hγ0] using (hc.comp_of_eq hγ hγ0).tendsto
  have h2 : Tendsto (fun t => f (γ t)) (𝓝[>] 0) (𝓝 (g 0)) := by
    refine (hg.tendsto.mono_left nhdsWithin_le_nhds).congr' ?_
    filter_upwards [self_mem_nhdsWithin] with t (ht : 0 < t)
    exact (h t ht).symm
  exact hne (tendsto_nhds_unique h2 (h1.mono_left nhdsWithin_le_nhds))

end RLTDirectional
