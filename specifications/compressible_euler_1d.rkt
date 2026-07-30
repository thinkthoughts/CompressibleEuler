
#lang racket

(define compressible-euler-1d
  (hash
   'name "compressible-euler-1d"
   'coordinates (list `x)
   'state (list `rho `mom `energy)
   'state-assumptions (list `(> rho 0.0) `(> energy 0.0))
   'parameters (list `gas_gamma)
   'parameters-assumptions (list `(> gas_gamma 1.0))
   'fluxes (let ([p `(* (- gas_gamma 1.0) (- energy (* 0.5 (/ (* mom mom) rho))))])
             (list
              (list `mom
                    `(+ (/ (* mom mom) rho) ,p)
                    `(* (+ energy ,p) (/ mom rho))))
             )
   'wavespeeds (let ([p `(* (- gas_gamma 1.0) (- energy (* 0.5 (/ (* mom mom) rho))))])
                 (list
                  (list `(- (/ mom rho) (sqrt (/ (* gas_gamma ,p) rho)))
                        `(/ mom rho)
                        `(+ (/ mom rho) (sqrt (/ (* gas_gamma ,p) rho)))))
                 )
   'diffusive-fluxes (list
                      (list 0.0 0.0 0.0))
   )
  )

(define lax-friedrichs-1d
  (hash
   'name "lax-friedrichs"
   'waves (list
           (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (/ (* mom_L mom_L) rho_L))))]
                 [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (/ (* mom_R mom_R) rho_R))))])
             (let ([flux_rho_L `mom_L]
                   [flux_rho_R `mom_R]
                   [flux_mom_L `(+ (/ (* mom_L mom_L) rho_L) ,p_L)]
                   [flux_mom_R `(+ (/ (* mom_R mom_R) rho_R) ,p_R)]
                   [flux_energy_L `(* (+ energy_L ,p_L) (/ mom_L rho_L))]
                   [flux_energy_R `(* (+ energy_R ,p_R) (/ mom_R rho_R))]
                   [amax `(max (max (abs (- (/ mom_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ mom_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                               (max (abs (- (/ mom_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ mom_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
               (list
                (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (- (- mom_R mom_L) (/ (- ,flux_mom_R ,flux_mom_L) ,amax)))
                      `(* 0.5 (- (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax))))
                (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (+ (- mom_R mom_L) (/ (- ,flux_mom_R ,flux_mom_L) ,amax)))
                      `(* 0.5 (+ (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax))))
                )
               )
             )
           )
   'speeds (list
            (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (/ (* mom_L mom_L) rho_L))))]
                  [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (/ (* mom_R mom_R) rho_R))))])
              (let ([amax `(max (max (abs (- (/ mom_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ mom_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                                (max (abs (- (/ mom_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ mom_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
                (list `(- ,amax) amax))))
   )
  )

(define minmod-1d
  (hash
   'name "minmod"
   'order 2
   'left-reconstruction (list
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_mom `(+ (max 0.0 (min (- mom mom_L) (- mom_R mom))) (min 0.0 (max (- mom mom_L) (- mom_R mom))))]
                               [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- mom (* 0.5 ,minmod_mom))
                                 `(- energy (* 0.5 ,minmod_energy)))))
   'right-reconstruction (list
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_mom `(+ (max 0.0 (min (- mom mom_L) (- mom_R mom))) (min 0.0 (max (- mom mom_L) (- mom_R mom))))]
                                [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ mom (* 0.5 ,minmod_mom))
                                  `(+ energy (* 0.5 ,minmod_energy)))))
   )
  )
            