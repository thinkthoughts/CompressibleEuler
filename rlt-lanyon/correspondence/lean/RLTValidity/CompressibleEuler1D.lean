import RLTValidity.Gen.compressible_euler_1d
import RLTLanyon.Counterexample

/-!
# RLT-LANYON-001C — what the published validity conditions imply (compressible Euler 1D)

`Valid` is the generated predicate (`RLTValidity.Gen.compressible_euler_1d`, kernel-checked
against the specification's assumption lists). `Admissible`, `pressure`, `jacMatrix`, `U₀`, `P₀`
come from RLT-LANYON-001A (unchanged). Upstream definitions are imported verbatim.
-/

namespace RLTValidity.Admissibility.CompressibleEuler1D

open _root_.compressible_euler_1d RLTLanyon.CompressibleEuler1D Matrix
open RLTValidity.compressible_euler_1d (Valid StateValid ParametersValid)

/-- Real diagonalizability of a 3 × 3 matrix. -/
def RealDiagonalizable (A : Matrix (Fin 3) (Fin 3) ℝ) : Prop :=
  ∃ (R : Matrix (Fin 3) (Fin 3) ℝ) (d : Fin 3 → ℝ), IsUnit R.det ∧ A * R = R * Matrix.diagonal d

/-! ### Accessors for the generated predicate -/

theorem valid_iff (P : Parameters) (U : State) :
    Valid P U ↔ (0 < U.rho ∧ 0 < U.energy) ∧ 1 < P.gas_gamma := by
  simp only [Valid, StateValid, ParametersValid, gt_iff_lt]

theorem Valid.rho_pos {P : Parameters} {U : State} (h : Valid P U) : 0 < U.rho := ((valid_iff P U).1 h).1.1
theorem Valid.energy_pos {P : Parameters} {U : State} (h : Valid P U) : 0 < U.energy := ((valid_iff P U).1 h).1.2
theorem Valid.gamma_gt_one {P : Parameters} {U : State} (h : Valid P U) : 1 < P.gas_gamma := ((valid_iff P U).1 h).2

/-! ### 1–2. The 001A witness satisfies the published validity conditions -/

/-- (1) ρ = 1, m = 2, E = 1, γ = 7/5 satisfies the published (generated) validity predicate. -/
theorem valid_witness : Valid P₀ U₀ := by
  simp only [Valid, StateValid, ParametersValid, U₀, P₀]; norm_num

/-- (2) …and has p = −2/5, so it lies outside the admissible hyperbolic region of 001A. -/
theorem witness_outside_admissible : Valid P₀ U₀ ∧ pressure P₀ U₀ = -2 / 5 ∧ ¬ Admissible P₀ U₀ :=
  ⟨valid_witness, pressure_neg, not_admissible⟩

/-! ### 3. Published validity plus positive pressure is exactly 001A admissibility -/

/-- Admissibility implies positive energy: the specification's `energy > 0` is redundant once p > 0. -/
theorem energy_pos_of_admissible {P : Parameters} {U : State} (h : Admissible P U) : 0 < U.energy := by
  have hp := h.pressure_pos; have hr := h.rho_pos; have hg := h.gamma_gt_one
  simp only [pressure] at hp
  have h1 : 0 < U.energy - 1 / 2 * (U.mom * U.mom / U.rho) := by
    by_contra hc; have hc := not_lt.mp hc; nlinarith
  have h2 : 0 ≤ U.mom * U.mom / U.rho := div_nonneg (mul_self_nonneg _) hr.le
  linarith

/-- (3) `Valid ∧ 0 < p` implies `Admissible`, and conversely: the two are equivalent. -/
theorem admissible_iff_valid_and_pressure_pos (P : Parameters) (U : State) :
    Admissible P U ↔ Valid P U ∧ 0 < pressure P U := by
  rw [valid_iff]
  constructor
  · intro h
    exact ⟨⟨⟨h.rho_pos, energy_pos_of_admissible h⟩, h.gamma_gt_one⟩, h.pressure_pos⟩
  · rintro ⟨⟨⟨hr, _⟩, hg⟩, hp⟩
    exact ⟨hr, hg, hp⟩

theorem valid_and_pressure_pos_imp_admissible {P : Parameters} {U : State}
    (h : Valid P U) (hp : 0 < pressure P U) : Admissible P U :=
  (admissible_iff_valid_and_pressure_pos P U).2 ⟨h, hp⟩

/-! ### General characteristic polynomial (no sign assumption on the radicand) -/

/-- For ρ ≠ 0: det(J − μI) = −(μ − u)((μ − u)² − γp/ρ), with u = m/ρ. -/
theorem det_jac_sub_smul_general (C : Coordinates) (P : Parameters) (U : State) (μ : ℝ) (hr : U.rho ≠ 0) :
    (jacMatrix C P U - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det =
      -((μ - U.mom / U.rho) * ((μ - U.mom / U.rho) ^ 2 - soundSpeedSq P U)) := by
  obtain ⟨r, m, E⟩ := U
  obtain ⟨g⟩ := P
  simp only at hr
  rw [Matrix.det_fin_three]
  simp [jacMatrix, xFluxJacobianExprs, soundSpeedSq, pressure]
  norm_num
  field_simp
  ring

/-- If γp/ρ ≤ 0, the only real root of the characteristic polynomial is u. -/
theorem root_eq_u_of_radicand_nonpos (C : Coordinates) (P : Parameters) (U : State) (hr : U.rho ≠ 0)
    (hX : soundSpeedSq P U ≤ 0) (μ : ℝ) (h : (jacMatrix C P U - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0) :
    μ = U.mom / U.rho := by
  rw [det_jac_sub_smul_general C P U μ hr, neg_eq_zero] at h
  rcases mul_eq_zero.mp h with h1 | h1
  · linarith
  · have : (μ - U.mom / U.rho) ^ 2 = 0 := by nlinarith [sq_nonneg (μ - U.mom / U.rho)]
    have := pow_eq_zero_iff (n := 2) (by norm_num) |>.mp this
    linarith

/-- Each diagonal entry of a real diagonalization is a root of the characteristic polynomial. -/
theorem diag_entry_is_root (A R : Matrix (Fin 3) (Fin 3) ℝ) (d : Fin 3 → ℝ) (hR : IsUnit R.det)
    (hAR : A * R = R * Matrix.diagonal d) (j : Fin 3) : (A - d j • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 := by
  rw [← Matrix.exists_mulVec_eq_zero_iff]
  refine ⟨fun i => R i j, ?_, ?_⟩
  · intro hcol
    have : R.det = 0 := by
      rw [← Matrix.det_transpose]
      exact Matrix.det_eq_zero_of_row_eq_zero j (fun i => by simpa using congrFun hcol i)
    exact hR.ne_zero this
  · have key : A *ᵥ (fun i => R i j) = d j • (fun i => R i j) := by
      ext i
      have := congrFun (congrFun hAR i) j
      rw [Matrix.mul_diagonal, Matrix.mul_apply] at this
      simp only [Matrix.mulVec, dotProduct, Pi.smul_apply, smul_eq_mul]
      rw [this]; ring
    rw [Matrix.sub_mulVec, Matrix.smul_mulVec, Matrix.one_mulVec, key, sub_self]

theorem jac_ne_smul_one (C : Coordinates) (P : Parameters) (U : State) (c : ℝ) :
    jacMatrix C P U ≠ c • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
  intro h
  have := congrFun (congrFun h 0) 1
  simp [jacMatrix, xFluxJacobianExprs] at this

/-- If γp/ρ ≤ 0 (and ρ ≠ 0), the Jacobian is not diagonalizable over ℝ. -/
theorem not_diagonalizable_of_radicand_nonpos (C : Coordinates) (P : Parameters) (U : State)
    (hr : U.rho ≠ 0) (hX : soundSpeedSq P U ≤ 0) : ¬ RealDiagonalizable (jacMatrix C P U) := by
  rintro ⟨R, d, hR, hJR⟩
  have hd : ∀ j, d j = U.mom / U.rho := fun j =>
    root_eq_u_of_radicand_nonpos C P U hr hX _ (diag_entry_is_root _ R d hR hJR j)
  have hD : Matrix.diagonal d = (U.mom / U.rho) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
    ext i j
    by_cases hij : i = j
    · subst hij; simp [hd]
    · simp [Matrix.diagonal_apply_ne _ hij, Matrix.one_apply_ne hij]
  apply jac_ne_smul_one C P U (U.mom / U.rho)
  calc jacMatrix C P U = jacMatrix C P U * R * R⁻¹ := by
        rw [Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hR, Matrix.mul_one]
    _ = R * ((U.mom / U.rho) • (1 : Matrix (Fin 3) (Fin 3) ℝ)) * R⁻¹ := by rw [hJR, hD]
    _ = (U.mom / U.rho) • (1 : Matrix (Fin 3) (Fin 3) ℝ) := by
      rw [Matrix.mul_smul, Matrix.mul_one, Matrix.smul_mul, Matrix.mul_nonsing_inv _ hR]

/-! ### 5. Exact additional assumption: under `Valid`, everything turns on p > 0 -/

theorem soundSpeedSq_pos_iff (P : Parameters) (U : State) (h : Valid P U) :
    0 < soundSpeedSq P U ↔ 0 < pressure P U := by
  have hr := Valid.rho_pos h
  have hg0 : (0 : ℝ) < P.gas_gamma := by linarith [Valid.gamma_gt_one h]
  unfold soundSpeedSq
  constructor
  · intro hs; by_contra hp; have hp := not_lt.mp hp
    have : P.gas_gamma * pressure P U / U.rho ≤ 0 :=
      div_nonpos_of_nonpos_of_nonneg (mul_nonpos_of_nonneg_of_nonpos hg0.le hp) hr.le
    linarith
  · intro hp; exact div_pos (mul_pos hg0 hp) hr

/-- (5a) Under the published validity conditions, strict ordering λ₁ < λ₂ < λ₃ of the upstream
characteristic speeds holds exactly when p > 0. -/
theorem strictly_ordered_iff_pressure_pos (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    ((xFluxJacobianEigenExprs C P U).lambda1 < (xFluxJacobianEigenExprs C P U).lambda2 ∧
     (xFluxJacobianEigenExprs C P U).lambda2 < (xFluxJacobianEigenExprs C P U).lambda3) ↔
      0 < pressure P U := by
  obtain ⟨h1, h2, h3⟩ := lambda_eq C P U
  rw [h1, h2, h3, ← soundSpeedSq_pos_iff P U h]
  constructor
  · rintro ⟨ha, _⟩
    exact Real.sqrt_pos.mp (by linarith)
  · intro hs
    have := Real.sqrt_pos.mpr hs
    constructor <;> linarith

/-- (5b) Under the published validity conditions, the upstream Jacobian is diagonalizable over ℝ
exactly when p > 0. -/
theorem diagonalizable_iff_pressure_pos (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    RealDiagonalizable (jacMatrix C P U) ↔ 0 < pressure P U := by
  constructor
  · intro hd
    by_contra hp; have hp := not_lt.mp hp
    have hX : soundSpeedSq P U ≤ 0 := by
      by_contra hX; have hX := not_le.mp hX
      exact absurd ((soundSpeedSq_pos_iff P U h).1 hX) (not_lt.mpr hp)
    exact not_diagonalizable_of_radicand_nonpos C P U (Valid.rho_pos h).ne' hX hd
  · intro hp
    have hA := valid_and_pressure_pos_imp_admissible h hp
    obtain ⟨hJR, _, hne, _⟩ := diagonalization C P U hA
    exact ⟨_, _, isUnit_iff_ne_zero.mpr hne, hJR⟩

/-- 001A Objective 1 needs only ρ ≠ 0, which the published validity conditions supply. -/
theorem jacobian_is_derivative_of_valid (C : Coordinates) (P : Parameters) (U : State) (h : Valid P U) :
    HasFDerivAt (fluxMap C P) (jacCLM C P U) (ofState U) :=
  hasFDerivAt_fluxMap C P U (Valid.rho_pos h).ne'

/-! ### 4. The published validity conditions alone imply neither property -/

/-- (4a) Validity does not imply strict hyperbolicity (strict ordering of the characteristic speeds). -/
theorem valid_not_sufficient_strict :
    ¬ ∀ (C : Coordinates) (P : Parameters) (U : State), Valid P U →
      ((xFluxJacobianEigenExprs C P U).lambda1 < (xFluxJacobianEigenExprs C P U).lambda2 ∧
       (xFluxJacobianEigenExprs C P U).lambda2 < (xFluxJacobianEigenExprs C P U).lambda3) := by
  intro hall
  have := (strictly_ordered_iff_pressure_pos C₀ P₀ U₀ valid_witness).1 (hall C₀ P₀ U₀ valid_witness)
  rw [pressure_neg] at this; norm_num at this

/-- (4b) Validity does not imply real diagonalizability of the Jacobian. -/
theorem valid_not_sufficient_diagonalizable :
    ¬ ∀ (C : Coordinates) (P : Parameters) (U : State), Valid P U → RealDiagonalizable (jacMatrix C P U) := by
  intro hall
  have := (diagonalizable_iff_pressure_pos C₀ P₀ U₀ valid_witness).1 (hall C₀ P₀ U₀ valid_witness)
  rw [pressure_neg] at this; norm_num at this

/-- Necessity of p > 0 is strict: validity with p = 0 already fails (boundary witness). -/
theorem valid_zero_pressure_witness :
    Valid ⟨7 / 5⟩ ⟨1, 2, 2⟩ ∧ pressure ⟨7 / 5⟩ ⟨1, 2, 2⟩ = 0 ∧
      ¬ RealDiagonalizable (jacMatrix C₀ ⟨7 / 5⟩ ⟨1, 2, 2⟩) := by
  have hv : Valid ⟨7 / 5⟩ ⟨1, 2, 2⟩ := by
    simp only [Valid, StateValid, ParametersValid]; norm_num
  have hp : pressure ⟨7 / 5⟩ ⟨1, 2, 2⟩ = 0 := by norm_num [pressure]
  refine ⟨hv, hp, fun hd => ?_⟩
  have := (diagonalizable_iff_pressure_pos C₀ _ _ hv).1 hd
  rw [hp] at this; exact lt_irrefl _ this

end RLTValidity.Admissibility.CompressibleEuler1D
