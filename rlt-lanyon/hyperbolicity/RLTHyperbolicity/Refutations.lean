import RLTHyperbolicity.CompressibleEuler2D
import RLTHyperbolicity.CompressibleEuler3D
import RLTHyperbolicity.IsothermalEuler2D
import RLTHyperbolicity.IsothermalEuler3D

/-!
# RLT-LANYON-001D — kernel-checked refutations of stronger or weaker statements

Each theorem here negates a plausible variant of a 001D result, so the hypotheses in the positive
theorems are shown to be needed rather than merely used.

* `p > 0` cannot be dropped or weakened to `p ≥ 0` (compressible, every direction).
* Real diagonalizability does not need distinct speeds: `Valid ∧ p > 0` states are diagonalizable while
  the published list repeats `u`. Strict hyperbolicity (pairwise distinct speeds) fails everywhere.
* The factorisation over the published list fails off `X ≥ 0`.
* For the isothermal models, `vt ≠ 0` cannot be dropped.
-/

namespace RLTHyperbolicity.Refutations

open Matrix RLTHyperbolicity

namespace C2
open _root_.compressible_euler_2d RLTHyperbolicity.compressible_euler_2d
open RLTValidity.compressible_euler_2d (Valid StateValid ParametersValid)

/-- `Valid` alone does not give a real eigenbasis, in either direction. -/
theorem valid_not_sufficient :
    (¬ ∀ C P U, Valid P U → RealDiagonalizable (xJac C P U)) ∧
    (¬ ∀ C P U, Valid P U → RealDiagonalizable (yJac C P U)) :=
  ⟨fun h => x_valid_not_diagonalizable.2.2 (h _ _ _ x_valid_not_diagonalizable.1),
   fun h => y_valid_not_diagonalizable.2.2 (h _ _ _ y_valid_not_diagonalizable.1)⟩

/-- `p ≥ 0` is not enough: the boundary `p = 0` already fails. -/
theorem nonneg_pressure_not_sufficient :
    ¬ ∀ C P U, Valid P U → 0 ≤ pressure P U → RealDiagonalizable (xJac C P U) := fun h =>
  x_valid_zero_pressure_not_diagonalizable.2.2
    (h _ _ _ x_valid_zero_pressure_not_diagonalizable.1 x_valid_zero_pressure_not_diagonalizable.2.1.ge)

/-- The published list is never pairwise distinct (no strict hyperbolicity anywhere). -/
theorem never_strictly_hyperbolic (C : Coordinates) (P : Parameters) (U : State) :
    ¬ ((xFluxJacobianEigenExprs C P U).lambda2 < (xFluxJacobianEigenExprs C P U).lambda3) := by
  rw [x_repeated C P U]; exact lt_irrefl _

/-- Repeated speeds with a complete eigenbasis: `ρ = 1, m = 0, E = 1, γ = 7/5` (`p = 2/5`). -/
theorem diagonalizable_with_repeated_speeds :
    Valid ⟨7 / 5⟩ ⟨1, 0, 0, 1⟩ ∧ RealDiagonalizable (xJac ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 1⟩) ∧
      (xFluxJacobianEigenExprs ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 1⟩).lambda2 =
        (xFluxJacobianEigenExprs ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 1⟩).lambda3 := by
  have hv : Valid ⟨7 / 5⟩ ⟨1, 0, 0, 1⟩ := by simp only [Valid, StateValid, ParametersValid]; norm_num
  refine ⟨hv, (x_diagonalizable_iff_pressure_pos _ _ _ hv).2 (by norm_num [pressure]), rfl⟩

/-- Without `X ≥ 0` the characteristic polynomial is not the product over the published list. -/
theorem factorisation_needs_nonneg_radicand :
    ¬ ∀ C P U, U.rho ≠ 0 → ∀ μ, (xJac C P U - μ • (1 : Matrix (Fin 4) (Fin 4) ℝ)).det =
      1 * (μ - (xFluxJacobianEigenExprs C P U).lambda1) * (μ - (xFluxJacobianEigenExprs C P U).lambda2) *
        (μ - (xFluxJacobianEigenExprs C P U).lambda3) * (μ - (xFluxJacobianEigenExprs C P U).lambda4) := by
  intro h
  have hX := (x_det_eq_prod_iff ⟨0, 0⟩ ⟨7 / 5⟩ ⟨1, 2, 0, 1⟩ (by norm_num)).1 (h _ _ _ (by norm_num))
  norm_num [radicand, pressure] at hX

end C2

namespace C3
open _root_.compressible_euler_3d RLTHyperbolicity.compressible_euler_3d
open RLTValidity.compressible_euler_3d (Valid StateValid ParametersValid)

theorem valid_not_sufficient :
    (¬ ∀ C P U, Valid P U → RealDiagonalizable (xJac C P U)) ∧
    (¬ ∀ C P U, Valid P U → RealDiagonalizable (yJac C P U)) ∧
    (¬ ∀ C P U, Valid P U → RealDiagonalizable (zJac C P U)) :=
  ⟨fun h => x_valid_not_diagonalizable.2.2 (h _ _ _ x_valid_not_diagonalizable.1),
   fun h => y_valid_not_diagonalizable.2.2 (h _ _ _ y_valid_not_diagonalizable.1),
   fun h => z_valid_not_diagonalizable.2.2 (h _ _ _ z_valid_not_diagonalizable.1)⟩

theorem nonneg_pressure_not_sufficient :
    ¬ ∀ C P U, Valid P U → 0 ≤ pressure P U → RealDiagonalizable (zJac C P U) := fun h =>
  z_valid_zero_pressure_not_diagonalizable.2.2
    (h _ _ _ z_valid_zero_pressure_not_diagonalizable.1 z_valid_zero_pressure_not_diagonalizable.2.1.ge)

theorem never_strictly_hyperbolic (C : Coordinates) (P : Parameters) (U : State) :
    ¬ ((zFluxJacobianEigenExprs C P U).lambda2 < (zFluxJacobianEigenExprs C P U).lambda3) := by
  rw [(z_repeated C P U).1]; exact lt_irrefl _

theorem diagonalizable_with_repeated_speeds :
    Valid ⟨7 / 5⟩ ⟨1, 0, 0, 0, 1⟩ ∧ RealDiagonalizable (zJac ⟨0, 0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 0, 1⟩) ∧
      (zFluxJacobianEigenExprs ⟨0, 0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 0, 1⟩).lambda2 =
        (zFluxJacobianEigenExprs ⟨0, 0, 0⟩ ⟨7 / 5⟩ ⟨1, 0, 0, 0, 1⟩).lambda4 := by
  have hv : Valid ⟨7 / 5⟩ ⟨1, 0, 0, 0, 1⟩ := by simp only [Valid, StateValid, ParametersValid]; norm_num
  refine ⟨hv, (z_diagonalizable_iff_pressure_pos _ _ _ hv).2 (by norm_num [pressure]), rfl⟩

end C3

namespace I2
open _root_.isothermal_euler_2d RLTHyperbolicity.isothermal_euler_2d

/-- `ρ ≠ 0` alone does not give an eigenbasis: `vt ≠ 0` is needed (both directions). -/
theorem rho_ne_zero_not_sufficient :
    (¬ ∀ C P U, U.rho ≠ 0 → RealDiagonalizable (xJac C P U)) ∧
    (¬ ∀ C P U, U.rho ≠ 0 → RealDiagonalizable (yJac C P U)) :=
  ⟨fun h => x_vt_zero_not_diagonalizable (h _ _ _ (by norm_num)),
   fun h => y_vt_zero_not_diagonalizable (h _ _ _ (by norm_num))⟩

end I2

namespace I3
open _root_.isothermal_euler_3d RLTHyperbolicity.isothermal_euler_3d

theorem rho_ne_zero_not_sufficient :
    (¬ ∀ C P U, U.rho ≠ 0 → RealDiagonalizable (xJac C P U)) ∧
    (¬ ∀ C P U, U.rho ≠ 0 → RealDiagonalizable (yJac C P U)) ∧
    (¬ ∀ C P U, U.rho ≠ 0 → RealDiagonalizable (zJac C P U)) :=
  ⟨fun h => x_vt_zero_not_diagonalizable (h _ _ _ (by norm_num)),
   fun h => y_vt_zero_not_diagonalizable (h _ _ _ (by norm_num)),
   fun h => z_vt_zero_not_diagonalizable (h _ _ _ (by norm_num))⟩

/-- Isothermal 3D also repeats `u` (never strictly hyperbolic) yet is diagonalizable under `Valid`. -/
theorem never_strictly_hyperbolic (C : Coordinates) (P : Parameters) (U : State) :
    ¬ ((xFluxJacobianEigenExprs C P U).lambda2 < (xFluxJacobianEigenExprs C P U).lambda3) := by
  rw [x_repeated C P U]; exact lt_irrefl _

end I3

end RLTHyperbolicity.Refutations
