import RLTValidity.IsothermalEuler1D
import RLTHyperbolicity.Generic

/-!
# RLT-LANYON-001D — isothermal Euler 1D: the 001C Jacobian is the derivative of the published flux

Closes the 001C derivative obligation. The matrix is 001C's `jacMatrix` (read field by field from the
upstream `xFluxJacobianExprs`), so the 001C characteristic-speed and diagonalization theorems apply to
the derivative proved here without restating anything.
-/

set_option linter.unusedSimpArgs false
set_option linter.unnecessarySeqFocus false

namespace RLTHyperbolicity.isothermal_euler_1d

open _root_.isothermal_euler_1d Matrix RLTHyperbolicity
open RLTValidity.isothermal_euler_1d (Valid StateValid ParametersValid)
open RLTValidity.Admissibility.IsothermalEuler1D (jacMatrix valid_iff det_jac_sub_smul charEq_iff
  strictly_ordered diagonalization)

/-- Read a point of `Fin 2 → ℝ` as an upstream `State`. -/
def toState (v : Fin 2 → ℝ) : State := ⟨v 0, v 1⟩

/-- Read an upstream `State` as a point of `Fin 2 → ℝ`. -/
def ofState (U : State) : Fin 2 → ℝ := ![U.rho, U.mom]

@[simp] theorem toState_ofState (U : State) : toState (ofState U) = U := rfl

/-- The upstream flux `xFluxExprs` as a map `(Fin 2 → ℝ) → (Fin 2 → ℝ)`. -/
noncomputable def xFluxMap (C : Coordinates) (P : Parameters) (v : Fin 2 → ℝ) : Fin 2 → ℝ :=
  let F := xFluxExprs C P (toState v)
  ![F.flux_rho, F.flux_mom]

/-- **Derivative.** For `ρ ≠ 0`, 001C's `jacMatrix` (the upstream `xFluxJacobianExprs`) is the Fréchet
derivative of the upstream flux. `ρ ≠ 0` is the only hypothesis. -/
theorem x_hasFDerivAt (C : Coordinates) (P : Parameters) (v : Fin 2 → ℝ) (hv : v 0 ≠ 0) :
    HasFDerivAt (xFluxMap C P) (matCLM (jacMatrix C P (toState v))) v := by
  apply hasFDerivAt_matCLM_of_rows
  intro i
  fin_cases i <;>
    simp only [xFluxMap, xFluxExprs, toState, Fin.zero_eta, Fin.isValue, Fin.mk_one,
      Matrix.cons_val_zero, Matrix.cons_val_one] <;>
  · refine HasFDerivAt.congr_fderiv (by rlt_fderiv hv) ?_
    ext w; simp [jacMatrix, xFluxJacobianExprs, Fin.sum_univ_two]; norm_num
    all_goals field_simp
    all_goals ring

theorem x_hasFDerivAt_state (C : Coordinates) (P : Parameters) (U : State) (hr : U.rho ≠ 0) :
    HasFDerivAt (xFluxMap C P) (matCLM (jacMatrix C P U)) (ofState U) := by
  simpa using x_hasFDerivAt C P (ofState U) (by simpa [ofState] using hr)

theorem x_fderiv (C : Coordinates) (P : Parameters) (U : State) (hr : U.rho ≠ 0) :
    fderiv ℝ (xFluxMap C P) (ofState U) = matCLM (jacMatrix C P U) :=
  (x_hasFDerivAt_state C P U hr).fderiv

/-- Eigenbasis for `ρ ≠ 0` (no sign condition on `vt`): `J R = R diag(λ₁, λ₂)`, `det R = 2 vt`. -/
theorem x_eigen (C : Coordinates) (P : Parameters) (U : State) (hr : U.rho ≠ 0) :
    let R : Matrix (Fin 2) (Fin 2) ℝ := !![1, 1; U.mom / U.rho - P.vt, U.mom / U.rho + P.vt]
    jacMatrix C P U * R = R * Matrix.diagonal
        ![(xFluxJacobianEigenExprs C P U).lambda1, (xFluxJacobianEigenExprs C P U).lambda2] ∧
      R.det = 2 * P.vt := by
  intro R
  obtain ⟨r, m⟩ := U
  obtain ⟨vt⟩ := P
  simp only at hr
  refine ⟨?_, ?_⟩
  · ext i j
    fin_cases i <;> fin_cases j <;>
      simp [R, jacMatrix, xFluxJacobianExprs, xFluxJacobianEigenExprs, Matrix.mul_apply, Fin.sum_univ_two] <;>
      norm_num <;> field_simp <;> ring
  · simp [R, Matrix.det_fin_two]; ring

theorem x_ne_smul_one (C : Coordinates) (P : Parameters) (U : State) (c : ℝ) :
    jacMatrix C P U ≠ c • (1 : Matrix (Fin 2) (Fin 2) ℝ) := by
  intro h
  have := congrFun (congrFun h 0) 1
  simp [jacMatrix, xFluxJacobianExprs] at this

/-- **Exact criterion** for `ρ ≠ 0`: real-diagonalizable iff `vt ≠ 0`. -/
theorem x_diagonalizable_iff (C : Coordinates) (P : Parameters) (U : State) (hr : U.rho ≠ 0) :
    RealDiagonalizable (jacMatrix C P U) ↔ P.vt ≠ 0 := by
  have hdet : ∀ μ, (jacMatrix C P U - μ • (1 : Matrix (Fin 2) (Fin 2) ℝ)).det =
      1 * (μ - U.mom / U.rho) ^ 0 * ((μ - U.mom / U.rho) ^ 2 - P.vt * P.vt) := by
    intro μ; rw [det_jac_sub_smul C P U μ hr]; simp only [xFluxJacobianEigenExprs]; ring
  have h := diagonalizable_iff_of_charpoly (by norm_num) hdet (x_ne_smul_one C P U _) (fun hX => by
      have hv : P.vt ≠ 0 := by intro h0; rw [h0] at hX; norm_num at hX
      exact realDiagonalizable_of_eigenbasis (by rw [(x_eigen C P U hr).2]; simp [hv]) (x_eigen C P U hr).1)
  rw [h]
  constructor
  · intro hX h0; rw [h0] at hX; norm_num at hX
  · intro hv; exact mul_self_pos.mpr hv

/-- **Connection to 001C.** Under the generated `Valid`, the published Jacobian is the derivative of
the published flux, its real eigenvalues are exactly the published speeds, these are strictly
ordered, and it has a real eigenbasis. -/
theorem x_hyperbolic_of_valid (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    HasFDerivAt (xFluxMap C P) (matCLM (jacMatrix C P U)) (ofState U) ∧
    (∀ μ, (jacMatrix C P U - μ • (1 : Matrix (Fin 2) (Fin 2) ℝ)).det = 0 ↔
      μ = (xFluxJacobianEigenExprs C P U).lambda1 ∨ μ = (xFluxJacobianEigenExprs C P U).lambda2) ∧
    (xFluxJacobianEigenExprs C P U).lambda1 < (xFluxJacobianEigenExprs C P U).lambda2 ∧
    RealDiagonalizable (jacMatrix C P U) := by
  have hr := ((valid_iff P U).1 h).1.ne'
  refine ⟨x_hasFDerivAt_state C P U hr, charEq_iff C P U h, strictly_ordered C P U h, ?_⟩
  obtain ⟨hJR, _, hne⟩ := diagonalization C P U h
  exact realDiagonalizable_of_eigenbasis hne hJR

end RLTHyperbolicity.isothermal_euler_1d
