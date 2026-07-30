#include <math.h>
#include <stdlib.h>
#include <stdbool.h>

typedef struct {
  double x;
} isothermal_euler_1d_coordinates;

typedef struct {
  double rho;
  double mom;
} isothermal_euler_1d_state;

static inline bool
isothermal_euler_1d_state_valid(const isothermal_euler_1d_state *U)
{
  double rho = U->rho;
  double mom = U->mom;
  
  return (rho > 0.0);
}

typedef struct {
  double vt;
} isothermal_euler_1d_parameters;

static inline bool
isothermal_euler_1d_parameters_valid(const isothermal_euler_1d_parameters *P)
{
  double vt = P->vt;

  return (vt > 0.0);
}

typedef struct {
  double flux_rho;
  double flux_mom;
} isothermal_euler_1d_flux;

typedef struct {
  void (*x_flux)(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
    const isothermal_euler_1d_state *U, isothermal_euler_1d_flux *flux);
} isothermal_euler_1d_fluxes_1D;

static inline void
isothermal_euler_1d_x_flux(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
  const isothermal_euler_1d_state *U, isothermal_euler_1d_flux *flux)
{
  double x = C->x;
  double vt = P->vt;
  double rho = U->rho;
  double mom = U->mom;

  flux->flux_rho = mom;
  flux->flux_mom = ((mom * (mom / rho)) + (rho * (vt * vt)));
}

static inline isothermal_euler_1d_fluxes_1D
create_fluxes()
{
  isothermal_euler_1d_fluxes_1D fluxes;

  fluxes.x_flux = isothermal_euler_1d_x_flux;
  
  return fluxes;
}

typedef struct {
  double mu1;
  double mu2;
} isothermal_euler_1d_wavespeed;

typedef struct {
  void (*x_wavespeed)(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
    const isothermal_euler_1d_state *U, isothermal_euler_1d_wavespeed *wavespeed);
} isothermal_euler_1d_wavespeed_estimate_1D;

static inline void
isothermal_euler_1d_x_wavespeed(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
  const isothermal_euler_1d_state *U, isothermal_euler_1d_wavespeed *wavespeed)
{
  double x = C->x;
  double vt = P->vt;
  double rho = U->rho;
  double mom = U->mom;

  wavespeed->mu1 = ((mom / rho) - vt);
  wavespeed->mu2 = ((mom / rho) + vt);
}

static inline isothermal_euler_1d_wavespeed_estimate_1D
create_wavespeeds()
{
  isothermal_euler_1d_wavespeed_estimate_1D wavespeed_estimate;

  wavespeed_estimate.x_wavespeed = isothermal_euler_1d_x_wavespeed;
  
  return wavespeed_estimate;
}

typedef struct {
  double rho_x;
  double mom_x;
} isothermal_euler_1d_gradient;

typedef struct {
  double diffusive_flux_rho;
  double diffusive_flux_mom;
} isothermal_euler_1d_diffusive_flux;

typedef struct {
  void (*x_diffusive_flux)(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
    const isothermal_euler_1d_state *U, isothermal_euler_1d_gradient *DU, isothermal_euler_1d_diffusive_flux *flux);
} isothermal_euler_1d_diffusive_fluxes_1D;

static inline void
isothermal_euler_1d_x_diffusive_flux(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_parameters *P,
  const isothermal_euler_1d_state *U, isothermal_euler_1d_gradient *DU, isothermal_euler_1d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double vt = P->vt;
  double rho = U->rho;
  double mom = U->mom;
  double rho_x = DU->rho_x;
  double mom_x = DU->mom_x;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_mom = 0.0;
}

static inline isothermal_euler_1d_diffusive_fluxes_1D
create_diffusive_fluxes()
{
  isothermal_euler_1d_diffusive_fluxes_1D diffusive_fluxes;

  diffusive_fluxes.x_diffusive_flux = isothermal_euler_1d_x_diffusive_flux;
  
  return diffusive_fluxes;
}

typedef struct {
  double wave_rho;
  double wave_mom;
} isothermal_euler_1d_lax_friedrichs_wave;

typedef struct {
  isothermal_euler_1d_lax_friedrichs_wave wave1;
  isothermal_euler_1d_lax_friedrichs_wave wave2;
} isothermal_euler_1d_lax_friedrichs_wave_family;

typedef struct {
  void (*x_wave_family)(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
    const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
    const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_wave_family *wave_family);
} isothermal_euler_1d_lax_friedrichs_waves_1D;

static inline void
isothermal_euler_1d_lax_friedrichs_x_wave_family(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double mom_L = U_L->mom;
  double mom_R = U_R->mom;
  double vt = P->vt;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((mom_R - mom_L) / fmax(fmax(fabs(((mom_L / rho_L) - vt)),
    fabs(((mom_L / rho_L) + vt))), fmax(fabs(((mom_R / rho_R) - vt)), fabs(((mom_R / rho_R) + vt)))))));
  wave_family->wave1.wave_mom = (0.5 * ((mom_R - mom_L) - ((((mom_R * (mom_R / rho_R)) + (rho_R * (vt * vt))) - ((mom_L
    * (mom_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((mom_L / rho_L) - vt)), fabs(((mom_L / rho_L) + vt))),
    fmax(fabs(((mom_R / rho_R) - vt)), fabs(((mom_R / rho_R) + vt)))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((mom_R - mom_L) / fmax(fmax(fabs(((mom_L / rho_L) - vt)),
    fabs(((mom_L / rho_L) + vt))), fmax(fabs(((mom_R / rho_R) - vt)), fabs(((mom_R / rho_R) + vt)))))));
  wave_family->wave2.wave_mom = (0.5 * ((mom_R - mom_L) + ((((mom_R * (mom_R / rho_R)) + (rho_R * (vt * vt))) - ((mom_L
    * (mom_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((mom_L / rho_L) - vt)), fabs(((mom_L / rho_L) + vt))),
    fmax(fabs(((mom_R / rho_R) - vt)), fabs(((mom_R / rho_R) + vt)))))));
}

static inline isothermal_euler_1d_lax_friedrichs_waves_1D
create_waves()
{
  isothermal_euler_1d_lax_friedrichs_waves_1D waves;

  waves.x_wave_family = isothermal_euler_1d_lax_friedrichs_x_wave_family;
  
  return waves;
}

static inline bool
isothermal_euler_1d_lax_friedrichs_x_waves_consistent(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_state *U,
  const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_1d_lax_friedrichs_x_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double mom_wave1 = wave_family.wave1.wave_mom;
  double mom_wave2 = wave_family.wave2.wave_mom;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(mom_wave1) < 1.0e-8) && (fabs(mom_wave2) < 1.0e-8));
}

static inline bool
isothermal_euler_1d_lax_friedrichs_x_waves_valid(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R, const isothermal_euler_1d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double mom_L = U_L->mom;
  double mom_R = U_R->mom;

  double rho_jump = rho_R - rho_L;
  double mom_jump = mom_R - mom_L;

  isothermal_euler_1d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_1d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double mom_wave_sum = wave_family.wave1.wave_mom + wave_family.wave2.wave_mom;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(mom_jump - mom_wave_sum) < 1.0e-8);
}

typedef struct {
  double speed1;
  double speed2;
} isothermal_euler_1d_lax_friedrichs_speed_family;

typedef struct {
  void (*x_speed_family)(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
    const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
    const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_speed_family *speed_family);
} isothermal_euler_1d_lax_friedrichs_speeds_1D;

static inline void
isothermal_euler_1d_lax_friedrichs_x_speed_family(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double mom_L = U_L->mom;
  double mom_R = U_R->mom;
  double vt = P->vt;

  speed_family->speed1 = -(fmax(fmax(fabs(((mom_L / rho_L) - vt)), fabs(((mom_L / rho_L) + vt))), fmax(fabs(((mom_R /
    rho_R) - vt)), fabs(((mom_R / rho_R) + vt)))));
  speed_family->speed2 = fmax(fmax(fabs(((mom_L / rho_L) - vt)), fabs(((mom_L / rho_L) + vt))), fmax(fabs(((mom_R /
    rho_R) - vt)), fabs(((mom_R / rho_R) + vt))));
}

static inline isothermal_euler_1d_lax_friedrichs_speeds_1D
create_speeds()
{
  isothermal_euler_1d_lax_friedrichs_speeds_1D speeds;

  speeds.x_speed_family = isothermal_euler_1d_lax_friedrichs_x_speed_family;

  return speeds;
}

typedef struct {
  double fluctuation_rho;
  double fluctuation_mom;
} isothermal_euler_1d_lax_friedrichs_fluctuation;

typedef struct {
  void (*x_fluctuation)(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
    const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
    const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_fluctuation *fluctuation);
} isothermal_euler_1d_lax_friedrichs_fluctuations_1D;

static inline void
isothermal_euler_1d_lax_friedrichs_x_left_fluctuation(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_fluctuation *left_fluctuation)
{
  isothermal_euler_1d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_1d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_1d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_1d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_mom = 
    (wave_family.wave1.wave_mom * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_mom * fmin(speed_family.speed2, 0.0));
}

static inline void
isothermal_euler_1d_lax_friedrichs_x_right_fluctuation(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_lax_friedrichs_fluctuation *right_fluctuation)
{
  isothermal_euler_1d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_1d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_1d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_1d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_mom = 
    (wave_family.wave1.wave_mom * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_mom * fmax(speed_family.speed2, 0.0));
}

static inline isothermal_euler_1d_lax_friedrichs_fluctuations_1D
create_left_fluctuations()
{
  isothermal_euler_1d_lax_friedrichs_fluctuations_1D left_fluctuations;

  left_fluctuations.x_fluctuation = isothermal_euler_1d_lax_friedrichs_x_left_fluctuation;

  return left_fluctuations;
}

static inline isothermal_euler_1d_lax_friedrichs_fluctuations_1D
create_right_fluctuations()
{
  isothermal_euler_1d_lax_friedrichs_fluctuations_1D right_fluctuations;

  right_fluctuations.x_fluctuation = isothermal_euler_1d_lax_friedrichs_x_right_fluctuation;

  return right_fluctuations;
}

static inline bool
isothermal_euler_1d_lax_friedrichs_x_left_fluctuations_consistent(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_state *U,
  const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_1d_lax_friedrichs_x_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double mom_left_fluctuation = left_fluctuation.fluctuation_mom;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(mom_left_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_1d_lax_friedrichs_x_right_fluctuations_consistent(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_state *U,
  const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_1d_lax_friedrichs_x_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double mom_right_fluctuation = right_fluctuation.fluctuation_mom;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(mom_right_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_1d_lax_friedrichs_x_fluctuations_valid(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C_R,
  const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U_R, const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_flux left_flux;
  isothermal_euler_1d_x_flux(C_L, P, U_L, &left_flux);

  isothermal_euler_1d_flux right_flux;
  isothermal_euler_1d_x_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double mom_flux_jump = right_flux.flux_mom - left_flux.flux_mom;

  isothermal_euler_1d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_1d_lax_friedrichs_x_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  isothermal_euler_1d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_1d_lax_friedrichs_x_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double mom_fluctuation_sum = left_fluctuation.fluctuation_mom + right_fluctuation.fluctuation_mom;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(mom_flux_jump - mom_fluctuation_sum) < 1.0e-8);
}

typedef struct {
  double reconstruction_rho;
  double reconstruction_mom;
} isothermal_euler_1d_minmod_reconstruction;

typedef struct {
  void (*x_reconstruction)(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_coordinates *C_R,
    const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U, const isothermal_euler_1d_state *U_R,
    const isothermal_euler_1d_parameters *P, isothermal_euler_1d_minmod_reconstruction *reconstruction);
} isothermal_euler_1d_minmod_reconstruction_1D;

static inline void
isothermal_euler_1d_minmod_x_left_reconstruction(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C,
  const isothermal_euler_1d_coordinates *C_R, const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double mom_L = U_L->mom;
  double mom = U->mom;
  double mom_R = U_R->mom;
  double vt = P->vt;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_mom = (mom - (0.5 * (fmax(0.0, fmin((mom - mom_L), (mom_R - mom))) + fmin(0.0,
    fmax((mom - mom_L), (mom_R - mom))))));
}

static inline void
isothermal_euler_1d_minmod_x_right_reconstruction(const isothermal_euler_1d_coordinates *C_L, const isothermal_euler_1d_coordinates *C,
  const isothermal_euler_1d_coordinates *C_R, const isothermal_euler_1d_state *U_L, const isothermal_euler_1d_state *U, const isothermal_euler_1d_state *U_R,
  const isothermal_euler_1d_parameters *P, isothermal_euler_1d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double mom_L = U_L->mom;
  double mom = U->mom;
  double mom_R = U_R->mom;
  double vt = P->vt;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_mom = (mom + (0.5 * (fmax(0.0, fmin((mom - mom_L), (mom_R - mom))) + fmin(0.0,
    fmax((mom - mom_L), (mom_R - mom))))));
}

static inline isothermal_euler_1d_minmod_reconstruction_1D
create_left_reconstruction()
{
  isothermal_euler_1d_minmod_reconstruction_1D left_reconstruction;

  left_reconstruction.x_reconstruction = isothermal_euler_1d_minmod_x_left_reconstruction;

  return left_reconstruction;
}

static inline isothermal_euler_1d_minmod_reconstruction_1D
create_right_reconstruction()
{
  isothermal_euler_1d_minmod_reconstruction_1D right_reconstruction;

  right_reconstruction.x_reconstruction = isothermal_euler_1d_minmod_x_right_reconstruction;

  return right_reconstruction;
}

static inline bool
isothermal_euler_1d_minmod_x_left_reconstruction_consistent(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_state *U,
const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_minmod_reconstruction left_reconstruction;
  isothermal_euler_1d_minmod_x_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double mom_left_reconstruction = left_reconstruction.reconstruction_mom;
  double mom = U->mom;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(mom_left_reconstruction - mom) < 1.0e-8));
}

static inline bool
isothermal_euler_1d_minmod_x_right_reconstruction_consistent(const isothermal_euler_1d_coordinates *C, const isothermal_euler_1d_state *U,
const isothermal_euler_1d_parameters *P)
{
  isothermal_euler_1d_minmod_reconstruction right_reconstruction;
  isothermal_euler_1d_minmod_x_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double mom_right_reconstruction = right_reconstruction.reconstruction_mom;
  double mom = U->mom;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(mom_right_reconstruction - mom) < 1.0e-8));
}

int
main(int argc, char *argv[])
{
  // Insert simulation drivers here.
  
  return 0;
}
                