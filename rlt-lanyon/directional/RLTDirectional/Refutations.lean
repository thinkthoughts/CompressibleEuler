import RLTDirectional.CompressibleEuler2DBasis
import RLTDirectional.CompressibleEuler3DBasis
import RLTDirectional.IsothermalEuler2DBasis
import RLTDirectional.IsothermalEuler3DBasis

/-!
# RLT-LANYON-001E — the directional criteria need their hypotheses

* The compressible criterion `RealDiagonalizable A(n) ↔ p > 0` fails without `n ≠ 0`: at `n = 0`,
  `A(0) = 0` is diagonalizable even when `p < 0`.
* The isothermal criterion `↔ vt ≠ 0` likewise fails at `n = 0`; and `ρ ≠ 0` alone does not give an
  eigenbasis for `n ≠ 0` (`vt = 0`).
-/

namespace RLTDirectional.Refutations

open Matrix RLTHyperbolicity

namespace C2
open _root_.compressible_euler_2d RLTDirectional.compressible_euler_2d
open RLTValidity.compressible_euler_2d (Valid)

theorem criterion_needs_nonzero_direction :
    ¬ ∀ C P U n, Valid P U → (RealDiagonalizable (dirJac C P n U) ↔ 0 < RLTHyperbolicity.compressible_euler_2d.pressure P U) := by
  intro h
  obtain ⟨hv, hp, -, h0⟩ := witness_neg_pressure
  have := (h _ _ _ 0 hv).1 h0
  rw [hp] at this; norm_num at this

end C2

namespace C3
open _root_.compressible_euler_3d RLTDirectional.compressible_euler_3d
open RLTValidity.compressible_euler_3d (Valid)

theorem criterion_needs_nonzero_direction :
    ¬ ∀ C P U n, Valid P U → (RealDiagonalizable (dirJac C P n U) ↔ 0 < RLTHyperbolicity.compressible_euler_3d.pressure P U) := by
  intro h
  obtain ⟨hv, hp, -, h0⟩ := witness_neg_pressure
  have := (h _ _ _ 0 hv).1 h0
  rw [hp] at this; norm_num at this

end C3

namespace I2
open _root_.isothermal_euler_2d RLTDirectional.isothermal_euler_2d

theorem criterion_needs_nonzero_direction :
    ¬ ∀ C P U n, U.rho ≠ 0 → (RealDiagonalizable (dirJac C P n U) ↔ P.vt ≠ 0) := by
  intro h
  have := (h ⟨0, 0⟩ ⟨0⟩ ⟨1, 2, 0⟩ 0 (by norm_num)).1 witness_vt_zero.2
  exact this rfl

theorem rho_ne_zero_not_sufficient :
    ¬ ∀ C P U n, U.rho ≠ 0 → n ≠ 0 → RealDiagonalizable (dirJac C P n U) := fun h =>
  witness_vt_zero.1 ![3, -4] (by intro h0; have := congrFun h0 0; norm_num at this)
    (h ⟨0, 0⟩ ⟨0⟩ ⟨1, 2, 0⟩ ![3, -4] (by norm_num) (by intro h0; have := congrFun h0 0; norm_num at this))

end I2

namespace I3
open _root_.isothermal_euler_3d RLTDirectional.isothermal_euler_3d

theorem criterion_needs_nonzero_direction :
    ¬ ∀ C P U n, U.rho ≠ 0 → (RealDiagonalizable (dirJac C P n U) ↔ P.vt ≠ 0) := by
  intro h
  have := (h ⟨0, 0, 0⟩ ⟨0⟩ ⟨1, 2, 0, 0⟩ 0 (by norm_num)).1 witness_vt_zero.2
  exact this rfl

/-- A direction with vanishing components (`n = (0, 0, -3)`) at `vt = 0`: no eigenbasis. -/
theorem rho_ne_zero_not_sufficient :
    ¬ ∀ C P U n, U.rho ≠ 0 → n ≠ 0 → RealDiagonalizable (dirJac C P n U) := fun h =>
  witness_vt_zero.1 ![0, 0, -3] (by intro h0; have := congrFun h0 2; simp [Matrix.cons_val_two] at this)
    (h ⟨0, 0, 0⟩ ⟨0⟩ ⟨1, 2, 0, 0⟩ ![0, 0, -3] (by norm_num) (by intro h0; have := congrFun h0 2; simp [Matrix.cons_val_two] at this))

end I3

end RLTDirectional.Refutations
