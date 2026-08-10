
#lang racket

(define isothermal-euler-3d
  (hash
   'name "isothermal-euler-3d"
   'coordinates (list `x `y `z)
   'state (list `rho `momx `momy `momz)
   'state-assumptions (list `(> rho 0.0))
   'parameters (list `vt)
   'parameters-assumptions (list `(> vt 0.0))
   'fluxes (list
            (list `momx
                  `(+ (* momx (/ momx rho)) (* rho (* vt vt)))
                  `(/ (* momx momy) rho)
                  `(/ (* momx momz) rho))
            (list `momy
                  `(/ (* momy momx) rho)
                  `(+ (* momy (/ momy rho)) (* rho (* vt vt)))
                  `(/ (* momy momz) rho))
            (list `momz
                  `(/ (* momz momx) rho)
                  `(/ (* momz momy) rho)
                  `(+ (* momz (/ momz rho)) (* rho (* vt vt)))))
   'wavespeeds (list
                (list `(- (/ momx rho) vt)
                      `(/ momx rho)
                      `(/ momx rho)
                      `(+ (/ momx rho) vt))
                (list `(- (/ momy rho) vt)
                      `(/ momy rho)
                      `(/ momy rho)
                      `(+ (/ momy rho) vt))
                (list `(- (/ momz rho) vt)
                      `(/ momz rho)
                      `(/ momz rho)
                      `(+ (/ momz rho) vt)))
   'diffusive-fluxes (list
                      (list 0.0 0.0 0.0 0.0)
                      (list 0.0 0.0 0.0 0.0)
                      (list 0.0 0.0 0.0 0.0))
   )
  )

(define lax-friedrichs-3d
  (hash
   'name "lax-friedrichs"
   'waves (list
           (let ([flux_rho_L `momx_L]
                 [flux_rho_R `momx_R]
                 [flux_momx_L `(+ (* momx_L (/ momx_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_momx_R `(+ (* momx_R (/ momx_R rho_R)) (* rho_R (* vt vt)))]
                 [flux_momy_L `(/ (* momx_L momy_L) rho_L)]
                 [flux_momy_R `(/ (* momx_R momy_R) rho_R)]
                 [flux_momz_L `(/ (* momx_L momz_L) rho_L)]
                 [flux_momz_R `(/ (* momx_R momz_R) rho_R)]
                 [amax `(max (max (abs (- (/ momx_L rho_L) vt)) (abs (+ (/ momx_L rho_L) vt)))
                             (max (abs (- (/ momx_R rho_R) vt)) (abs (+ (/ momx_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              )
             )
           (let ([flux_rho_L `momy_L]
                 [flux_rho_R `momy_R]
                 [flux_momx_L `(/ (* momy_L momx_L) rho_L)]
                 [flux_momx_R `(/ (* momy_R momx_R) rho_R)]
                 [flux_momy_L `(+ (* momy_L (/ momy_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_momy_R `(+ (* momy_R (/ momy_R rho_R)) (* rho_R (* vt vt)))]
                 [flux_momz_L `(/ (* momy_L momz_L) rho_L)]
                 [flux_momz_R `(/ (* momy_R momz_R) rho_R)]
                 [amax `(max (max (abs (- (/ momy_L rho_L) vt)) (abs (+ (/ momy_L rho_L) vt)))
                             (max (abs (- (/ momy_R rho_R) vt)) (abs (+ (/ momy_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              )
             )
           (let ([flux_rho_L `momz_L]
                 [flux_rho_R `momz_R]
                 [flux_momx_L `(/ (* momz_L momx_L) rho_L)]
                 [flux_momx_R `(/ (* momz_R momx_R) rho_R)]
                 [flux_momy_L `(/ (* momz_L momy_L) rho_L)]
                 [flux_momy_R `(/ (* momz_R momy_R) rho_R)]
                 [flux_momz_L `(+ (* momz_L (/ momz_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_momz_R `(+ (* momz_R (/ momz_R rho_R)) (* rho_R (* vt vt)))]
                 [amax `(max (max (abs (- (/ momz_L rho_L) vt)) (abs (+ (/ momz_L rho_L) vt)))
                             (max (abs (- (/ momz_R rho_R) vt)) (abs (+ (/ momz_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (- (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (- (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- momx_R momx_L) (/ (- ,flux_momx_R ,flux_momx_L) ,amax)))
                    `(* 0.5 (+ (- momy_R momy_L) (/ (- ,flux_momy_R ,flux_momy_L) ,amax)))
                    `(* 0.5 (+ (- momz_R momz_L) (/ (- ,flux_momz_R ,flux_momz_L) ,amax))))
              )
             )
           )
   'speeds (list
            (let ([amax `(max (max (abs (- (/ momx_L rho_L) vt)) (abs (+ (/ momx_L rho_L) vt)))
                              (max (abs (- (/ momx_R rho_R) vt)) (abs (+ (/ momx_R rho_R) vt))))])
              (list `(- ,amax) amax))
            (let ([amax `(max (max (abs (- (/ momy_L rho_L) vt)) (abs (+ (/ momy_L rho_L) vt)))
                              (max (abs (- (/ momy_R rho_R) vt)) (abs (+ (/ momy_R rho_R) vt))))])
              (list `(- ,amax) amax))
            (let ([amax `(max (max (abs (- (/ momz_L rho_L) vt)) (abs (+ (/ momz_L rho_L) vt)))
                              (max (abs (- (/ momz_R rho_R) vt)) (abs (+ (/ momz_R rho_R) vt))))])
              (list `(- ,amax) amax)))
   )
  )

(define minmod-3d
  (hash
   'name "minmod"
   'order 2
   'left-reconstruction (list
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz))))
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz))))
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                               [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                               [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- momx (* 0.5 ,minmod_momx))
                                 `(- momy (* 0.5 ,minmod_momy))
                                 `(- momz (* 0.5 ,minmod_momz)))))
   'right-reconstruction (list
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz))))
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz))))
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_momx `(+ (max 0.0 (min (- momx momx_L) (- momx_R momx))) (min 0.0 (max (- momx momx_L) (- momx_R momx))))]
                                [minmod_momy `(+ (max 0.0 (min (- momy momy_L) (- momy_R momy))) (min 0.0 (max (- momy momy_L) (- momy_R momy))))]
                                [minmod_momz `(+ (max 0.0 (min (- momz momz_L) (- momz_R momz))) (min 0.0 (max (- momz momz_L) (- momz_R momz))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ momx (* 0.5 ,minmod_momx))
                                  `(+ momy (* 0.5 ,minmod_momy))
                                  `(+ momz (* 0.5 ,minmod_momz)))))
   )
  )
            