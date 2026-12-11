import RLTHyperbolicity.IsothermalEuler1D
import RLTDirectional.Generic

/-!
# RLT-LANYON-001E — isothermal Euler 1D at `ρ = 0` (the 001D derivative hypothesis)

The published momentum flux `m (m / ρ) + ρ vt²` is a rational function on `ρ ≠ 0`. Lean's totalised
`x / 0 = 0` extends it to `ρ = 0`; this file shows that extension is discontinuous at **every** state
with `ρ = 0`, so `ρ ≠ 0` cannot be dropped from `RLTHyperbolicity.isothermal_euler_1d.x_hasFDerivAt`.
-/

set_option linter.unusedSimpArgs false

namespace RLTDirectional.isothermal_euler_1d

open _root_.isothermal_euler_1d RLTDirectional RLTHyperbolicity.isothermal_euler_1d

theorem x_not_differentiableAt_rho_zero (C : Coordinates) (P : Parameters) (U : State) (h0 : U.rho = 0) :
    ¬ DifferentiableAt ℝ (xFluxMap C P) (ofState U) := by
  intro hd
  have hc : ContinuousAt (fun v => xFluxMap C P v 1) (ofState U) :=
    (continuous_apply 1).continuousAt.comp hd.continuousAt
  have hcont : ∀ g : ℝ → State, (∀ i, Continuous fun t => ofState (g t) i) →
      ContinuousAt (fun t => ofState (g t)) 0 :=
    fun g hg => (continuous_pi hg).continuousAt
  by_cases ha : U.mom = 0
  · -- along (t², t): the component is 1 + vt² t⁴ → 1, but its value at ρ = 0 is 0
    refine not_continuousAt_of_curve _ (fun t => ofState ⟨t ^ 2, t⟩) _ (fun t => 1 + t ^ 2 * (P.vt * P.vt))
      (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> try fun_prop)
      (by funext i; fin_cases i <;> simp [ofState, h0, ha]) (by fun_prop)
      (by simp [xFluxMap, xFluxExprs, h0, ha]) (fun t ht => ?_) hc
    have := ht.ne'; simp [xFluxMap, xFluxExprs]; field_simp
  · -- along (t, m): the component times t is m² + vt² t² → m² ≠ 0
    refine not_continuousAt_of_curve_mul _ (fun t => ofState ⟨t, U.mom⟩) _ (fun t => t)
      (fun t => U.mom * U.mom + t ^ 2 * (P.vt * P.vt))
      (hcont _ fun i => by fin_cases i <;> simp [ofState] <;> try fun_prop)
      (by funext i; fin_cases i <;> simp [ofState, h0]) continuousAt_id rfl (by fun_prop)
      (by simpa using ha) (fun t ht => ?_) hc
    have := ht.ne'; simp [xFluxMap, xFluxExprs]; field_simp

end RLTDirectional.isothermal_euler_1d
