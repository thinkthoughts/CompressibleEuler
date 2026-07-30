
#lang racket

(define compressible-euler-3d
  (hash
   'name "compressible-euler-3d"
   'coordinates (list `x `y `z)
   'state (list `rho `momx `momy `momz `energy)
   'state-assumptions (list `(> rho 0.0) `(> energy 0.0))
   'parameters (list `gas_gamma)
   'parameters-assumptions (list `(> gas_gamma 1.0))
   'fluxes (let ([p `(* (- gas_gamma 1.0) (- energy (* 0.5 (+ (/ (* momx momx) rho) (/ (* momy momy) rho) (/ (* momz momz) rho)))))])
             (list
              (list `momx
                    `(+ (/ (* momx momx) rho) ,p)
                    `(/ (* momx momy) rho)
                    `(/ (* momx momz) rho)
                    `(* (+ energy ,p) (/ momx rho)))
              (list `momy
                    `(/ (* momy momx) rho)
                    `(+ (/ (* momy momy) rho) ,p)
                    `(/ (* momy momz) rho)
                    `(* (+ energy ,p) (/ momy rho)))
              (list `momz
                    `(/ (* momz momx) rho)
                    `(/ (* momz momy) rho)
                    `(+ (/ (* momz momz) rho) ,p)
                    `(* (+ energy ,p) (/ momz rho))))
             )
   'wavespeeds (let ([p `(* (- gas_gamma 1.0) (- energy (* 0.5 (+ (/ (* momx momx) rho) (/ (* momy momy) rho) (/ (* momz momz) rho)))))])
                 (list
                  (list `(- (/ momx rho) (sqrt (/ (* gas_gamma ,p) rho)))
                        `(/ momx rho)
                        `(/ momx rho)
                        `(/ momx rho)
                        `(+ (/ momx rho) (sqrt (/ (* gas_gamma ,p) rho))))
                  (list `(- (/ momy rho) (sqrt (/ (* gas_gamma ,p) rho)))
                        `(/ momy rho)
                        `(/ momy rho)
                        `(/ momy rho)
                        `(+ (/ momy rho) (sqrt (/ (* gas_gamma ,p) rho))))
                  (list `(- (/ momz rho) (sqrt (/ (* gas_gamma ,p) rho)))
                        `(/ momz rho)
                        `(/ momz rho)
                        `(/ momz rho)
                        `(+ (/ momz rho) (sqrt (/ (* gas_gamma ,p) rho)))))
                 )
   'diffusive-fluxes (list
                      (list 0.0 0.0 0.0 0.0 0.0)
                      (list 0.0 0.0 0.0 0.0 0.0)
                      (list 0.0 0.0 0.0 0.0 0.0))
   )
  )

(define lax-friedrichs-3d
  (hash
   'name "lax-friedrichs"
   'waves (list
           (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                 [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
             (let ([flux_rho_L `momx_L]
                   [flux_rho_R `momx_R]
                   [flux_momx_L `(+ (/ (* momx_L momx_L) rho_L) ,p_L)]
                   [flux_momx_R `(+ (/ (* momx_R momx_R) rho_R) ,p_R)]
                   [flux_momy_L `(/ (* momx_L momy_L) rho_L)]
                   [flux_momy_R `(/ (* momx_R momy_R) rho_R)]
                   [flux_momz_L `(/ (* momx_L momz_L) rho_L)]
                   [flux_momz_R `(/ (* momx_R momz_R) rho_R)]
                   [flux_energy_L `(* (+ energy_L ,p_L) (/ momx_L rho_L))]
                   [flux_energy_R `(* (+ energy_R ,p_R) (/ momx_R rho_R))]
                   [amax `(max (max (abs (- (/ momx_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momx_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                               (max (abs (- (/ momx_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momx_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
               (list
                (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (- (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax))))
                (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (+ (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax)))))
               )
             )
           (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                 [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
             (let ([flux_rho_L `momy_L]
                   [flux_rho_R `momy_R]
                   [flux_momx_L `(/ (* momy_L momx_L) rho_L)]
                   [flux_momx_R `(/ (* momy_R momx_R) rho_R)]
                   [flux_momy_L `(+ (/ (* momy_L momy_L) rho_L) ,p_L)]
                   [flux_momy_R `(+ (/ (* momy_R momy_R) rho_R) ,p_R)]
                   [flux_momz_L `(/ (* momy_L momz_L) rho_L)]
                   [flux_momz_R `(/ (* momy_R momz_R) rho_R)]
                   [flux_energy_L `(* (+ energy_L ,p_L) (/ momy_L rho_L))]
                   [flux_energy_R `(* (+ energy_R ,p_R) (/ momy_R rho_R))]
                   [amax `(max (max (abs (- (/ momy_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momy_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                               (max (abs (- (/ momy_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momy_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
               (list
                (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (- (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax))))
                (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (+ (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax)))))
               )
             )
           (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                 [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
             (let ([flux_rho_L `momz_L]
                   [flux_rho_R `momz_R]
                   [flux_momx_L `(/ (* momz_L momx_L) rho_L)]
                   [flux_momx_R `(/ (* momz_R momx_R) rho_R)]
                   [flux_momy_L `(/ (* momz_L momy_L) rho_L)]
                   [flux_momy_R `(/ (* momz_R momy_R) rho_R)]
                   [flux_momz_L `(+ (/ (* momz_L momz_L) rho_L) ,p_L)]
                   [flux_momz_R `(+ (/ (* momz_R momz_R) rho_R) ,p_R)]
                   [flux_energy_L `(* (+ energy_L ,p_L) (/ momz_L rho_L))]
                   [flux_energy_R `(* (+ energy_R ,p_R) (/ momz_R rho_R))]
                   [amax `(max (max (abs (- (/ momz_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momz_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                               (max (abs (- (/ momz_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momz_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
               (list
                (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (- (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax))))
                (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                      `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                      `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                      `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax)))
                      `(* 0.5 (+ (- energy_R energy_L) (/ (- ,flux_energy_R ,flux_energy_L) ,amax)))))
               )
             ))
   'speeds (list
            (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                  [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
              (let ([amax `(max (max (abs (- (/ momx_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momx_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                                (max (abs (- (/ momx_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momx_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
                (list `(- ,amax) amax)))
            (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                  [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
              (let ([amax `(max (max (abs (- (/ momy_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momy_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                                (max (abs (- (/ momy_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momy_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
                (list `(- ,amax) amax)))
            (let ([p_L `(* (- gas_gamma 1.0) (- energy_L (* 0.5 (+ (/ (* momx_L momx_L) rho_L) (/ (* momy_L momy_L) rho_L) (/ (* momz_L momz_L) rho_L)))))]
                  [p_R `(* (- gas_gamma 1.0) (- energy_R (* 0.5 (+ (/ (* momx_R momx_R) rho_R) (/ (* momy_R momy_R) rho_R) (/ (* momz_R momz_R) rho_R)))))])
              (let ([amax `(max (max (abs (- (/ momz_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))) (abs (+ (/ momz_L rho_L) (sqrt (/ (* gas_gamma ,p_L) rho_L)))))
                                (max (abs (- (/ momz_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R)))) (abs (+ (/ momz_R rho_R) (sqrt (/ (* gas_gamma ,p_R) rho_R))))))])
                (list `(- ,amax) amax))))
   ))

(define minmod-3d
  (hash
   'name "minmod"
   'order 2
   'left-reconstruction (list
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                               [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz))
                                 `(- energy (* 0.5 ,minmod_energy))))
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                               [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz))
                                 `(- energy (* 0.5 ,minmod_energy))))
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                               [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz))
                                 `(- energy (* 0.5 ,minmod_energy)))))
   'right-reconstruction (list
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                                [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz))
                                  `(+ energy (* 0.5 ,minmod_energy))))
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                                [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz))
                                  `(+ energy (* 0.5 ,minmod_energy))))
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))]
                                [minmod_energy `(+ (max 0.0 (min (- energy energy_L) (- energy_R energy))) (min 0.0 (max (- energy energy_L) (- energy_R energy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz))
                                  `(+ energy (* 0.5 ,minmod_energy)))))
   )
  )
            