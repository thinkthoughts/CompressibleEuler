import RLTValidity.Gen.compressible_euler_2d
import RLTValidity.Gen.compressible_euler_3d
import RLTValidity.Gen.isothermal_euler_2d
import RLTValidity.Gen.isothermal_euler_3d

/-!
# RLT-LANYON-001C — multi-dimensional models: what the published eigenvalue lists permit

These statements concern the upstream eigenvalue expressions only (x direction). Whether those
expressions are the eigenvalues of the upstream Jacobians is not established here (OPEN).
-/

namespace RLTValidity.Admissibility.MultiD

/-! ### Repeated eigenvalues: strict hyperbolicity in the distinct-eigenvalue sense never holds -/

theorem compressible_2d_repeated (C : compressible_euler_2d.Coordinates) (P : compressible_euler_2d.Parameters)
    (U : compressible_euler_2d.State) :
    (compressible_euler_2d.xFluxJacobianEigenExprs C P U).lambda2 =
      (compressible_euler_2d.xFluxJacobianEigenExprs C P U).lambda3 := rfl

theorem compressible_3d_repeated (C : compressible_euler_3d.Coordinates) (P : compressible_euler_3d.Parameters)
    (U : compressible_euler_3d.State) :
    (compressible_euler_3d.xFluxJacobianEigenExprs C P U).lambda2 =
      (compressible_euler_3d.xFluxJacobianEigenExprs C P U).lambda3 ∧
    (compressible_euler_3d.xFluxJacobianEigenExprs C P U).lambda3 =
      (compressible_euler_3d.xFluxJacobianEigenExprs C P U).lambda4 := ⟨rfl, rfl⟩

theorem isothermal_3d_repeated (C : isothermal_euler_3d.Coordinates) (P : isothermal_euler_3d.Parameters)
    (U : isothermal_euler_3d.State) :
    (isothermal_euler_3d.xFluxJacobianEigenExprs C P U).lambda2 =
      (isothermal_euler_3d.xFluxJacobianEigenExprs C P U).lambda3 := rfl

/-! ### Isothermal: the published validity conditions order the listed speeds -/

theorem isothermal_2d_ordered (C : isothermal_euler_2d.Coordinates) (P : isothermal_euler_2d.Parameters)
    (U : isothermal_euler_2d.State) (h : RLTValidity.isothermal_euler_2d.Valid P U) :
    let e := isothermal_euler_2d.xFluxJacobianEigenExprs C P U
    e.lambda1 < e.lambda2 ∧ e.lambda2 < e.lambda3 := by
  have hv : 0 < P.vt := by
    simp only [RLTValidity.isothermal_euler_2d.Valid, RLTValidity.isothermal_euler_2d.ParametersValid] at h; exact h.2
  simp only [isothermal_euler_2d.xFluxJacobianEigenExprs]; constructor <;> linarith

theorem isothermal_3d_ordered (C : isothermal_euler_3d.Coordinates) (P : isothermal_euler_3d.Parameters)
    (U : isothermal_euler_3d.State) (h : RLTValidity.isothermal_euler_3d.Valid P U) :
    let e := isothermal_euler_3d.xFluxJacobianEigenExprs C P U
    e.lambda1 < e.lambda2 ∧ e.lambda2 = e.lambda3 ∧ e.lambda3 < e.lambda4 := by
  have hv : 0 < P.vt := by
    simp only [RLTValidity.isothermal_euler_3d.Valid, RLTValidity.isothermal_euler_3d.ParametersValid] at h; exact h.2
  refine ⟨?_, rfl, ?_⟩ <;> simp only [isothermal_euler_3d.xFluxJacobianEigenExprs] <;> linarith

/-! ### Compressible: the published validity conditions do not separate the acoustic speeds -/

/-- ρ = 1, mₓ = 2, other momenta 0, E = 1, γ = 7/5 satisfies the published 2D validity conditions,
yet the two acoustic speeds coincide (the radicand γ(γ−1)(E − ½|m|²/ρ)/ρ is negative). -/
theorem compressible_2d_valid_acoustic_collapse :
    RLTValidity.compressible_euler_2d.Valid ⟨7 / 5⟩ ⟨1, 2, 0, 1⟩ ∧
    (compressible_euler_2d.xFluxJacobianEigenExprs ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 2, 0, 1⟩).lambda1 =
      (compressible_euler_2d.xFluxJacobianEigenExprs ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 2, 0, 1⟩).lambda4 := by
  refine ⟨by simp only [RLTValidity.compressible_euler_2d.Valid, RLTValidity.compressible_euler_2d.StateValid,
    RLTValidity.compressible_euler_2d.ParametersValid]; norm_num, ?_⟩
  have hs : Real.sqrt ((7 / 5 : ℝ) * ((7 / 5 - 1) * (1 - 1 / 2 * (2 * 2 / 1 + 0 * 0 / 1))) / 1) = 0 :=
    Real.sqrt_eq_zero'.mpr (by norm_num)
  simp only [compressible_euler_2d.xFluxJacobianEigenExprs]
  norm_num at hs ⊢

theorem compressible_3d_valid_acoustic_collapse :
    RLTValidity.compressible_euler_3d.Valid ⟨7 / 5⟩ ⟨1, 2, 0, 0, 1⟩ ∧
    (compressible_euler_3d.xFluxJacobianEigenExprs ⟨0, 0, 0⟩ ⟨7 / 5⟩ ⟨1, 2, 0, 0, 1⟩).lambda1 =
      (compressible_euler_3d.xFluxJacobianEigenExprs ⟨0, 0, 0⟩ ⟨7 / 5⟩ ⟨1, 2, 0, 0, 1⟩).lambda5 := by
  refine ⟨by simp only [RLTValidity.compressible_euler_3d.Valid, RLTValidity.compressible_euler_3d.StateValid,
    RLTValidity.compressible_euler_3d.ParametersValid]; norm_num, ?_⟩
  have hs : Real.sqrt ((7 / 5 : ℝ) * ((7 / 5 - 1) * (1 - 1 / 2 * (2 * 2 / 1 + 0 * 0 / 1 + 0 * 0 / 1))) / 1) = 0 :=
    Real.sqrt_eq_zero'.mpr (by norm_num)
  simp only [compressible_euler_3d.xFluxJacobianEigenExprs]
  norm_num at hs ⊢

end RLTValidity.Admissibility.MultiD
