import Mathlib

/-!
# RLT-LANYON-001D — Leibniz expansions of `4 × 4` and `5 × 5` determinants

Mathlib v4.32.0 provides `Matrix.det_fin_two` and `Matrix.det_fin_three`; these extend the series.
The right-hand sides are written out by `gen_hyperbolicity.py`; the kernel checks each identity.
-/

namespace RLTHyperbolicity

/-- Leibniz expansion of a `4 × 4` determinant. -/
theorem det_fin_four {R : Type*} [CommRing R] (A : Matrix (Fin 4) (Fin 4) R) :
    A.det =
      A 0 0 * A 1 1 * A 2 2 * A 3 3
      - A 0 0 * A 1 1 * A 2 3 * A 3 2
      - A 0 0 * A 1 2 * A 2 1 * A 3 3
      + A 0 0 * A 1 2 * A 2 3 * A 3 1
      + A 0 0 * A 1 3 * A 2 1 * A 3 2
      - A 0 0 * A 1 3 * A 2 2 * A 3 1
      - A 0 1 * A 1 0 * A 2 2 * A 3 3
      + A 0 1 * A 1 0 * A 2 3 * A 3 2
      + A 0 1 * A 1 2 * A 2 0 * A 3 3
      - A 0 1 * A 1 2 * A 2 3 * A 3 0
      - A 0 1 * A 1 3 * A 2 0 * A 3 2
      + A 0 1 * A 1 3 * A 2 2 * A 3 0
      + A 0 2 * A 1 0 * A 2 1 * A 3 3
      - A 0 2 * A 1 0 * A 2 3 * A 3 1
      - A 0 2 * A 1 1 * A 2 0 * A 3 3
      + A 0 2 * A 1 1 * A 2 3 * A 3 0
      + A 0 2 * A 1 3 * A 2 0 * A 3 1
      - A 0 2 * A 1 3 * A 2 1 * A 3 0
      - A 0 3 * A 1 0 * A 2 1 * A 3 2
      + A 0 3 * A 1 0 * A 2 2 * A 3 1
      + A 0 3 * A 1 1 * A 2 0 * A 3 2
      - A 0 3 * A 1 1 * A 2 2 * A 3 0
      - A 0 3 * A 1 2 * A 2 0 * A 3 1
      + A 0 3 * A 1 2 * A 2 1 * A 3 0 := by
  rw [Matrix.det_succ_row_zero]
  simp only [Fin.sum_univ_succ]
  simp only [Matrix.det_fin_three, Matrix.submatrix_apply]
  simp (config := {decide := true}) only [Fin.succAbove, Fin.castSucc, Fin.succ, Fin.lt_def, if_false,
    if_true, Fin.castAdd, Fin.castLE, Fin.val_zero, Fin.val_one, Fin.val_two]
  simp
  ring

/-- Leibniz expansion of a `5 × 5` determinant. -/
theorem det_fin_five {R : Type*} [CommRing R] (A : Matrix (Fin 5) (Fin 5) R) :
    A.det =
      A 0 0 * A 1 1 * A 2 2 * A 3 3 * A 4 4
      - A 0 0 * A 1 1 * A 2 2 * A 3 4 * A 4 3
      - A 0 0 * A 1 1 * A 2 3 * A 3 2 * A 4 4
      + A 0 0 * A 1 1 * A 2 3 * A 3 4 * A 4 2
      + A 0 0 * A 1 1 * A 2 4 * A 3 2 * A 4 3
      - A 0 0 * A 1 1 * A 2 4 * A 3 3 * A 4 2
      - A 0 0 * A 1 2 * A 2 1 * A 3 3 * A 4 4
      + A 0 0 * A 1 2 * A 2 1 * A 3 4 * A 4 3
      + A 0 0 * A 1 2 * A 2 3 * A 3 1 * A 4 4
      - A 0 0 * A 1 2 * A 2 3 * A 3 4 * A 4 1
      - A 0 0 * A 1 2 * A 2 4 * A 3 1 * A 4 3
      + A 0 0 * A 1 2 * A 2 4 * A 3 3 * A 4 1
      + A 0 0 * A 1 3 * A 2 1 * A 3 2 * A 4 4
      - A 0 0 * A 1 3 * A 2 1 * A 3 4 * A 4 2
      - A 0 0 * A 1 3 * A 2 2 * A 3 1 * A 4 4
      + A 0 0 * A 1 3 * A 2 2 * A 3 4 * A 4 1
      + A 0 0 * A 1 3 * A 2 4 * A 3 1 * A 4 2
      - A 0 0 * A 1 3 * A 2 4 * A 3 2 * A 4 1
      - A 0 0 * A 1 4 * A 2 1 * A 3 2 * A 4 3
      + A 0 0 * A 1 4 * A 2 1 * A 3 3 * A 4 2
      + A 0 0 * A 1 4 * A 2 2 * A 3 1 * A 4 3
      - A 0 0 * A 1 4 * A 2 2 * A 3 3 * A 4 1
      - A 0 0 * A 1 4 * A 2 3 * A 3 1 * A 4 2
      + A 0 0 * A 1 4 * A 2 3 * A 3 2 * A 4 1
      - A 0 1 * A 1 0 * A 2 2 * A 3 3 * A 4 4
      + A 0 1 * A 1 0 * A 2 2 * A 3 4 * A 4 3
      + A 0 1 * A 1 0 * A 2 3 * A 3 2 * A 4 4
      - A 0 1 * A 1 0 * A 2 3 * A 3 4 * A 4 2
      - A 0 1 * A 1 0 * A 2 4 * A 3 2 * A 4 3
      + A 0 1 * A 1 0 * A 2 4 * A 3 3 * A 4 2
      + A 0 1 * A 1 2 * A 2 0 * A 3 3 * A 4 4
      - A 0 1 * A 1 2 * A 2 0 * A 3 4 * A 4 3
      - A 0 1 * A 1 2 * A 2 3 * A 3 0 * A 4 4
      + A 0 1 * A 1 2 * A 2 3 * A 3 4 * A 4 0
      + A 0 1 * A 1 2 * A 2 4 * A 3 0 * A 4 3
      - A 0 1 * A 1 2 * A 2 4 * A 3 3 * A 4 0
      - A 0 1 * A 1 3 * A 2 0 * A 3 2 * A 4 4
      + A 0 1 * A 1 3 * A 2 0 * A 3 4 * A 4 2
      + A 0 1 * A 1 3 * A 2 2 * A 3 0 * A 4 4
      - A 0 1 * A 1 3 * A 2 2 * A 3 4 * A 4 0
      - A 0 1 * A 1 3 * A 2 4 * A 3 0 * A 4 2
      + A 0 1 * A 1 3 * A 2 4 * A 3 2 * A 4 0
      + A 0 1 * A 1 4 * A 2 0 * A 3 2 * A 4 3
      - A 0 1 * A 1 4 * A 2 0 * A 3 3 * A 4 2
      - A 0 1 * A 1 4 * A 2 2 * A 3 0 * A 4 3
      + A 0 1 * A 1 4 * A 2 2 * A 3 3 * A 4 0
      + A 0 1 * A 1 4 * A 2 3 * A 3 0 * A 4 2
      - A 0 1 * A 1 4 * A 2 3 * A 3 2 * A 4 0
      + A 0 2 * A 1 0 * A 2 1 * A 3 3 * A 4 4
      - A 0 2 * A 1 0 * A 2 1 * A 3 4 * A 4 3
      - A 0 2 * A 1 0 * A 2 3 * A 3 1 * A 4 4
      + A 0 2 * A 1 0 * A 2 3 * A 3 4 * A 4 1
      + A 0 2 * A 1 0 * A 2 4 * A 3 1 * A 4 3
      - A 0 2 * A 1 0 * A 2 4 * A 3 3 * A 4 1
      - A 0 2 * A 1 1 * A 2 0 * A 3 3 * A 4 4
      + A 0 2 * A 1 1 * A 2 0 * A 3 4 * A 4 3
      + A 0 2 * A 1 1 * A 2 3 * A 3 0 * A 4 4
      - A 0 2 * A 1 1 * A 2 3 * A 3 4 * A 4 0
      - A 0 2 * A 1 1 * A 2 4 * A 3 0 * A 4 3
      + A 0 2 * A 1 1 * A 2 4 * A 3 3 * A 4 0
      + A 0 2 * A 1 3 * A 2 0 * A 3 1 * A 4 4
      - A 0 2 * A 1 3 * A 2 0 * A 3 4 * A 4 1
      - A 0 2 * A 1 3 * A 2 1 * A 3 0 * A 4 4
      + A 0 2 * A 1 3 * A 2 1 * A 3 4 * A 4 0
      + A 0 2 * A 1 3 * A 2 4 * A 3 0 * A 4 1
      - A 0 2 * A 1 3 * A 2 4 * A 3 1 * A 4 0
      - A 0 2 * A 1 4 * A 2 0 * A 3 1 * A 4 3
      + A 0 2 * A 1 4 * A 2 0 * A 3 3 * A 4 1
      + A 0 2 * A 1 4 * A 2 1 * A 3 0 * A 4 3
      - A 0 2 * A 1 4 * A 2 1 * A 3 3 * A 4 0
      - A 0 2 * A 1 4 * A 2 3 * A 3 0 * A 4 1
      + A 0 2 * A 1 4 * A 2 3 * A 3 1 * A 4 0
      - A 0 3 * A 1 0 * A 2 1 * A 3 2 * A 4 4
      + A 0 3 * A 1 0 * A 2 1 * A 3 4 * A 4 2
      + A 0 3 * A 1 0 * A 2 2 * A 3 1 * A 4 4
      - A 0 3 * A 1 0 * A 2 2 * A 3 4 * A 4 1
      - A 0 3 * A 1 0 * A 2 4 * A 3 1 * A 4 2
      + A 0 3 * A 1 0 * A 2 4 * A 3 2 * A 4 1
      + A 0 3 * A 1 1 * A 2 0 * A 3 2 * A 4 4
      - A 0 3 * A 1 1 * A 2 0 * A 3 4 * A 4 2
      - A 0 3 * A 1 1 * A 2 2 * A 3 0 * A 4 4
      + A 0 3 * A 1 1 * A 2 2 * A 3 4 * A 4 0
      + A 0 3 * A 1 1 * A 2 4 * A 3 0 * A 4 2
      - A 0 3 * A 1 1 * A 2 4 * A 3 2 * A 4 0
      - A 0 3 * A 1 2 * A 2 0 * A 3 1 * A 4 4
      + A 0 3 * A 1 2 * A 2 0 * A 3 4 * A 4 1
      + A 0 3 * A 1 2 * A 2 1 * A 3 0 * A 4 4
      - A 0 3 * A 1 2 * A 2 1 * A 3 4 * A 4 0
      - A 0 3 * A 1 2 * A 2 4 * A 3 0 * A 4 1
      + A 0 3 * A 1 2 * A 2 4 * A 3 1 * A 4 0
      + A 0 3 * A 1 4 * A 2 0 * A 3 1 * A 4 2
      - A 0 3 * A 1 4 * A 2 0 * A 3 2 * A 4 1
      - A 0 3 * A 1 4 * A 2 1 * A 3 0 * A 4 2
      + A 0 3 * A 1 4 * A 2 1 * A 3 2 * A 4 0
      + A 0 3 * A 1 4 * A 2 2 * A 3 0 * A 4 1
      - A 0 3 * A 1 4 * A 2 2 * A 3 1 * A 4 0
      + A 0 4 * A 1 0 * A 2 1 * A 3 2 * A 4 3
      - A 0 4 * A 1 0 * A 2 1 * A 3 3 * A 4 2
      - A 0 4 * A 1 0 * A 2 2 * A 3 1 * A 4 3
      + A 0 4 * A 1 0 * A 2 2 * A 3 3 * A 4 1
      + A 0 4 * A 1 0 * A 2 3 * A 3 1 * A 4 2
      - A 0 4 * A 1 0 * A 2 3 * A 3 2 * A 4 1
      - A 0 4 * A 1 1 * A 2 0 * A 3 2 * A 4 3
      + A 0 4 * A 1 1 * A 2 0 * A 3 3 * A 4 2
      + A 0 4 * A 1 1 * A 2 2 * A 3 0 * A 4 3
      - A 0 4 * A 1 1 * A 2 2 * A 3 3 * A 4 0
      - A 0 4 * A 1 1 * A 2 3 * A 3 0 * A 4 2
      + A 0 4 * A 1 1 * A 2 3 * A 3 2 * A 4 0
      + A 0 4 * A 1 2 * A 2 0 * A 3 1 * A 4 3
      - A 0 4 * A 1 2 * A 2 0 * A 3 3 * A 4 1
      - A 0 4 * A 1 2 * A 2 1 * A 3 0 * A 4 3
      + A 0 4 * A 1 2 * A 2 1 * A 3 3 * A 4 0
      + A 0 4 * A 1 2 * A 2 3 * A 3 0 * A 4 1
      - A 0 4 * A 1 2 * A 2 3 * A 3 1 * A 4 0
      - A 0 4 * A 1 3 * A 2 0 * A 3 1 * A 4 2
      + A 0 4 * A 1 3 * A 2 0 * A 3 2 * A 4 1
      + A 0 4 * A 1 3 * A 2 1 * A 3 0 * A 4 2
      - A 0 4 * A 1 3 * A 2 1 * A 3 2 * A 4 0
      - A 0 4 * A 1 3 * A 2 2 * A 3 0 * A 4 1
      + A 0 4 * A 1 3 * A 2 2 * A 3 1 * A 4 0 := by
  rw [Matrix.det_succ_row_zero]
  simp only [Fin.sum_univ_succ]
  simp only [Matrix.det_succ_row_zero (n := 3), Fin.sum_univ_succ, Matrix.submatrix_apply]
  simp only [Matrix.det_fin_three, Matrix.submatrix_apply]
  simp (config := {decide := true}) only [Fin.succAbove, Fin.castSucc, Fin.succ, Fin.lt_def, if_false,
    if_true, Fin.castAdd, Fin.castLE, Fin.val_zero, Fin.val_one, Fin.val_two]
  simp
  ring

end RLTHyperbolicity
