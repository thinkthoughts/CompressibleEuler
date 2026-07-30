import Mathlib

set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option maxHeartbeats 1000000

namespace compressible_euler_1d

structure Coordinates where
  x : Real

structure State where
  rho : Real
  mom : Real
  energy : Real

structure Parameters where
  gas_gamma : Real

structure Flux where
  flux_rho : Real
  flux_mom : Real
  flux_energy : Real

structure Fluxes1D where
  xFlux : Flux

noncomputable def xFluxExprs (C : Coordinates) (P : Parameters) (U : State) : Flux :=
  let x := C.x
  let gas_gamma := P.gas_gamma
  let rho := U.rho
  let mom := U.mom
  let energy := U.energy
  {
    flux_rho := mom
    flux_mom := (((mom * mom) / rho) + ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) / rho)))))
    flux_energy := ((energy + ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) / rho))))) * (mom / rho))
  }

noncomputable def fluxes (C : Coordinates) (P : Parameters) (U : State) : Fluxes1D :=
  {
    xFlux := xFluxExprs C P U
  }

structure WaveSpeed where
  mu1 : Real
  mu2 : Real
  mu3 : Real

structure WaveSpeedEstimate1D where
  xWaveSpeed : WaveSpeed

noncomputable def xWaveSpeedExprs (C : Coordinates) (P : Parameters) (U : State) : WaveSpeed :=
  let x := C.x
  let gas_gamma := P.gas_gamma
  let rho := U.rho
  let mom := U.mom
  let energy := U.energy
  {
    mu1 := ((mom / rho) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) /
      rho))))) / rho)))
    mu2 := (mom / rho)
    mu3 := ((mom / rho) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) /
      rho))))) / rho)))
  }

noncomputable def wavespeeds (C : Coordinates) (P : Parameters) (U : State) : WaveSpeedEstimate1D :=
  {
    xWaveSpeed := xWaveSpeedExprs C P U
  }

structure StateGradient where
  d_rho : Real
  d_mom : Real
  d_energy : Real

structure FluxJacobian where
  flux_rho : StateGradient
  flux_mom : StateGradient
  flux_energy : StateGradient

structure FluxJacobians1D where
  xFluxJacobian : FluxJacobian

noncomputable def xFluxJacobianExprs (C : Coordinates) (P : Parameters) (U : State) : FluxJacobian :=
  let x := C.x
  let gas_gamma := P.gas_gamma
  let rho := U.rho
  let mom := U.mom
  let energy := U.energy
  {
    flux_rho :=
      {
        d_rho := 0.0
        d_mom := 1
        d_energy := 0.0
      }
    flux_mom :=
      {
        d_rho := (((-1 * (mom * mom)) / (rho * rho)) + ((gas_gamma - 1) * (-1 * ((1 / 2 : Real) * ((-1 * (mom * mom)) /
          (rho * rho))))))
        d_mom := (((rho * (mom + mom)) / (rho * rho)) + ((gas_gamma - 1) * (-1 * ((1 / 2 : Real) * ((rho * (mom + mom))
          / (rho * rho))))))
        d_energy := (gas_gamma - 1)
      }
    flux_energy :=
      {
        d_rho := ((((gas_gamma - 1) * (-1 * ((1 / 2 : Real) * ((-1 * (mom * mom)) / (rho * rho))))) * (mom / rho)) +
          ((energy + ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) / rho))))) * ((-1 * mom) / (rho *
          rho))))
        d_mom := ((((gas_gamma - 1) * (-1 * ((1 / 2 : Real) * ((rho * (mom + mom)) / (rho * rho))))) * (mom / rho)) +
          ((energy + ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) / rho))))) * (rho / (rho * rho))))
        d_energy := ((1 + (gas_gamma - 1)) * (mom / rho))
      }
  }

noncomputable def fluxJacobians (C : Coordinates) (P : Parameters) (U : State) : FluxJacobians1D :=
  {
    xFluxJacobian := xFluxJacobianExprs C P U
  }

structure FluxJacobianEigen where
  lambda1 : Real
  lambda2 : Real
  lambda3 : Real

structure FluxJacobianEigendecomposition1D where
  xFluxJacobianEigen : FluxJacobianEigen

noncomputable def xFluxJacobianEigenExprs (C : Coordinates) (P : Parameters) (U : State) : FluxJacobianEigen :=
  let x := C.x
  let gas_gamma := P.gas_gamma
  let rho := U.rho
  let mom := U.mom
  let energy := U.energy
  {
    lambda1 := ((mom / rho) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) /
      rho))))) / rho)))
    lambda2 := (mom / rho)
    lambda3 := ((mom / rho) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy - ((1 / 2 : Real) * ((mom * mom) /
      rho))))) / rho)))
  }

noncomputable def fluxJacobianEigenvalues (C : Coordinates) (P : Parameters) (U : State) : FluxJacobianEigendecomposition1D :=
  {
    xFluxJacobianEigen := xFluxJacobianEigenExprs C P U
  }

theorem xHyperbolicity (C : Coordinates) (P : Parameters) (U : State) :
    (∃ r1 : Real, r1 = (xFluxJacobianEigenExprs C P U).lambda1) ∧
    (∃ r2 : Real, r2 = (xFluxJacobianEigenExprs C P U).lambda2) ∧
    (∃ r3 : Real, r3 = (xFluxJacobianEigenExprs C P U).lambda3) := by
  constructor
  . refine ⟨(xFluxJacobianEigenExprs C P U).lambda1, rfl⟩
  constructor
  . refine ⟨(xFluxJacobianEigenExprs C P U).lambda2, rfl⟩
  . refine ⟨(xFluxJacobianEigenExprs C P U).lambda3, rfl⟩

theorem xWaveStability (C : Coordinates) (P : Parameters) (U : State) :
    ((abs (xWaveSpeedExprs C P U).mu1) ≥ (abs (xFluxJacobianEigenExprs C P U).lambda1)) ∧
    ((abs (xWaveSpeedExprs C P U).mu2) ≥ (abs (xFluxJacobianEigenExprs C P U).lambda2)) ∧
    ((abs (xWaveSpeedExprs C P U).mu3) ≥ (abs (xFluxJacobianEigenExprs C P U).lambda3)) := by
  constructor
  . simp [xWaveSpeedExprs, xFluxJacobianEigenExprs]
  constructor
  . simp [xWaveSpeedExprs, xFluxJacobianEigenExprs]
  . simp [xWaveSpeedExprs, xFluxJacobianEigenExprs]

structure SpatialGradient where
  rho_x : Real
  mom_x : Real
  energy_x : Real

structure DiffusiveFlux where
  diffusive_flux_rho : Real
  diffusive_flux_mom : Real
  diffusive_flux_energy : Real

structure DiffusiveFluxes1D where
  xDiffusiveFlux : DiffusiveFlux

noncomputable def xDiffusiveFluxExprs (C : Coordinates) (P : Parameters) (U : State) (DU : SpatialGradient) : DiffusiveFlux :=
  let x := C.x
  let gas_gamma := P.gas_gamma
  let rho := U.rho
  let mom := U.mom
  let energy := U.energy
  let rho_x := DU.rho_x
  let mom_x := DU.mom_x
  let energy_x := DU.energy_x
  {
    diffusive_flux_rho := 0.0
    diffusive_flux_mom := 0.0
    diffusive_flux_energy := 0.0
  }

noncomputable def diffusiveFluxes (C : Coordinates) (P : Parameters) (U : State) (DU : SpatialGradient) : DiffusiveFluxes1D :=
  {
    xDiffusiveFlux := xDiffusiveFluxExprs C P U DU
  }

theorem xDiffusiveFluxConsistency (C : Coordinates) (U : State) (P : Parameters) :
    let DU : SpatialGradient :=
      {
        rho_x := 0
        mom_x := 0
        energy_x := 0
      }
    ((xDiffusiveFluxExprs C P U DU).diffusive_flux_rho) = 0 ∧
    ((xDiffusiveFluxExprs C P U DU).diffusive_flux_mom) = 0 ∧
    ((xDiffusiveFluxExprs C P U DU).diffusive_flux_energy) = 0 := by
  constructor
  . simp only [xDiffusiveFluxExprs]
    norm_num
  constructor
  . simp only [xDiffusiveFluxExprs]
    norm_num
  . simp only [xDiffusiveFluxExprs]
    norm_num

end compressible_euler_1d

namespace compressible_euler_1d_lax_friedrichs

open compressible_euler_1d

structure Wave where
  wave_rho : Real
  wave_mom : Real
  wave_energy : Real

structure WaveFamily where
  wave1 : Wave
  wave2 : Wave

structure Waves1D where
  xWaveFamily : WaveFamily

noncomputable def xWaveFamilyExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : WaveFamily :=
  let x_L := CL.x
  let x_R := CR.x
  let rho_L := UL.rho
  let rho_R := UR.rho
  let mom_L := UL.mom
  let mom_R := UR.mom
  let energy_L := UL.energy
  let energy_R := UR.energy
  let gas_gamma := P.gas_gamma
  {
    wave1 :=
      {
        wave_rho := ((1 / 2 : Real) * ((rho_R - rho_L) - ((mom_R - mom_L) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt
          ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs
          ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L)
          / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
        wave_mom := ((1 / 2 : Real) * ((mom_R - mom_L) - (((((mom_R * mom_R) / rho_R) + ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) - (((mom_L * mom_L) / rho_L) + ((gas_gamma - 1) * (energy_L -
          ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L)))))) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L /
          rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) /
          rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
        wave_energy := ((1 / 2 : Real) * ((energy_R - energy_L) - ((((energy_R + ((gas_gamma - 1) * (energy_R - ((1 / 2
          : Real) * ((mom_R * mom_R) / rho_R))))) * (mom_R / rho_R)) - ((energy_L + ((gas_gamma - 1) * (energy_L - ((1 /
          2 : Real) * ((mom_L * mom_L) / rho_L))))) * (mom_L / rho_L))) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt
          ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs
          ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L)
          / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
      }
    wave2 :=
      {
        wave_rho := ((1 / 2 : Real) * ((rho_R - rho_L) + ((mom_R - mom_L) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt
          ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs
          ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L)
          / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
        wave_mom := ((1 / 2 : Real) * ((mom_R - mom_L) + (((((mom_R * mom_R) / rho_R) + ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) - (((mom_L * mom_L) / rho_L) + ((gas_gamma - 1) * (energy_L -
          ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L)))))) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L /
          rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) /
          rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
        wave_energy := ((1 / 2 : Real) * ((energy_R - energy_L) + ((((energy_R + ((gas_gamma - 1) * (energy_R - ((1 / 2
          : Real) * ((mom_R * mom_R) / rho_R))))) * (mom_R / rho_R)) - ((energy_L + ((gas_gamma - 1) * (energy_L - ((1 /
          2 : Real) * ((mom_L * mom_L) / rho_L))))) * (mom_L / rho_L))) / (max (max (abs ((mom_L / rho_L) - (Real.sqrt
          ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs
          ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L)
          / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R -
          ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma *
          ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))))))))
      }
  }

noncomputable def waves (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Waves1D :=
  {
    xWaveFamily := xWaveFamilyExprs CL CR UL UR P
  }

theorem xWaveConsistency (C : Coordinates) (U : State) (P : Parameters) :
    ((xWaveFamilyExprs C C U U P).wave1.wave_rho) = 0.0 ∧
    ((xWaveFamilyExprs C C U U P).wave2.wave_rho) = 0.0 ∧
    ((xWaveFamilyExprs C C U U P).wave1.wave_mom) = 0.0 ∧
    ((xWaveFamilyExprs C C U U P).wave2.wave_mom) = 0.0 ∧
    ((xWaveFamilyExprs C C U U P).wave1.wave_energy) = 0.0 ∧
    ((xWaveFamilyExprs C C U U P).wave2.wave_energy) = 0.0 := by
  constructor
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp
  . simp [xWaveFamilyExprs]
    ring_nf
    field_simp

structure StateJump where
  jump_rho : Real
  jump_mom : Real
  jump_energy : Real

structure StateJumps1D where
  xStateJump : StateJump

noncomputable def xStateJumpExprs (UL : State) (UR : State) : StateJump :=
  let rho_L := UL.rho
  let rho_R := UR.rho
  let mom_L := UL.mom
  let mom_R := UR.mom
  let energy_L := UL.energy
  let energy_R := UR.energy
  {
    jump_rho := rho_R - rho_L
    jump_mom := mom_R - mom_L
    jump_energy := energy_R - energy_L
  }

noncomputable def stateJumps (UL : State) (UR : State) : StateJumps1D :=
  {
    xStateJump := xStateJumpExprs UL UR
  }

structure WaveSum where
  wave_sum_rho : Real
  wave_sum_mom : Real
  wave_sum_energy : Real

structure WaveSums1D where
  xWaveSum : WaveSum

noncomputable def xWaveSumExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : WaveSum :=
  {
    wave_sum_rho := (xWaveFamilyExprs CL CR UL UR P).wave1.wave_rho + (xWaveFamilyExprs CL CR UL UR P).wave2.wave_rho
    wave_sum_mom := (xWaveFamilyExprs CL CR UL UR P).wave1.wave_mom + (xWaveFamilyExprs CL CR UL UR P).wave2.wave_mom
    wave_sum_energy := (xWaveFamilyExprs CL CR UL UR P).wave1.wave_energy + (xWaveFamilyExprs CL CR UL UR P).wave2.wave_energy
  }

noncomputable def waveSums (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : WaveSums1D :=
  {
    xWaveSum := xWaveSumExprs CL CR UL UR P
  }

theorem xWaveJumpCondition (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) :
    ((xStateJumpExprs UL UR).jump_rho = (xWaveSumExprs CL CR UL UR P).wave_sum_rho) ∧
    ((xStateJumpExprs UL UR).jump_mom = (xWaveSumExprs CL CR UL UR P).wave_sum_mom) ∧
    ((xStateJumpExprs UL UR).jump_energy = (xWaveSumExprs CL CR UL UR P).wave_sum_energy) := by
  constructor
  . simp [xStateJumpExprs, xWaveSumExprs, xWaveFamilyExprs]
    ring_nf
  constructor
  . simp [xStateJumpExprs, xWaveSumExprs, xWaveFamilyExprs]
    ring_nf
  . simp [xStateJumpExprs, xWaveSumExprs, xWaveFamilyExprs]
    ring_nf

structure SpeedFamily where
  speed1 : Real
  speed2 : Real

structure Speeds1D where
  xSpeedFamily : SpeedFamily

noncomputable def xSpeedFamilyExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : SpeedFamily :=
  let x_L := CL.x
  let x_R := CR.x
  let rho_L := UL.rho
  let rho_R := UR.rho
  let mom_L := UL.mom
  let mom_R := UR.mom
  let energy_L := UL.energy
  let energy_R := UR.energy
  let gas_gamma := P.gas_gamma
  {
    speed1 := -((max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 :
      Real) * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma -
      1) * (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) -
      (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) /
      rho_R)))) (abs ((mom_R / rho_R) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) *
      ((mom_R * mom_R) / rho_R))))) / rho_R)))))))
    speed2 := (max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real)
      * ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) *
      (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt
      ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs
      ((mom_R / rho_R) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) /
      rho_R))))) / rho_R))))))
  }

noncomputable def speeds (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Speeds1D :=
  {
    xSpeedFamily := xSpeedFamilyExprs CL CR UL UR P
  }

structure Fluctuation where
  fluctuation_rho : Real
  fluctuation_mom : Real
  fluctuation_energy : Real

structure Fluctuations1D where
  xFluctuation : Fluctuation

noncomputable def xLeftFluctuationExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Fluctuation :=
  {
    fluctuation_rho := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_rho * (min (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_rho * (min (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))

    fluctuation_mom := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_mom * (min (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_mom * (min (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))

    fluctuation_energy := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_energy * (min (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_energy * (min (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))
  }

noncomputable def xRightFluctuationExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Fluctuation :=
  {
    fluctuation_rho := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_rho * (max (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_rho * (max (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))

    fluctuation_mom := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_mom * (max (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_mom * (max (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))

    fluctuation_energy := 
      ((xWaveFamilyExprs CL CR UL UR P).wave1.wave_energy * (max (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0)) + 
      ((xWaveFamilyExprs CL CR UL UR P).wave2.wave_energy * (max (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0))
  }

noncomputable def leftFluctuations (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Fluctuations1D :=
  {
    xFluctuation := xLeftFluctuationExprs CL CR UL UR P
  }

noncomputable def rightFluctuations (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : Fluctuations1D :=
  {
    xFluctuation := xRightFluctuationExprs CL CR UL UR P
  }

theorem xLeftFluctuationsConsistent (C : Coordinates) (U : State) (P : Parameters) :
    ((xLeftFluctuationExprs C C U U P).fluctuation_rho) = 0.0 ∧
    ((xLeftFluctuationExprs C C U U P).fluctuation_mom) = 0.0 ∧
    ((xLeftFluctuationExprs C C U U P).fluctuation_energy) = 0.0 := by
  constructor
  . simp [xLeftFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xLeftFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp
  . simp [xLeftFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp

theorem xRightFluctuationsConsistent (C : Coordinates) (U : State) (P : Parameters) :
    ((xRightFluctuationExprs C C U U P).fluctuation_rho) = 0.0 ∧
    ((xRightFluctuationExprs C C U U P).fluctuation_mom) = 0.0 ∧
    ((xRightFluctuationExprs C C U U P).fluctuation_energy) = 0.0 := by
  constructor
  . simp [xRightFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp
  constructor
  . simp [xRightFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp
  . simp [xRightFluctuationExprs, xWaveFamilyExprs, xSpeedFamilyExprs]
    ring_nf
    field_simp

structure FluxJump where
  flux_jump_rho : Real
  flux_jump_mom : Real
  flux_jump_energy : Real

structure FluxJumps1D where
  xFluxJump : FluxJump

noncomputable def xFluxJumpExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : FluxJump :=
  {
    flux_jump_rho := (xFluxExprs CR P UR).flux_rho - (xFluxExprs CL P UL).flux_rho
    flux_jump_mom := (xFluxExprs CR P UR).flux_mom - (xFluxExprs CL P UL).flux_mom
    flux_jump_energy := (xFluxExprs CR P UR).flux_energy - (xFluxExprs CL P UL).flux_energy
  }

noncomputable def fluxJumps (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters): FluxJumps1D :=
  {
    xFluxJump := xFluxJumpExprs CL CR UL UR P
  }

structure FluctuationSum where
  fluctuation_sum_rho : Real
  fluctuation_sum_mom : Real
  fluctuation_sum_energy : Real

structure FluctuationSums1D where
  xFluctuationSum : FluctuationSum

noncomputable def xFluctuationSumExprs (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : FluctuationSum :=
  {
    fluctuation_sum_rho := (xLeftFluctuationExprs CL CR UL UR P).fluctuation_rho + (xRightFluctuationExprs CL CR UL UR P).fluctuation_rho
    fluctuation_sum_mom := (xLeftFluctuationExprs CL CR UL UR P).fluctuation_mom + (xRightFluctuationExprs CL CR UL UR P).fluctuation_mom
    fluctuation_sum_energy := (xLeftFluctuationExprs CL CR UL UR P).fluctuation_energy + (xRightFluctuationExprs CL CR UL UR P).fluctuation_energy
  }

noncomputable def fluctuationSums (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters) : FluctuationSums1D :=
  {
    xFluctuationSum := xFluctuationSumExprs CL CR UL UR P
  }

theorem xFluxConservative (CL : Coordinates) (CR : Coordinates)
    (UL : State) (UR : State) (P : Parameters)
    (Speed1Nondegenerate : (
      let x_L := CL.x
      let x_R := CR.x
      let rho_L := UL.rho
      let rho_R := UR.rho
      let mom_L := UL.mom
      let mom_R := UR.mom
      let energy_L := UL.energy
      let energy_R := UR.energy
      let gas_gamma := P.gas_gamma
      (-((max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) *
        ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) *
        (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt
        ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs
        ((mom_R / rho_R) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) /
        rho_R))))) / rho_R))))))) ≠ 0)))
    (Speed2Nondegenerate : (
      let x_L := CL.x
      let x_R := CR.x
      let rho_L := UL.rho
      let rho_R := UR.rho
      let mom_L := UL.mom
      let mom_R := UR.mom
      let energy_L := UL.energy
      let energy_R := UR.energy
      let gas_gamma := P.gas_gamma
      ((max (max (abs ((mom_L / rho_L) - (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_L - ((1 / 2 : Real) *
        ((mom_L * mom_L) / rho_L))))) / rho_L)))) (abs ((mom_L / rho_L) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) *
        (energy_L - ((1 / 2 : Real) * ((mom_L * mom_L) / rho_L))))) / rho_L))))) (max (abs ((mom_R / rho_R) - (Real.sqrt
        ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) / rho_R))))) / rho_R)))) (abs
        ((mom_R / rho_R) + (Real.sqrt ((gas_gamma * ((gas_gamma - 1) * (energy_R - ((1 / 2 : Real) * ((mom_R * mom_R) /
        rho_R))))) / rho_R)))))) ≠ 0))) : 
    ((xFluxJumpExprs CL CR UL UR P).flux_jump_rho = (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_rho) ∧
    ((xFluxJumpExprs CL CR UL UR P).flux_jump_mom = (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_mom) ∧
    ((xFluxJumpExprs CL CR UL UR P).flux_jump_energy = (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_energy) := by
  let maxSpeed := (xSpeedFamilyExprs CL CR UL UR P).speed2
  let flux_jump_rho := (xFluxJumpExprs CL CR UL UR P).flux_jump_rho
  let flux_jump_mom := (xFluxJumpExprs CL CR UL UR P).flux_jump_mom
  let flux_jump_energy := (xFluxJumpExprs CL CR UL UR P).flux_jump_energy
  have speedNondegenerate : maxSpeed ≠ 0 := by
    simpa [maxSpeed, xSpeedFamilyExprs] using Speed2Nondegenerate
  have speedNonNegative : 0 ≤ maxSpeed := by
    dsimp [maxSpeed, xSpeedFamilyExprs]
    exact le_trans (le_trans (abs_nonneg _) (le_max_left _ _)) (le_max_left _ _)
  have speed1Negative : (xSpeedFamilyExprs CL CR UL UR P).speed1 = -maxSpeed := by
    rfl
  have speed2Positive : (xSpeedFamilyExprs CL CR UL UR P).speed2 = maxSpeed := by
    rfl
  have minSpeed1 : min (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0 = -maxSpeed := by
    rw [speed1Negative, show (0.0 : Real) = 0 by norm_num]
    exact min_eq_left (neg_nonpos.mpr speedNonNegative)
  have maxSpeed1 : max (xSpeedFamilyExprs CL CR UL UR P).speed1 0.0 = 0 := by
    rw [speed1Negative, show (0.0 : Real) = 0 by norm_num]
    exact max_eq_right (neg_nonpos.mpr speedNonNegative)
  have minSpeed2 : min (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0 = 0 := by
    rw [speed2Positive, show (0.0 : Real) = 0 by norm_num]
    exact min_eq_right speedNonNegative
  have maxSpeed2 : max (xSpeedFamilyExprs CL CR UL UR P).speed2 0.0 = maxSpeed := by
    rw [speed2Positive, show (0.0 : Real) = 0 by norm_num]
    exact max_eq_left speedNonNegative
  have laxFriedrichsIdentity (jump flux : Real) :
      flux = (1 / 2 : Real) * (jump - flux / maxSpeed) * (-maxSpeed) +
        (1 / 2 : Real) * (jump + flux / maxSpeed) * maxSpeed := by
    field_simp [speedNondegenerate]
    ring
  have wave1_rho : (xWaveFamilyExprs CL CR UL UR P).wave1.wave_rho =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_rho - flux_jump_rho / maxSpeed) := by
    rfl
  have wave2_rho : (xWaveFamilyExprs CL CR UL UR P).wave2.wave_rho =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_rho + flux_jump_rho / maxSpeed) := by
    rfl
  have wave1_mom : (xWaveFamilyExprs CL CR UL UR P).wave1.wave_mom =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_mom - flux_jump_mom / maxSpeed) := by
    rfl
  have wave2_mom : (xWaveFamilyExprs CL CR UL UR P).wave2.wave_mom =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_mom + flux_jump_mom / maxSpeed) := by
    rfl
  have wave1_energy : (xWaveFamilyExprs CL CR UL UR P).wave1.wave_energy =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_energy - flux_jump_energy / maxSpeed) := by
    rfl
  have wave2_energy : (xWaveFamilyExprs CL CR UL UR P).wave2.wave_energy =
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_energy + flux_jump_energy / maxSpeed) := by
    rfl
  have sum_rho : (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_rho =
      (xWaveFamilyExprs CL CR UL UR P).wave1.wave_rho * (-maxSpeed) +
        (xWaveFamilyExprs CL CR UL UR P).wave2.wave_rho * maxSpeed := by
    simp [xFluctuationSumExprs, xLeftFluctuationExprs, xRightFluctuationExprs,
      minSpeed1, maxSpeed1, minSpeed2, maxSpeed2]
  have sum_mom : (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_mom =
      (xWaveFamilyExprs CL CR UL UR P).wave1.wave_mom * (-maxSpeed) +
        (xWaveFamilyExprs CL CR UL UR P).wave2.wave_mom * maxSpeed := by
    simp [xFluctuationSumExprs, xLeftFluctuationExprs, xRightFluctuationExprs,
      minSpeed1, maxSpeed1, minSpeed2, maxSpeed2]
  have sum_energy : (xFluctuationSumExprs CL CR UL UR P).fluctuation_sum_energy =
      (xWaveFamilyExprs CL CR UL UR P).wave1.wave_energy * (-maxSpeed) +
        (xWaveFamilyExprs CL CR UL UR P).wave2.wave_energy * maxSpeed := by
    simp [xFluctuationSumExprs, xLeftFluctuationExprs, xRightFluctuationExprs,
      minSpeed1, maxSpeed1, minSpeed2, maxSpeed2]
  constructor
  . rw [sum_rho, wave1_rho, wave2_rho]
    change flux_jump_rho = (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_rho - flux_jump_rho / maxSpeed) * (-maxSpeed) +
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_rho + flux_jump_rho / maxSpeed) * maxSpeed
    exact laxFriedrichsIdentity (xStateJumpExprs UL UR).jump_rho flux_jump_rho
  constructor
  . rw [sum_mom, wave1_mom, wave2_mom]
    change flux_jump_mom = (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_mom - flux_jump_mom / maxSpeed) * (-maxSpeed) +
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_mom + flux_jump_mom / maxSpeed) * maxSpeed
    exact laxFriedrichsIdentity (xStateJumpExprs UL UR).jump_mom flux_jump_mom
  . rw [sum_energy, wave1_energy, wave2_energy]
    change flux_jump_energy = (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_energy - flux_jump_energy / maxSpeed) * (-maxSpeed) +
      (1 / 2 : Real) * ((xStateJumpExprs UL UR).jump_energy + flux_jump_energy / maxSpeed) * maxSpeed
    exact laxFriedrichsIdentity (xStateJumpExprs UL UR).jump_energy flux_jump_energy

end compressible_euler_1d_lax_friedrichs

namespace compressible_euler_1d_minmod

open compressible_euler_1d

structure Reconstruction where
  reconstruction_rho : Real
  reconstruction_mom : Real
  reconstruction_energy : Real

structure Reconstruction1D where
  xReconstruction : Reconstruction

noncomputable def xLeftReconstructionExprs (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (UL : State) (U : State) (UR : State) (P : Parameters) : Reconstruction :=
  let x_L := CL.x
  let x := C.x
  let x_R := CR.x
  let rho_L := UL.rho
  let rho := U.rho
  let rho_R := UR.rho
  let mom_L := UL.mom
  let mom := U.mom
  let mom_R := UR.mom
  let energy_L := UL.energy
  let energy := U.energy
  let energy_R := UR.energy
  let gas_gamma := P.gas_gamma
  {
    reconstruction_rho := (rho - ((1 / 2 : Real) * ((max 0.0 (min (rho - rho_L) (rho_R - rho))) + (min 0.0 (max (rho -
      rho_L) (rho_R - rho))))))
    reconstruction_mom := (mom - ((1 / 2 : Real) * ((max 0.0 (min (mom - mom_L) (mom_R - mom))) + (min 0.0 (max (mom -
      mom_L) (mom_R - mom))))))
    reconstruction_energy := (energy - ((1 / 2 : Real) * ((max 0.0 (min (energy - energy_L) (energy_R - energy))) + (min
      0.0 (max (energy - energy_L) (energy_R - energy))))))
  }

noncomputable def xRightReconstructionExprs (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (UL : State) (U : State) (UR : State) (P : Parameters) : Reconstruction :=
  let x_L := CL.x
  let x := C.x
  let x_R := CR.x
  let rho_L := UL.rho
  let rho := U.rho
  let rho_R := UR.rho
  let mom_L := UL.mom
  let mom := U.mom
  let mom_R := UR.mom
  let energy_L := UL.energy
  let energy := U.energy
  let energy_R := UR.energy
  let gas_gamma := P.gas_gamma
  {
    reconstruction_rho := (rho + ((1 / 2 : Real) * ((max 0.0 (min (rho - rho_L) (rho_R - rho))) + (min 0.0 (max (rho -
      rho_L) (rho_R - rho))))))
    reconstruction_mom := (mom + ((1 / 2 : Real) * ((max 0.0 (min (mom - mom_L) (mom_R - mom))) + (min 0.0 (max (mom -
      mom_L) (mom_R - mom))))))
    reconstruction_energy := (energy + ((1 / 2 : Real) * ((max 0.0 (min (energy - energy_L) (energy_R - energy))) + (min
      0.0 (max (energy - energy_L) (energy_R - energy))))))
  }

noncomputable def leftReconstruction (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (UL : State) (U : State) (UR : State) (P : Parameters) : Reconstruction1D :=
  {
    xReconstruction := xLeftReconstructionExprs CL C CR UL U UR P
  }

noncomputable def rightReconstruction (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (UL : State) (U : State) (UR : State) (P : Parameters) : Reconstruction1D :=
  {
    xReconstruction := xRightReconstructionExprs CL C CR UL U UR P
  }

theorem xLeftReconstructionConsistent (C : Coordinates) (U : State) (P : Parameters) :
    ((xLeftReconstructionExprs C C C U U U P).reconstruction_rho) = U.rho ∧
    ((xLeftReconstructionExprs C C C U U U P).reconstruction_mom) = U.mom ∧
    ((xLeftReconstructionExprs C C C U U U P).reconstruction_energy) = U.energy := by
  constructor
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp
  constructor
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp

theorem xRightReconstructionConsistent (C : Coordinates) (U : State) (P : Parameters) :
    ((xRightReconstructionExprs C C C U U U P).reconstruction_rho) = U.rho ∧
    ((xRightReconstructionExprs C C C U U U P).reconstruction_mom) = U.mom ∧
    ((xRightReconstructionExprs C C C U U U P).reconstruction_energy) = U.energy := by
  constructor
  . simp [xRightReconstructionExprs]
    ring_nf
    simp
  constructor
  . simp [xRightReconstructionExprs]
    ring_nf
    simp
  . simp [xRightReconstructionExprs]
    ring_nf
    simp

theorem xLeftReconstructionLinearityPreservation (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (U : State) (P : Parameters) (D : Real) :
    let UL : State :=
      {
        rho := U.rho - D
        mom := U.mom - D
        energy := U.energy - D
      }
    let UR : State :=
      {
        rho := U.rho + D
        mom := U.mom + D
        energy := U.energy + D
      }
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_rho) = U.rho - ((1 / 2 : Real) * D) ∧
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_mom) = U.mom - ((1 / 2 : Real) * D) ∧
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_energy) = U.energy - ((1 / 2 : Real) * D) := by
  constructor
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp
  constructor
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp
  . simp [xLeftReconstructionExprs]
    ring_nf
    simp

theorem xRightReconstructionLinearityPreservation (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (U : State) (P : Parameters) (D : Real) :
    let UL : State :=
      {
        rho := U.rho - D
        mom := U.mom - D
        energy := U.energy - D
      }
    let UR : State :=
      {
        rho := U.rho + D
        mom := U.mom + D
        energy := U.energy + D
      }
    ((xRightReconstructionExprs CL C CR UL U UR P).reconstruction_rho) = U.rho + ((1 / 2 : Real) * D) ∧
    ((xRightReconstructionExprs CL C CR UL U UR P).reconstruction_mom) = U.mom + ((1 / 2 : Real) * D) ∧
    ((xRightReconstructionExprs CL C CR UL U UR P).reconstruction_energy) = U.energy + ((1 / 2 : Real) * D) := by
  constructor
  . simp [xRightReconstructionExprs]
    ring_nf
    simp
  constructor
  . simp [xRightReconstructionExprs]
    ring_nf
    simp
  . simp [xRightReconstructionExprs]
    ring_nf
    simp

theorem xReconstructionSymmetric (CL : Coordinates) (C : Coordinates) (CR : Coordinates)
    (UL : State) (U : State) (UR : State) (P : Parameters) :
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_rho) = ((xRightReconstructionExprs CR C CL UR U UL P).reconstruction_rho) ∧
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_mom) = ((xRightReconstructionExprs CR C CL UR U UL P).reconstruction_mom) ∧
    ((xLeftReconstructionExprs CL C CR UL U UR P).reconstruction_energy) = ((xRightReconstructionExprs CR C CL UR U UL P).reconstruction_energy) := by
  constructor
  . simp [xLeftReconstructionExprs, xRightReconstructionExprs]
    ring_nf
    field_simp
    simp only [min_def, max_def]
    split_ifs <;> linarith
  constructor
  . simp [xLeftReconstructionExprs, xRightReconstructionExprs]
    ring_nf
    field_simp
    simp only [min_def, max_def]
    split_ifs <;> linarith
  . simp [xLeftReconstructionExprs, xRightReconstructionExprs]
    ring_nf
    field_simp
    simp only [min_def, max_def]
    split_ifs <;> linarith

end compressible_euler_1d_minmod
                