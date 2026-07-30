
#lang racket

(define isothermal-euler-1d
  (hash
   'name "isothermal-euler-1d"
   'coordinates (list `x)
   'state (list `rho `mom)
   'state-assumptions (list `(> rho 0.0))
   'parameters (list `vt)
   'parameters-assumptions (list `(> vt 0.0))
   'fluxes (list
            (list `mom
                  `(+ (* mom (/ mom rho)) (* rho (* vt vt)))))
   'wavespeeds (list
                (list `(- (/ mom rho) vt)
                      `(+ (/ mom rho) vt)))
   'diffusive-fluxes (list
                      (list 0.0 0.0))
   )
  )

(define lax-friedrichs-1d
  (hash
   'name "lax-friedrichs"
   'waves (list
           (let ([flux_rho_L `mom_L]
                 [flux_rho_R `mom_R]
                 [flux_mom_L `(+ (* mom_L (/ mom_L rho_L)) (* rho_L (* vt vt)))]
                 [flux_mom_R `(+ (* mom_R (/ mom_R rho_R)) (* rho_R (* vt vt)))]
                 [amax `(max (max (abs (- (/ mom_L rho_L) vt)) (abs (+ (/ mom_L rho_L) vt)))
                             (max (abs (- (/ mom_R rho_R) vt)) (abs (+ (/ mom_R rho_R) vt))))])
             (list
              (list `(* 0.5 (- (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (- (- mom_R mom_L) (/ (- ,flux_mom_R ,flux_mom_L) ,amax))))
              (list `(* 0.5 (+ (- rho_R rho_L) (/ (- ,flux_rho_R ,flux_rho_L) ,amax)))
                    `(* 0.5 (+ (- mom_R mom_L) (/ (- ,flux_mom_R ,flux_mom_L) ,amax))))
              )
             )
           )
   'speeds (list
            (let ([amax `(max (max (abs (- (/ mom_L rho_L) vt)) (abs (+ (/ mom_L rho_L) vt)))
                              (max (abs (- (/ mom_R rho_R) vt)) (abs (+ (/ mom_R rho_R) vt))))])
              (list `(- ,amax) amax)))
   )
  )

(define minmod-1d
  (hash
   'name "minmod"
   'order 2
   'left-reconstruction (list
                         (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                               [minmod_mom `(+ (max 0.0 (min (- mom mom_L) (- mom_R mom))) (min 0.0 (max (- mom mom_L) (- mom_R mom))))])
                           (list `(- rho (* 0.5 ,minmod_rho))
                                 `(- mom (* 0.5 ,minmod_mom)))))
   'right-reconstruction (list
                          (let ([minmod_rho `(+ (max 0.0 (min (- rho rho_L) (- rho_R rho))) (min 0.0 (max (- rho rho_L) (- rho_R rho))))]
                                [minmod_mom `(+ (max 0.0 (min (- mom mom_L) (- mom_R mom))) (min 0.0 (max (- mom mom_L) (- mom_R mom))))])
                            (list `(+ rho (* 0.5 ,minmod_rho))
                                  `(+ mom (* 0.5 ,minmod_mom)))))
   )
  )
            