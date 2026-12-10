import compressible_euler_1d

/-!
# RLT-LANYON-001A — Objective 1: the specified flux Jacobian is the derivative of the flux

Upstream definitions are imported verbatim from `proofs/compressible_euler_1d.lean`
(lanyonai/CompressibleEuler @ a736aa5f). Nothing upstream is redefined.
-/

namespace RLTLanyon.CompressibleEuler1D

open compressible_euler_1d

/-- Conserved-variable space `(ρ, m, E)`. -/
abbrev E3 := ℝ × ℝ × ℝ

/-- Read a point of `E3` as an upstream `State`. -/
def toState (v : E3) : State := ⟨v.1, v.2.1, v.2.2⟩

/-- Read an upstream `State` as a point of `E3`. -/
def ofState (U : State) : E3 := (U.rho, U.mom, U.energy)

@[simp] lemma toState_ofState (U : State) : toState (ofState U) = U := rfl

/-- A row of the upstream Jacobian, read as a continuous linear functional on `E3`. -/
noncomputable def rowCLM (g : StateGradient) : E3 →L[ℝ] ℝ :=
  g.d_rho • ContinuousLinearMap.fst ℝ ℝ (ℝ × ℝ) +
  g.d_mom • ((ContinuousLinearMap.fst ℝ ℝ ℝ).comp (ContinuousLinearMap.snd ℝ ℝ (ℝ × ℝ))) +
  g.d_energy • ((ContinuousLinearMap.snd ℝ ℝ ℝ).comp (ContinuousLinearMap.snd ℝ ℝ (ℝ × ℝ)))

@[simp] lemma rowCLM_apply (g : StateGradient) (v : E3) :
    rowCLM g v = g.d_rho * v.1 + g.d_mom * v.2.1 + g.d_energy * v.2.2 := by
  simp [rowCLM]

/-- The upstream flux, as a function on `E3`. -/
noncomputable def fluxMap (C : Coordinates) (P : Parameters) (v : E3) : E3 :=
  let F := xFluxExprs C P (toState v)
  (F.flux_rho, F.flux_mom, F.flux_energy)

/-- The upstream Jacobian, as a continuous linear map `E3 →L[ℝ] E3`. -/
noncomputable def jacCLM (C : Coordinates) (P : Parameters) (U : State) : E3 →L[ℝ] E3 :=
  let J := xFluxJacobianExprs C P U
  (rowCLM J.flux_rho).prod ((rowCLM J.flux_mom).prod (rowCLM J.flux_energy))

section coords
variable (x : E3)
lemma hasFDerivAt_c1 : HasFDerivAt (fun v : E3 => v.1) (ContinuousLinearMap.fst ℝ ℝ (ℝ × ℝ)) x :=
  hasFDerivAt_fst
lemma hasFDerivAt_c2 : HasFDerivAt (fun v : E3 => v.2.1)
    ((ContinuousLinearMap.fst ℝ ℝ ℝ).comp (ContinuousLinearMap.snd ℝ ℝ (ℝ × ℝ))) x :=
  hasFDerivAt_snd.fst
lemma hasFDerivAt_c3 : HasFDerivAt (fun v : E3 => v.2.2)
    ((ContinuousLinearMap.snd ℝ ℝ ℝ).comp (ContinuousLinearMap.snd ℝ ℝ (ℝ × ℝ))) x :=
  hasFDerivAt_snd.snd
end coords

/-- Quotient rule for real-valued functions on `E3` (Mathlib v4.32.0 provides the
one-variable `HasDerivAt.div`; this is the Fréchet form, derived from `hasFDerivAt_inv`). -/
lemma hasFDerivAt_div {c d : E3 → ℝ} {c' d' : E3 →L[ℝ] ℝ} {x : E3}
    (hc : HasFDerivAt c c' x) (hd : HasFDerivAt d d' x) (hx : d x ≠ 0) :
    HasFDerivAt (fun y => c y / d y)
      ((d x)⁻¹ • c' + c x • ((ContinuousLinearMap.toSpanSingleton ℝ (-(d x ^ 2)⁻¹)).comp d')) x := by
  have hi : HasFDerivAt (fun y => (d y)⁻¹)
      ((ContinuousLinearMap.toSpanSingleton ℝ (-(d x ^ 2)⁻¹)).comp d') x :=
    (hasFDerivAt_inv hx).comp x hd
  simp only [div_eq_mul_inv]
  refine (hc.fun_mul hi).congr_fderiv ?_
  ext <;> simp <;> ring

/-- Row 1: `∂(flux_rho)/∂U` equals the upstream row `flux_rho` (no hypotheses needed). -/
theorem hasFDerivAt_flux_rho (C : Coordinates) (P : Parameters) (U : State) :
    HasFDerivAt (fun v : E3 => (xFluxExprs C P (toState v)).flux_rho)
      (rowCLM (xFluxJacobianExprs C P U).flux_rho) (ofState U) := by
  refine (hasFDerivAt_c2 (ofState U)).congr_fderiv ?_
  ext <;> simp [xFluxJacobianExprs] <;> norm_num

/-- Row 2: `∂(flux_mom)/∂U` equals the upstream row `flux_mom`, for `ρ ≠ 0`. -/
theorem hasFDerivAt_flux_mom (C : Coordinates) (P : Parameters) (U : State) (hρ : U.rho ≠ 0) :
    HasFDerivAt (fun v : E3 => (xFluxExprs C P (toState v)).flux_mom)
      (rowCLM (xFluxJacobianExprs C P U).flux_mom) (ofState U) := by
  have h1 := hasFDerivAt_c1 (ofState U)
  have h2 := hasFDerivAt_c2 (ofState U)
  have h3 := hasFDerivAt_c3 (ofState U)
  have hq := hasFDerivAt_div (h2.fun_mul h2) h1 hρ
  have := hq.fun_add ((hasFDerivAt_const (P.gas_gamma - 1) _).fun_mul
    (h3.fun_sub ((hasFDerivAt_const (1/2:ℝ) _).fun_mul hq)))
  refine this.congr_fderiv ?_
  ext <;> simp [xFluxJacobianExprs, ofState]
  all_goals (try field_simp); try ring

/-- Row 3: `∂(flux_energy)/∂U` equals the upstream row `flux_energy`, for `ρ ≠ 0`. -/
theorem hasFDerivAt_flux_energy (C : Coordinates) (P : Parameters) (U : State) (hρ : U.rho ≠ 0) :
    HasFDerivAt (fun v : E3 => (xFluxExprs C P (toState v)).flux_energy)
      (rowCLM (xFluxJacobianExprs C P U).flux_energy) (ofState U) := by
  have h1 := hasFDerivAt_c1 (ofState U)
  have h2 := hasFDerivAt_c2 (ofState U)
  have h3 := hasFDerivAt_c3 (ofState U)
  have hq := hasFDerivAt_div (h2.fun_mul h2) h1 hρ
  have hp := (hasFDerivAt_const (P.gas_gamma - 1) _).fun_mul
    (h3.fun_sub ((hasFDerivAt_const (1/2:ℝ) _).fun_mul hq))
  have hu := hasFDerivAt_div h2 h1 hρ
  have := (h3.fun_add hp).fun_mul hu
  refine this.congr_fderiv ?_
  ext <;> simp [xFluxJacobianExprs, ofState]
  all_goals (try field_simp); try ring

/-- **Objective 1.** For `ρ ≠ 0`, the upstream `xFluxJacobianExprs` is the Fréchet derivative
of the upstream flux `xFluxExprs`, viewed as a map `ℝ³ → ℝ³` in conserved variables. -/
theorem hasFDerivAt_fluxMap (C : Coordinates) (P : Parameters) (U : State) (hρ : U.rho ≠ 0) :
    HasFDerivAt (fluxMap C P) (jacCLM C P U) (ofState U) :=
  (hasFDerivAt_flux_rho C P U).prodMk
    ((hasFDerivAt_flux_mom C P U hρ).prodMk (hasFDerivAt_flux_energy C P U hρ))

/-- Corollary: Mathlib's `fderiv` of the upstream flux is the upstream Jacobian. -/
theorem fderiv_fluxMap (C : Coordinates) (P : Parameters) (U : State) (hρ : U.rho ≠ 0) :
    fderiv ℝ (fluxMap C P) (ofState U) = jacCLM C P U :=
  (hasFDerivAt_fluxMap C P U hρ).fderiv

end RLTLanyon.CompressibleEuler1D
