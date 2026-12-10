import Mathlib

/-!
# RLT-LANYON-001D — reusable lemmas (dimension-generic)

Everything here is stated for `Fin n`, so the 1D/2D/3D model files only instantiate it.

* `RealDiagonalizable`: a complete real eigenbasis, `A R = R diag(d)` with `R` invertible.
* `diag_entry_is_root`, `not_diagonalizable_of_unique_root`: the obstruction used when the only
  real root of the characteristic polynomial is a single value `a` and `A ≠ a I`.
* `rowCLM`, `matCLM`, `hasFDerivAt_matCLM_of_rows`: a Jacobian given as a matrix is the Fréchet
  derivative of a map `(Fin n → ℝ) → (Fin n → ℝ)` as soon as each row is the derivative of the
  corresponding component.
* `hasFDerivAt_div`: the Fréchet quotient rule for real-valued functions.
* `rlt_fderiv`: a tactic that assembles `HasFDerivAt` for a rational expression in the coordinates
  (the derivative is left as a metavariable and identified afterwards by `congr_fderiv`).
-/

namespace RLTHyperbolicity

open Matrix

variable {n : ℕ}

/-- Real diagonalizability: a complete real eigenbasis (the columns of `R`). -/
def RealDiagonalizable (A : Matrix (Fin n) (Fin n) ℝ) : Prop :=
  ∃ (R : Matrix (Fin n) (Fin n) ℝ) (d : Fin n → ℝ), IsUnit R.det ∧ A * R = R * Matrix.diagonal d

theorem realDiagonalizable_of_eigenbasis {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ}
    (hR : R.det ≠ 0) (h : A * R = R * Matrix.diagonal d) : RealDiagonalizable A :=
  ⟨R, d, isUnit_iff_ne_zero.mpr hR, h⟩

/-- Column `j` of `R` is an eigenvector of `A` for `d j`. -/
theorem mulVec_col_of_mul_eq {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ}
    (h : A * R = R * Matrix.diagonal d) (j : Fin n) :
    A *ᵥ (fun i => R i j) = d j • (fun i => R i j) := by
  ext i
  have := congrFun (congrFun h i) j
  rw [Matrix.mul_diagonal, Matrix.mul_apply] at this
  simp only [Matrix.mulVec, dotProduct, Pi.smul_apply, smul_eq_mul]
  rw [this]; ring

/-- Each diagonal entry of a real diagonalization is a root of `μ ↦ det (A - μ I)`. -/
theorem diag_entry_is_root {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ} (hR : IsUnit R.det)
    (h : A * R = R * Matrix.diagonal d) (j : Fin n) :
    (A - d j • (1 : Matrix (Fin n) (Fin n) ℝ)).det = 0 := by
  rw [← Matrix.exists_mulVec_eq_zero_iff]
  refine ⟨fun i => R i j, ?_, ?_⟩
  · intro hcol
    have : R.det = 0 := by
      rw [← Matrix.det_transpose]
      exact Matrix.det_eq_zero_of_row_eq_zero j (fun i => by simpa using congrFun hcol i)
    exact hR.ne_zero this
  · rw [Matrix.sub_mulVec, Matrix.smul_mulVec, Matrix.one_mulVec, mulVec_col_of_mul_eq h j, sub_self]

/-- If `a` is the only real root of `det (A - μ I)` and `A ≠ a I`, then `A` has no real eigenbasis. -/
theorem not_diagonalizable_of_unique_root {A : Matrix (Fin n) (Fin n) ℝ} (a : ℝ)
    (hroot : ∀ μ, (A - μ • (1 : Matrix (Fin n) (Fin n) ℝ)).det = 0 → μ = a)
    (hne : A ≠ a • (1 : Matrix (Fin n) (Fin n) ℝ)) : ¬ RealDiagonalizable A := by
  rintro ⟨R, d, hR, hAR⟩
  have hd : ∀ j, d j = a := fun j => hroot _ (diag_entry_is_root hR hAR j)
  have hD : Matrix.diagonal d = a • (1 : Matrix (Fin n) (Fin n) ℝ) := by
    ext i j
    by_cases hij : i = j
    · subst hij; simp [hd]
    · simp [Matrix.diagonal_apply_ne _ hij, Matrix.one_apply_ne hij]
  apply hne
  calc A = A * R * R⁻¹ := by rw [Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hR, Matrix.mul_one]
    _ = R * (a • (1 : Matrix (Fin n) (Fin n) ℝ)) * R⁻¹ := by rw [hAR, hD]
    _ = a • (1 : Matrix (Fin n) (Fin n) ℝ) := by
      rw [Matrix.mul_smul, Matrix.mul_one, Matrix.smul_mul, Matrix.mul_nonsing_inv _ hR]

/-- A real eigenbasis forces every root of the characteristic polynomial to be real-listed:
the characteristic polynomial of a diagonalizable matrix is `∏ (d j - μ)`. -/
theorem det_sub_smul_of_diagonalization {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ}
    (hR : IsUnit R.det) (h : A * R = R * Matrix.diagonal d) (μ : ℝ) :
    (A - μ • (1 : Matrix (Fin n) (Fin n) ℝ)).det = ∏ j, (d j - μ) := by
  have hA : A = R * Matrix.diagonal d * R⁻¹ := by
    rw [← h, Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hR, Matrix.mul_one]
  have : A - μ • (1 : Matrix (Fin n) (Fin n) ℝ) = R * (Matrix.diagonal d - μ • 1) * R⁻¹ := by
    rw [hA, Matrix.mul_sub, Matrix.sub_mul, Matrix.mul_smul, Matrix.mul_one, Matrix.smul_mul,
      Matrix.mul_nonsing_inv _ hR]
  rw [this, Matrix.det_mul, Matrix.det_mul, Matrix.det_nonsing_inv, mul_comm, ← mul_assoc,
    Ring.inverse_mul_cancel _ hR, one_mul]
  rw [show Matrix.diagonal d - μ • (1 : Matrix (Fin n) (Fin n) ℝ) = Matrix.diagonal (fun j => d j - μ) by
    ext i j; by_cases hij : i = j
    · subst hij; simp
    · simp [Matrix.diagonal_apply_ne _ hij, Matrix.one_apply_ne hij]]
  exact Matrix.det_diagonal

/-- Columns of an invertible matrix are nonzero. -/
theorem col_ne_zero {R : Matrix (Fin n) (Fin n) ℝ} (hR : R.det ≠ 0) (j : Fin n) : (fun i => R i j) ≠ 0 := by
  intro hcol
  apply hR
  rw [← Matrix.det_transpose]
  exact Matrix.det_eq_zero_of_row_eq_zero j (fun i => by simpa using congrFun hcol i)

/-- Eigenpairs read off a diagonalization: column `j` is a nonzero eigenvector for `d j`. -/
theorem eigenpairs_of_diagonalization {A R : Matrix (Fin n) (Fin n) ℝ} {d : Fin n → ℝ}
    (hR : R.det ≠ 0) (h : A * R = R * Matrix.diagonal d) (j : Fin n) :
    A *ᵥ (fun i => R i j) = d j • (fun i => R i j) ∧ (fun i => R i j) ≠ 0 :=
  ⟨mulVec_col_of_mul_eq h j, col_ne_zero hR j⟩

/-! ### The characteristic-polynomial shape shared by all published Euler Jacobians

`det (A - μ I) = c (μ - a)^k ((μ - a)² - X)`, with `a` the advection speed and `X` the radicand
of the published acoustic speeds `a ∓ √X`. -/

section charpoly
variable (c a X : ℝ) (k : ℕ)

theorem root_center (hk : k ≠ 0) : c * (a - a) ^ k * ((a - a) ^ 2 - X) = 0 := by
  simp [zero_pow hk]

theorem root_minus (hk : k ≠ 0) : c * ((a - √X) - a) ^ k * (((a - √X) - a) ^ 2 - X) = 0 := by
  rcases le_or_gt 0 X with hX | hX
  · have := Real.sq_sqrt hX
    have h2 : ((a - √X) - a) ^ 2 - X = 0 := by nlinarith
    rw [h2, mul_zero]
  · rw [Real.sqrt_eq_zero'.mpr hX.le]; simp [zero_pow hk]

theorem root_plus (hk : k ≠ 0) : c * ((a + √X) - a) ^ k * (((a + √X) - a) ^ 2 - X) = 0 := by
  rcases le_or_gt 0 X with hX | hX
  · have := Real.sq_sqrt hX
    have h2 : ((a + √X) - a) ^ 2 - X = 0 := by nlinarith
    rw [h2, mul_zero]
  · rw [Real.sqrt_eq_zero'.mpr hX.le]; simp [zero_pow hk]

/-- The characteristic polynomial splits over ℝ as `c (μ - (a - √X)) (μ - a)^k (μ - (a + √X))`
exactly when `X ≥ 0`. -/
theorem charpoly_split_iff (hc : c ≠ 0) :
    (∀ μ, c * (μ - a) ^ k * ((μ - a) ^ 2 - X) = c * (μ - (a - √X)) * (μ - a) ^ k * (μ - (a + √X))) ↔
      0 ≤ X := by
  constructor
  · intro h
    have h1 := h (a + 1)
    have hs : (√X) ^ 2 = X := by
      have : c * (1 - X) = c * (1 - (√X) ^ 2) := by
        have e1 : c * (a + 1 - a) ^ k * ((a + 1 - a) ^ 2 - X) = c * (1 - X) := by simp
        have e2 : c * (a + 1 - (a - √X)) * (a + 1 - a) ^ k * (a + 1 - (a + √X)) = c * (1 - (√X) ^ 2) := by
          simp; ring
        rw [← e1, ← e2, h1]
      have := mul_left_cancel₀ hc this
      linarith
    rw [← hs]; positivity
  · intro hX μ
    have := Real.sq_sqrt hX
    linear_combination (c * (μ - a) ^ k) * this

/-- If `X ≤ 0`, the only real root of `c (μ - a)^k ((μ - a)² - X)` is `a`. -/
theorem unique_root_of_nonpos (hc : c ≠ 0) (hX : X ≤ 0) (μ : ℝ)
    (h : c * (μ - a) ^ k * ((μ - a) ^ 2 - X) = 0) : μ = a := by
  rcases mul_eq_zero.mp h with h1 | h1
  · rcases mul_eq_zero.mp h1 with h2 | h2
    · exact absurd h2 hc
    · exact sub_eq_zero.mp (pow_eq_zero_iff'.mp h2).1
  · have : (μ - a) ^ 2 = 0 := by nlinarith [sq_nonneg (μ - a)]
    exact sub_eq_zero.mp (pow_eq_zero_iff'.mp this).1

end charpoly

/-- **Diagonalizability criterion.** Suppose `det (A - μ I) = c (μ - a)^k ((μ - a)² - X)` for all
`μ` (`c ≠ 0`), `A` is not a scalar matrix, and `X > 0` supplies a real eigenbasis. Then `A` is
real-diagonalizable exactly when `X > 0`. -/
theorem diagonalizable_iff_of_charpoly {A : Matrix (Fin n) (Fin n) ℝ} {c a X : ℝ} {k : ℕ} (hc : c ≠ 0)
    (hdet : ∀ μ, (A - μ • (1 : Matrix (Fin n) (Fin n) ℝ)).det = c * (μ - a) ^ k * ((μ - a) ^ 2 - X))
    (hne : A ≠ a • (1 : Matrix (Fin n) (Fin n) ℝ)) (hpos : 0 < X → RealDiagonalizable A) :
    RealDiagonalizable A ↔ 0 < X := by
  refine ⟨fun hd => ?_, hpos⟩
  by_contra hX
  exact not_diagonalizable_of_unique_root a
    (fun μ h => unique_root_of_nonpos c a X k hc (not_lt.mp hX) μ (by rw [← hdet μ]; exact h)) hne hd

/-! ### Fréchet derivatives of maps `(Fin n → ℝ) → (Fin n → ℝ)` -/

/-- A row of a Jacobian as a continuous linear functional. -/
noncomputable def rowCLM (r : Fin n → ℝ) : (Fin n → ℝ) →L[ℝ] ℝ :=
  ∑ j, r j • ContinuousLinearMap.proj j

@[simp] theorem rowCLM_apply (r : Fin n → ℝ) (v : Fin n → ℝ) : rowCLM r v = ∑ j, r j * v j := by
  simp [rowCLM]

/-- A Jacobian matrix as a continuous linear map. -/
noncomputable def matCLM (J : Matrix (Fin n) (Fin n) ℝ) : (Fin n → ℝ) →L[ℝ] (Fin n → ℝ) :=
  ContinuousLinearMap.pi fun i => rowCLM (J i)

@[simp] theorem matCLM_apply (J : Matrix (Fin n) (Fin n) ℝ) (v : Fin n → ℝ) : matCLM J v = J *ᵥ v := by
  ext i; simp [matCLM, Matrix.mulVec, dotProduct]

theorem hasFDerivAt_matCLM_of_rows {f : (Fin n → ℝ) → (Fin n → ℝ)} {J : Matrix (Fin n) (Fin n) ℝ}
    {x : Fin n → ℝ} (h : ∀ i, HasFDerivAt (fun v => f v i) (rowCLM (J i)) x) :
    HasFDerivAt f (matCLM J) x :=
  hasFDerivAt_pi.2 fun i => by simpa [matCLM] using h i

/-- Fréchet quotient rule for real-valued functions. -/
theorem hasFDerivAt_div {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    {c d : E → ℝ} {c' d' : E →L[ℝ] ℝ} {x : E}
    (hc : HasFDerivAt c c' x) (hd : HasFDerivAt d d' x) (hx : d x ≠ 0) :
    HasFDerivAt (fun y => c y / d y)
      ((d x)⁻¹ • c' + c x • ((ContinuousLinearMap.toSpanSingleton ℝ (-(d x ^ 2)⁻¹)).comp d')) x := by
  have hi : HasFDerivAt (fun y => (d y)⁻¹)
      ((ContinuousLinearMap.toSpanSingleton ℝ (-(d x ^ 2)⁻¹)).comp d') x :=
    (hasFDerivAt_inv hx).comp x hd
  simp only [div_eq_mul_inv]
  refine (hc.fun_mul hi).congr_fderiv ?_
  ext v; simp; ring

/-- Build `HasFDerivAt (fun v => e v) ?D x` for a rational expression `e` in the coordinates `v i`.
Side conditions `d x ≠ 0` from quotients are discharged by `simpa using h` for the supplied `h`. -/
syntax "rlt_fderiv" term : tactic
macro_rules
  | `(tactic| rlt_fderiv $h) => `(tactic| repeat' first
      | exact hasFDerivAt_const _ _
      | exact hasFDerivAt_apply _ _
      | apply hasFDerivAt_div
      | apply HasFDerivAt.fun_add
      | apply HasFDerivAt.fun_sub
      | apply HasFDerivAt.fun_mul
      | apply HasFDerivAt.fun_neg
      | simpa using $h)

end RLTHyperbolicity
