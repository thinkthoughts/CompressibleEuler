import RLTLanyon.Jacobian

/-!
# RLT-LANYON-001A — Objectives 2 and 3: characteristic speeds of the upstream Jacobian

All statements are about the upstream definitions `xFluxJacobianExprs` and
`xFluxJacobianEigenExprs` (imported verbatim). New definitions here (`pressure`,
`jacMatrix`, `eigvecMatrix`) are RLT reading aids; each is stated in terms of upstream fields.
-/

namespace RLTLanyon.CompressibleEuler1D

open compressible_euler_1d Matrix

/-- Ideal-gas pressure, exactly as the upstream specification's `p` binding:
`p = (γ - 1) (E - ½ m²/ρ)`. -/
noncomputable def pressure (P : Parameters) (U : State) : ℝ :=
  (P.gas_gamma - 1) * (U.energy - (1 / 2 : ℝ) * ((U.mom * U.mom) / U.rho))

/-- The radicand inside the upstream eigenvalue expressions (`c² = γ p / ρ`). -/
noncomputable def soundSpeedSq (P : Parameters) (U : State) : ℝ :=
  (P.gas_gamma * pressure P U) / U.rho

/-- The upstream Jacobian as a `3 × 3` real matrix (row = flux component, column = state
variable). -/
noncomputable def jacMatrix (C : Coordinates) (P : Parameters) (U : State) : Matrix (Fin 3) (Fin 3) ℝ :=
  let J := xFluxJacobianExprs C P U
  !![J.flux_rho.d_rho,    J.flux_rho.d_mom,    J.flux_rho.d_energy;
     J.flux_mom.d_rho,    J.flux_mom.d_mom,    J.flux_mom.d_energy;
     J.flux_energy.d_rho, J.flux_energy.d_mom, J.flux_energy.d_energy]

/-- `jacMatrix` and `jacCLM` (Objective 1) represent the same linear map. -/
theorem jacCLM_apply_eq_mulVec (C : Coordinates) (P : Parameters) (U : State) (v : E3) :
    jacCLM C P U v =
      let w := jacMatrix C P U *ᵥ ![v.1, v.2.1, v.2.2]
      (w 0, w 1, w 2) := by
  simp [jacCLM, jacMatrix, Matrix.mulVec, dotProduct, Fin.sum_univ_three]

/-! ### Core algebraic lemma -/

/-- **Characteristic polynomial, factored.** If `s² = γ p / ρ` (with `ρ ≠ 0`, `γ ≠ 0`,
`γ ≠ 1`), then for every `μ`,
`det (J - μ I) = -(μ - (u - s)) (μ - u) (μ - (u + s))` with `u = m / ρ`. -/
theorem det_jac_sub_smul (C : Coordinates) (g r m E s μ : ℝ)
    (hr : r ≠ 0) (hg : g ≠ 0) (hg1 : g - 1 ≠ 0)
    (hs : s ^ 2 = soundSpeedSq ⟨g⟩ ⟨r, m, E⟩) :
    (jacMatrix C ⟨g⟩ ⟨r, m, E⟩ - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det =
      -((μ - (m / r - s)) * (μ - m / r) * (μ - (m / r + s))) := by
  have hE : E = m * m / (2 * r) + r * s ^ 2 / (g * (g - 1)) := by
    simp only [soundSpeedSq, pressure] at hs
    field_simp at hs ⊢
    linear_combination (-1 : ℝ) * hs
  subst hE
  rw [Matrix.det_fin_three]
  simp [jacMatrix, xFluxJacobianExprs]
  norm_num
  field_simp
  ring

/-- The radicand of the upstream eigenvalue expressions is `soundSpeedSq` (definitional). -/
theorem lambda_eq (C : Coordinates) (P : Parameters) (U : State) :
    (xFluxJacobianEigenExprs C P U).lambda1 = U.mom / U.rho - Real.sqrt (soundSpeedSq P U) ∧
    (xFluxJacobianEigenExprs C P U).lambda2 = U.mom / U.rho ∧
    (xFluxJacobianEigenExprs C P U).lambda3 = U.mom / U.rho + Real.sqrt (soundSpeedSq P U) :=
  ⟨rfl, rfl, rfl⟩

/-- The upstream wave-speed estimates `μᵢ` (which transcribe the specification's `'wavespeeds`
and match the published C `compressible_euler_1d_x_wavespeed`) coincide with the upstream
eigenvalue expressions `λᵢ`. Results below about `λᵢ` therefore apply to the specified `μᵢ`. -/
theorem mu_eq_lambda (C : Coordinates) (P : Parameters) (U : State) :
    (xWaveSpeedExprs C P U).mu1 = (xFluxJacobianEigenExprs C P U).lambda1 ∧
    (xWaveSpeedExprs C P U).mu2 = (xFluxJacobianEigenExprs C P U).lambda2 ∧
    (xWaveSpeedExprs C P U).mu3 = (xFluxJacobianEigenExprs C P U).lambda3 :=
  ⟨rfl, rfl, rfl⟩

/-! ### Admissible states: `ρ > 0`, `p > 0`, `γ > 1` -/

/-- Physical admissibility used by Objectives 2–3 (the hyperbolic region). -/
structure Admissible (P : Parameters) (U : State) : Prop where
  rho_pos : 0 < U.rho
  gamma_gt_one : 1 < P.gas_gamma
  pressure_pos : 0 < pressure P U

theorem Admissible.soundSpeedSq_pos {P : Parameters} {U : State} (h : Admissible P U) :
    0 < soundSpeedSq P U :=
  div_pos (mul_pos (by linarith [h.gamma_gt_one]) h.pressure_pos) h.rho_pos

theorem Admissible.sqrt_pos {P : Parameters} {U : State} (h : Admissible P U) :
    0 < Real.sqrt (soundSpeedSq P U) :=
  Real.sqrt_pos.mpr h.soundSpeedSq_pos

/-- Factorised characteristic polynomial at an admissible state, in upstream terms. -/
theorem det_jac_sub_smul_admissible (C : Coordinates) (P : Parameters) (U : State)
    (h : Admissible P U) (μ : ℝ) :
    (jacMatrix C P U - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det =
      -((μ - (xFluxJacobianEigenExprs C P U).lambda1) *
        (μ - (xFluxJacobianEigenExprs C P U).lambda2) *
        (μ - (xFluxJacobianEigenExprs C P U).lambda3)) := by
  obtain ⟨hl1, hl2, hl3⟩ := lambda_eq C P U
  rw [hl1, hl2, hl3]
  obtain ⟨r, m, E⟩ := U
  obtain ⟨g⟩ := P
  have hr : r ≠ 0 := h.rho_pos.ne'
  have hg : g ≠ 0 := by have := h.gamma_gt_one; simp at this; linarith
  have hg1 : g - 1 ≠ 0 := by have := h.gamma_gt_one; simp at this; linarith
  exact det_jac_sub_smul C g r m E _ μ hr hg hg1 (Real.sq_sqrt h.soundSpeedSq_pos.le)

/-- **Objective 2.** Each upstream characteristic-speed expression satisfies the
characteristic equation `det (J - λ I) = 0` of the upstream Jacobian. -/
theorem charEq (C : Coordinates) (P : Parameters) (U : State) (h : Admissible P U) :
    (jacMatrix C P U - (xFluxJacobianEigenExprs C P U).lambda1 • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 ∧
    (jacMatrix C P U - (xFluxJacobianEigenExprs C P U).lambda2 • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 ∧
    (jacMatrix C P U - (xFluxJacobianEigenExprs C P U).lambda3 • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 := by
  refine ⟨?_, ?_, ?_⟩ <;> rw [det_jac_sub_smul_admissible C P U h] <;> ring

/-- Objective 2 (completeness): the real roots of the characteristic equation are exactly the
three upstream expressions. -/
theorem charEq_iff (C : Coordinates) (P : Parameters) (U : State) (h : Admissible P U) (μ : ℝ) :
    (jacMatrix C P U - μ • (1 : Matrix (Fin 3) (Fin 3) ℝ)).det = 0 ↔
      μ = (xFluxJacobianEigenExprs C P U).lambda1 ∨
      μ = (xFluxJacobianEigenExprs C P U).lambda2 ∨
      μ = (xFluxJacobianEigenExprs C P U).lambda3 := by
  rw [det_jac_sub_smul_admissible C P U h, neg_eq_zero, mul_eq_zero, mul_eq_zero,
    sub_eq_zero, sub_eq_zero, sub_eq_zero, or_assoc]

/-- **Objective 3a.** Strict ordering `λ₁ < λ₂ < λ₃` (strict hyperbolicity). -/
theorem lambda_strictMono (C : Coordinates) (P : Parameters) (U : State) (h : Admissible P U) :
    (xFluxJacobianEigenExprs C P U).lambda1 < (xFluxJacobianEigenExprs C P U).lambda2 ∧
    (xFluxJacobianEigenExprs C P U).lambda2 < (xFluxJacobianEigenExprs C P U).lambda3 := by
  obtain ⟨hl1, hl2, hl3⟩ := lambda_eq C P U
  have := h.sqrt_pos
  rw [hl1, hl2, hl3]
  constructor <;> linarith

/-! ### Objective 3b: diagonalisation -/

/-- Right-eigenvector matrix (columns: `λ₁, λ₂, λ₃` families), with `u = m/ρ`,
`c = √(γ p / ρ)`, `H = (E + p)/ρ`. -/
noncomputable def eigvecMatrixOf (r m E g s : ℝ) : Matrix (Fin 3) (Fin 3) ℝ :=
  let u := m / r
  let H := (E + pressure ⟨g⟩ ⟨r, m, E⟩) / r
  !![1, 1, 1;
     u - s, u, u + s;
     H - u * s, u * u / 2, H + u * s]

noncomputable def eigvecMatrix (P : Parameters) (U : State) : Matrix (Fin 3) (Fin 3) ℝ :=
  eigvecMatrixOf U.rho U.mom U.energy P.gas_gamma (Real.sqrt (soundSpeedSq P U))

theorem jac_mul_eigvec_core (C : Coordinates) (g r m E s : ℝ)
    (hr : r ≠ 0) (hg : g ≠ 0) (hg1 : g - 1 ≠ 0)
    (hs : s ^ 2 = soundSpeedSq ⟨g⟩ ⟨r, m, E⟩) :
    jacMatrix C ⟨g⟩ ⟨r, m, E⟩ * eigvecMatrixOf r m E g s =
      eigvecMatrixOf r m E g s * Matrix.diagonal ![m / r - s, m / r, m / r + s] := by
  have hE : E = m * m / (2 * r) + r * s ^ 2 / (g * (g - 1)) := by
    simp only [soundSpeedSq, pressure] at hs
    field_simp at hs ⊢
    linear_combination (-1 : ℝ) * hs
  subst hE
  ext i j
  fin_cases i <;> fin_cases j <;>
    simp [jacMatrix, xFluxJacobianExprs, eigvecMatrixOf, pressure, Matrix.mul_apply,
      Fin.sum_univ_three, Matrix.diagonal] <;>
    norm_num <;> field_simp <;> ring

theorem det_eigvec_core (g r m E s : ℝ) (hr : r ≠ 0) (hg : g ≠ 0) (hg1 : g - 1 ≠ 0)
    (hs : s ^ 2 = soundSpeedSq ⟨g⟩ ⟨r, m, E⟩) :
    (eigvecMatrixOf r m E g s).det = 2 * s ^ 3 / (g - 1) := by
  have hE : E = m * m / (2 * r) + r * s ^ 2 / (g * (g - 1)) := by
    simp only [soundSpeedSq, pressure] at hs
    field_simp at hs ⊢
    linear_combination (-1 : ℝ) * hs
  subst hE
  rw [Matrix.det_fin_three]
  simp [eigvecMatrixOf, pressure]
  field_simp
  ring

/-- **Objective 3b.** At an admissible state the upstream Jacobian is diagonalised by
`eigvecMatrix`, with the upstream characteristic speeds on the diagonal:
`J R = R Λ`, `det R = 2 c³ / (γ - 1) ≠ 0`, hence `J = R Λ R⁻¹`. -/
theorem diagonalization (C : Coordinates) (P : Parameters) (U : State) (h : Admissible P U) :
    let R := eigvecMatrix P U
    let Λ := Matrix.diagonal ![(xFluxJacobianEigenExprs C P U).lambda1,
      (xFluxJacobianEigenExprs C P U).lambda2, (xFluxJacobianEigenExprs C P U).lambda3]
    jacMatrix C P U * R = R * Λ ∧
    R.det = 2 * Real.sqrt (soundSpeedSq P U) ^ 3 / (P.gas_gamma - 1) ∧
    R.det ≠ 0 ∧
    jacMatrix C P U = R * Λ * R⁻¹ := by
  intro R Λ
  have hc := h.sqrt_pos
  have hγ := h.gamma_gt_one
  obtain ⟨hl1, hl2, hl3⟩ := lambda_eq C P U
  have hr : U.rho ≠ 0 := h.rho_pos.ne'
  have hg : P.gas_gamma ≠ 0 := by linarith
  have hg1 : P.gas_gamma - 1 ≠ 0 := by linarith
  have hs := Real.sq_sqrt h.soundSpeedSq_pos.le
  have hJR : jacMatrix C P U * R = R * Λ := by
    simp only [R, Λ, hl1, hl2, hl3, eigvecMatrix]
    exact jac_mul_eigvec_core C P.gas_gamma U.rho U.mom U.energy _ hr hg hg1 hs
  have hdet : R.det = 2 * Real.sqrt (soundSpeedSq P U) ^ 3 / (P.gas_gamma - 1) :=
    det_eigvec_core P.gas_gamma U.rho U.mom U.energy _ hr hg hg1 hs
  have hne : R.det ≠ 0 := by
    rw [hdet]; exact div_ne_zero (by positivity) hg1
  refine ⟨hJR, hdet, hne, ?_⟩
  have hu : IsUnit R.det := isUnit_iff_ne_zero.mpr hne
  calc jacMatrix C P U = jacMatrix C P U * R * R⁻¹ := by
        rw [Matrix.mul_assoc, Matrix.mul_nonsing_inv _ hu, Matrix.mul_one]
    _ = R * Λ * R⁻¹ := by rw [hJR]

end RLTLanyon.CompressibleEuler1D
