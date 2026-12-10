import RLTLanyon.Characteristic

/-!
# RLT-LANYON-001A — Objective 4: the specification's state assumptions allow `p < 0`

The upstream specification (`specifications/compressible_euler_1d.rkt`) lists
`state-assumptions (> rho 0.0) (> energy 0.0)` and `parameters-assumptions (> gas_gamma 1.0)`.
The published C predicate `compressible_euler_1d_state_valid` checks the same two conditions.
This file exhibits a state that satisfies all three conditions and has negative pressure, and
records what the upstream Lean definitions and the true Jacobian do there.
-/

namespace RLTLanyon.CompressibleEuler1D

open compressible_euler_1d Matrix

/-- `ρ = 1, m = 2, E = 1`. -/
def U₀ : State := ⟨1, 2, 1⟩
/-- `γ = 7/5` (air; the intake C harness used `1.4`). -/
noncomputable def P₀ : Parameters := ⟨7 / 5⟩
def C₀ : Coordinates := ⟨0⟩

/-- The specification's three assumptions hold at `(P₀, U₀)`. -/
theorem spec_assumptions_hold : 0 < U₀.rho ∧ 0 < U₀.energy ∧ 1 < P₀.gas_gamma := by
  norm_num [U₀, P₀]

theorem pressure_neg : pressure P₀ U₀ = -2 / 5 := by
  norm_num [pressure, U₀, P₀]

theorem not_admissible : ¬ Admissible P₀ U₀ := fun h => by
  have := h.pressure_pos; rw [pressure_neg] at this; norm_num at this

theorem soundSpeedSq_neg : soundSpeedSq P₀ U₀ = -14 / 25 := by
  norm_num [soundSpeedSq, pressure, U₀, P₀]

/-- The upstream eigenvalue expressions collapse to a single value: `Real.sqrt` of the
negative radicand is `0` in Mathlib, so `λ₁ = λ₂ = λ₃ = 2`. -/
theorem upstream_lambdas_collapse :
    (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda1 = 2 ∧
    (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda2 = 2 ∧
    (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda3 = 2 := by
  obtain ⟨h1, h2, h3⟩ := lambda_eq C₀ P₀ U₀
  have hs : Real.sqrt (soundSpeedSq P₀ U₀) = 0 :=
    Real.sqrt_eq_zero'.mpr (by rw [soundSpeedSq_neg]; norm_num)
  rw [h1, h2, h3, hs]; norm_num [U₀]

/-- The upstream `xHyperbolicity` and `xWaveStability` theorems hold at this state, as they do
at every state: their statements carry no admissibility hypothesis. -/
theorem upstream_theorems_hold_here :
    ((∃ r1 : ℝ, r1 = (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda1) ∧
     (∃ r2 : ℝ, r2 = (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda2) ∧
     (∃ r3 : ℝ, r3 = (xFluxJacobianEigenExprs C₀ P₀ U₀).lambda3)) ∧
    ((|(xWaveSpeedExprs C₀ P₀ U₀).mu1| ≥ |(xFluxJacobianEigenExprs C₀ P₀ U₀).lambda1|) ∧
     (|(xWaveSpeedExprs C₀ P₀ U₀).mu2| ≥ |(xFluxJacobianEigenExprs C₀ P₀ U₀).lambda2|) ∧
     (|(xWaveSpeedExprs C₀ P₀ U₀).mu3| ≥ |(xFluxJacobianEigenExprs C₀ P₀ U₀).lambda3|)) :=
  ⟨xHyperbolicity C₀ P₀ U₀, xWaveStability C₀ P₀ U₀⟩

/-- The true characteristic polynomial at `(P₀, U₀)`:
`det (J - μ I) = -(μ - 2) ((μ - 2)² + 14/25)`. -/
theorem det_jac_sub_smul_U₀ (μ : ℝ) :
    (jacMatrix C₀ P₀ U₀ - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det =
      -((μ - 2) * ((μ - 2) ^ 2 + 14 / 25)) := by
  rw [Matrix.det_fin_three]
  simp [jacMatrix, xFluxJacobianExprs, U₀, P₀]
  norm_num
  ring

/-- At `(P₀, U₀)` the Jacobian has exactly one real eigenvalue, `2`. -/
theorem charEq_iff_U₀ (μ : ℝ) :
    (jacMatrix C₀ P₀ U₀ - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 ↔ μ = 2 := by
  rw [det_jac_sub_smul_U₀]
  constructor
  · intro h
    have hq : (μ - 2) ^ 2 + 14 / 25 ≠ 0 := by positivity
    have : (μ - 2) * ((μ - 2) ^ 2 + 14 / 25) = 0 := by linarith
    rcases mul_eq_zero.mp this with h' | h'
    · linarith
    · exact absurd h' hq
  · rintro rfl; ring

theorem jac_U₀_ne_two_smul_one : jacMatrix C₀ P₀ U₀ ≠ (2 : ℝ) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
  intro h
  have := congrFun (congrFun h 0) 1
  simp [jacMatrix, xFluxJacobianExprs] at this

/-- **Objective 4.** At a state admitted by the specification's assumptions, the upstream
Jacobian is not diagonalisable over `ℝ` (the system is not hyperbolic there), while the
upstream eigenvalue expressions still return the real numbers `2, 2, 2`. -/
theorem not_real_diagonalizable_U₀ :
    ¬ ∃ (R : Matrix (Fin 3) (Fin 3) ℝ) (d : Fin 3 → ℝ),
        IsUnit R.det ∧ jacMatrix C₀ P₀ U₀ * R = R * Matrix.diagonal d := by
  rintro ⟨R, d, hR, hJR⟩
  set J := jacMatrix C₀ P₀ U₀
  -- every diagonal entry is a real eigenvalue, hence equals 2
  have hd : ∀ j, d j = 2 := by
    intro j
    rw [← charEq_iff_U₀]
    rw [← Matrix.exists_mulVec_eq_zero_iff]
    refine ⟨fun i => R i j, ?_, ?_⟩
    · intro hcol
      have : R.det = 0 := by
        rw [← Matrix.det_transpose]
        exact Matrix.det_eq_zero_of_row_eq_zero j (fun i => by
          simpa using congrFun hcol i)
      exact hR.ne_zero this
    · have key : J *ᵥ (fun i => R i j) = d j • (fun i => R i j) := by
        ext i
        have := congrFun (congrFun hJR i) j
        rw [Matrix.mul_diagonal, Matrix.mul_apply] at this
        simp only [Matrix.mulVec, dotProduct, Pi.smul_apply, smul_eq_mul]
        rw [this]; ring
      rw [Matrix.sub_mulVec, Matrix.smul_mulVec, Matrix.one_mulVec, key, sub_self]
  have hD : Matrix.diagonal d = (2 : ℝ) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
    ext i j
    by_cases hij : i = j
    · subst hij; simp [hd]
    · simp [Matrix.diagonal_apply_ne _ hij, Matrix.one_apply_ne hij]
  apply jac_U₀_ne_two_smul_one
  calc J = J * R * R⁻¹ := by rw [Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hR, Matrix.mul_one]
    _ = R * ((2 : ℝ) • (1 : Matrix (Fin 3) (Fin 3) ℝ)) * R⁻¹ := by rw [hJR, hD]
    _ = (2 : ℝ) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
      rw [Matrix.mul_smul, Matrix.mul_one, Matrix.smul_mul, Matrix.mul_nonsing_inv _ hR]

end RLTLanyon.CompressibleEuler1D
