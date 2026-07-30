
#lang racket

(define isothermal-euler-2d
  (hash
   'name "isothermal-euler-2d"
   'coordinates (list `x `y)
   'state (list `rho `momx `momy)
   'state-assumptions (list `(> rho 0.0))
   'parameters (list `vt)
   'parameters-assumptions (list `(> vt 0.0))
   'fluxes (list
            (list `momx
                  `(+ (* momx (/ momx rho)) (* rho (* vt vt)))
                  `(/ (* momx momy) rho))
            (list `momy
                  `(/ (* momy momx) rho)
                  `(+ (* momy (/ momy rho)) (* rho (* vt vt)))))
   'wavespeeds (list
                (list `(- (/ momx rho) vt)
                      `(/ momx rho)
                      `(+ (/ momx rho) vt))
                (list `(- (/ momy rho) vt)
                      `(/ momy rho)
                      `(+ (/ momy rho) vt)))
   'diffusive-fluxes (list
                      (list 0.0 0.0 0.0)
                      (list 0.0 0.0 0.0))
   )
  )

(define lax-friedrichs-2d
  (hash
   'name "lax-friedrichs"
   'waves (list
           (let ([flux_rho_L `momx_L]
                 [flux_rho_R `momx_R]
                 [flux_momx_L `(+ (* momx_L (/ momx_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_momx_R `(+ (* momx_R (/ momx_R rho_R)) (* rho_R (* vt vt)))]
                 [flux_momy_L `(/ (* momx_L momy_L) rho_L)]
                 [flux_momy_R `(/ (* momx_R momy_R) rho_R)]
                 [amax `(max (max (abs (- (/ momx_L rho_L) vt)) (abs (+ (/ momx_L rho_L) vt)))
                             (max (abs (- (/ momx_R rho_R) vt)) (abs (+ (/ momx_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax))))
              )
             )
           (let ([flux_rho_L `momy_L]
                 [flux_rho_R `momy_R]
                 [flux_momx_L `(/ (* momy_L momx_L) rho_L)]
                 [flux_momx_R `(/ (* momy_R momx_R) rho_R)]
                 [flux_momy_L `(+ (* momy_L (/ momy_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_momy_R `(+ (* momy_R (/ momy_R rho_R)) (* rho_R (* vt vt)))]
                 [amax `(max (max (abs (- (/ momy_L rho_L) vt)) (abs (+ (/ momy_L rho_L) vt)))
                             (max (abs (- (/ momy_R rho_R) vt)) (abs (+ (/ momy_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax))))
              )
             )
           )
   'speeds (list
            (let ([amax `(max (max (abs (- (/ momx_L rho_L) vt)) (abs (+ (/ momx_L rho_L) vt)))
                              (max (abs (- (/ momx_R rho_R) vt)) (abs (+ (/ momx_R rho_R) vt))))])
              (list `(- ,amax) amax))
            (let ([amax `(max (max (abs (- (/ momy_L rho_L) vt)) (abs (+ (/ momy_L rho_L) vt)))
                              (max (abs (- (/ momy_R rho_R) vt)) (abs (+ (/ momy_R rho_R) vt))))])
              (list `(- ,amax) amax)))
   )
  )

(define minmod-2d
  (hash
   'name "minmod"
   'order 2
   'left-reconstruction (list
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))))
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy)))))
   'right-reconstruction (list
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))))
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy)))))
   )
  )
            