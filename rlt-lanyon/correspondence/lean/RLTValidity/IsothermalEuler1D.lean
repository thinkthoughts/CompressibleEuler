import RLTValidity.Gen.isothermal_euler_1d

/-!
# RLT-LANYON-001C — isothermal Euler 1D: the published validity conditions suffice

For the isothermal model the sound speed is the parameter `vt` itself, so the generated `Valid`
(ρ > 0, vt > 0) already yields real, strictly ordered characteristic speeds and a real
eigenbasis of the upstream Jacobian. Upstream definitions are imported verbatim.
-/

namespace RLTValidity.Admissibility.IsothermalEuler1D

open _root_.isothermal_euler_1d Matrix
open RLTValidity.isothermal_euler_1d (Valid StateValid ParametersValid)

theorem valid_iff (P : Parameters) (U : State) : Valid P U ↔ 0 < U.rho ∧ 0 < P.vt := by
  simp only [Valid, StateValid, ParametersValid, gt_iff_lt]

/-- The upstream Jacobian as a 2 × 2 matrix (row = flux component, column = state variable). -/
noncomputable def jacMatrix (C : Coordinates) (P : Parameters) (U : State) : Matrix (Fin 2) (Fin 2) ℝ :=
  let J := xFluxJacobianExprs C P U
  !![J.flux_rho.d_rho, J.flux_rho.d_mom; J.flux_mom.d_rho, J.flux_mom.d_mom]

/-- Characteristic polynomial for ρ ≠ 0: det(J − μI) = (μ − (u − vt))(μ − (u + vt)). -/
theorem det_jac_sub_smul (C : Coordinates) (P : Parameters) (U : State) (μ : ℝ) (hr : U.rho ≠ 0) :
    (jacMatrix C P U - μ • (1 : Matrix (Fin 2) (Fin 2) ℝ)).det =
      (μ - (xFluxJacobianEigenExprs C P U).lambda1) * (μ - (xFluxJacobianEigenExprs C P U).lambda2) := by
  obtain ⟨r, m⟩ := U
  obtain ⟨vt⟩ := P
  simp only at hr
  rw [Matrix.det_fin_two]
  simp [jacMatrix, xFluxJacobianExprs, xFluxJacobianEigenExprs]
  norm_num
  field_simp
  ring

/-- Under `Valid`: each upstream characteristic speed solves the characteristic equation, and these
are the only real roots. -/
theorem charEq_iff (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) (μ : ℝ) :
    (jacMatrix C P U - μ • (1 : Matrix (Fin 2) (Fin 2) ℝ)).det = 0 ↔
      μ = (xFluxJacobianEigenExprs C P U).lambda1 ∨ μ = (xFluxJacobianEigenExprs C P U).lambda2 := by
  rw [det_jac_sub_smul C P U μ ((valid_iff P U).1 h).1.ne', mul_eq_zero, sub_eq_zero, sub_eq_zero]

/-- Under `Valid` alone: strict ordering λ₁ < λ₂ (strict hyperbolicity). -/
theorem strictly_ordered (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    (xFluxJacobianEigenExprs C P U).lambda1 < (xFluxJacobianEigenExprs C P U).lambda2 := by
  have := ((valid_iff P U).1 h).2
  simp only [xFluxJacobianEigenExprs]; linarith

/-- Under `Valid` alone: a real eigenbasis, J R = R Λ with det R = 2 vt ≠ 0. -/
theorem diagonalization (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    let u := U.mom / U.rho
    let R : Matrix (Fin 2) (Fin 2) ℝ := !![1, 1; u - P.vt, u + P.vt]
    jacMatrix C P U * R = R * Matrix.diagonal
        ![(xFluxJacobianEigenExprs C P U).lambda1, (xFluxJacobianEigenExprs C P U).lambda2] ∧
      R.det = 2 * P.vt ∧ R.det ≠ 0 := by
  intro u R
  obtain ⟨hr, hv⟩ := (valid_iff P U).1 h
  obtain ⟨r, m⟩ := U
  obtain ⟨vt⟩ := P
  simp only at hr hv
  refine ⟨?_, ?_, ?_⟩
  · ext i j
    fin_cases i <;> fin_cases j <;>
      simp [R, u, jacMatrix, xFluxJacobianExprs, xFluxJacobianEigenExprs, Matrix.mul_apply, Fin.sum_univ_two] <;>
      norm_num <;> field_simp <;> ring
  · simp [R, Matrix.det_fin_two]; ring
  · simp [R, Matrix.det_fin_two]; intro h0; linarith

end RLTValidity.Admissibility.IsothermalEuler1D
