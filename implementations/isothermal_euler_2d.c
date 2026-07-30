#include <math.h>
#include <stdlib.h>
#include <stdbool.h>

typedef struct {
  double x;
  double y;
} isothermal_euler_2d_coordinates;

typedef struct {
  double rho;
  double momx;
  double momy;
} isothermal_euler_2d_state;

static inline bool
isothermal_euler_2d_state_valid(const isothermal_euler_2d_state *U)
{
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  
  return (rho > 0.0);
}

typedef struct {
  double vt;
} isothermal_euler_2d_parameters;

static inline bool
isothermal_euler_2d_parameters_valid(const isothermal_euler_2d_parameters *P)
{
  double vt = P->vt;

  return (vt > 0.0);
}

typedef struct {
  double flux_rho;
  double flux_momx;
  double flux_momy;
} isothermal_euler_2d_flux;

typedef struct {
  void (*x_flux)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_flux *flux);
  void (*y_flux)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_flux *flux);
} isothermal_euler_2d_fluxes_2D;

static inline void
isothermal_euler_2d_x_flux(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_flux *flux)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;

  flux->flux_rho = momx;
  flux->flux_momx = ((momx * (momx / rho)) + (rho * (vt * vt)));
  flux->flux_momy = ((momx * momy) / rho);
}

static inline void
isothermal_euler_2d_y_flux(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_flux *flux)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;

  flux->flux_rho = momy;
  flux->flux_momx = ((momy * momx) / rho);
  flux->flux_momy = ((momy * (momy / rho)) + (rho * (vt * vt)));
}

static inline isothermal_euler_2d_fluxes_2D
create_fluxes()
{
  isothermal_euler_2d_fluxes_2D fluxes;

  fluxes.x_flux = isothermal_euler_2d_x_flux;
  fluxes.y_flux = isothermal_euler_2d_y_flux;
  
  return fluxes;
}

typedef struct {
  double mu1;
  double mu2;
  double mu3;
} isothermal_euler_2d_wavespeed;

typedef struct {
  void (*x_wavespeed)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_wavespeed *wavespeed);
  void (*y_wavespeed)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_wavespeed *wavespeed);
} isothermal_euler_2d_wavespeed_estimate_2D;

static inline void
isothermal_euler_2d_x_wavespeed(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_wavespeed *wavespeed)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;

  wavespeed->mu1 = ((momx / rho) - vt);
  wavespeed->mu2 = (momx / rho);
  wavespeed->mu3 = ((momx / rho) + vt);
}

static inline void
isothermal_euler_2d_y_wavespeed(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_wavespeed *wavespeed)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;

  wavespeed->mu1 = ((momy / rho) - vt);
  wavespeed->mu2 = (momy / rho);
  wavespeed->mu3 = ((momy / rho) + vt);
}

static inline isothermal_euler_2d_wavespeed_estimate_2D
create_wavespeeds()
{
  isothermal_euler_2d_wavespeed_estimate_2D wavespeed_estimate;

  wavespeed_estimate.x_wavespeed = isothermal_euler_2d_x_wavespeed;
  wavespeed_estimate.y_wavespeed = isothermal_euler_2d_y_wavespeed;
  
  return wavespeed_estimate;
}

typedef struct {
  double rho_x;
  double momx_x;
  double momy_x;
  double rho_y;
  double momx_y;
  double momy_y;
} isothermal_euler_2d_gradient;

typedef struct {
  double diffusive_flux_rho;
  double diffusive_flux_momx;
  double diffusive_flux_momy;
} isothermal_euler_2d_diffusive_flux;

typedef struct {
  void (*x_diffusive_flux)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_gradient *DU, isothermal_euler_2d_diffusive_flux *flux);
  void (*y_diffusive_flux)(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
    const isothermal_euler_2d_state *U, isothermal_euler_2d_gradient *DU, isothermal_euler_2d_diffusive_flux *flux);
} isothermal_euler_2d_diffusive_fluxes_2D;

static inline void
isothermal_euler_2d_x_diffusive_flux(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_gradient *DU, isothermal_euler_2d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double rho_x = DU->rho_x;
  double momx_x = DU->momx_x;
  double momy_x = DU->momy_x;
  double rho_y = DU->rho_y;
  double momx_y = DU->momx_y;
  double momy_y = DU->momy_y;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_momx = 0.0;
  diffusive_flux->diffusive_flux_momy = 0.0;
}

static inline void
isothermal_euler_2d_y_diffusive_flux(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_parameters *P,
  const isothermal_euler_2d_state *U, isothermal_euler_2d_gradient *DU, isothermal_euler_2d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double y = C->y;
  double vt = P->vt;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double rho_x = DU->rho_x;
  double momx_x = DU->momx_x;
  double momy_x = DU->momy_x;
  double rho_y = DU->rho_y;
  double momx_y = DU->momx_y;
  double momy_y = DU->momy_y;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_momx = 0.0;
  diffusive_flux->diffusive_flux_momy = 0.0;
}

static inline isothermal_euler_2d_diffusive_fluxes_2D
create_diffusive_fluxes()
{
  isothermal_euler_2d_diffusive_fluxes_2D diffusive_fluxes;

  diffusive_fluxes.x_diffusive_flux = isothermal_euler_2d_x_diffusive_flux;
  diffusive_fluxes.y_diffusive_flux = isothermal_euler_2d_y_diffusive_flux;
  
  return diffusive_fluxes;
}

typedef struct {
  double wave_rho;
  double wave_momx;
  double wave_momy;
} isothermal_euler_2d_lax_friedrichs_wave;

typedef struct {
  isothermal_euler_2d_lax_friedrichs_wave wave1;
  isothermal_euler_2d_lax_friedrichs_wave wave2;
} isothermal_euler_2d_lax_friedrichs_wave_family;

typedef struct {
  void (*x_wave_family)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_wave_family *wave_family);
  void (*y_wave_family)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_wave_family *wave_family);
} isothermal_euler_2d_lax_friedrichs_waves_2D;

static inline void
isothermal_euler_2d_lax_friedrichs_x_wave_family(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((momx_R - momx_L) / fmax(fmax(fabs(((momx_L / rho_L) - vt)),
    fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R / rho_R) - vt)), fabs(((momx_R / rho_R) + vt)))))));
  wave_family->wave1.wave_momx = (0.5 * ((momx_R - momx_L) - ((((momx_R * (momx_R / rho_R)) + (rho_R * (vt * vt))) -
    ((momx_L * (momx_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L /
    rho_L) + vt))), fmax(fabs(((momx_R / rho_R) - vt)), fabs(((momx_R / rho_R) + vt)))))));
  wave_family->wave1.wave_momy = (0.5 * ((momy_R - momy_L) - ((((momx_R * momy_R) / rho_R) - ((momx_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R / rho_R) -
    vt)), fabs(((momx_R / rho_R) + vt)))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((momx_R - momx_L) / fmax(fmax(fabs(((momx_L / rho_L) - vt)),
    fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R / rho_R) - vt)), fabs(((momx_R / rho_R) + vt)))))));
  wave_family->wave2.wave_momx = (0.5 * ((momx_R - momx_L) + ((((momx_R * (momx_R / rho_R)) + (rho_R * (vt * vt))) -
    ((momx_L * (momx_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L /
    rho_L) + vt))), fmax(fabs(((momx_R / rho_R) - vt)), fabs(((momx_R / rho_R) + vt)))))));
  wave_family->wave2.wave_momy = (0.5 * ((momy_R - momy_L) + ((((momx_R * momy_R) / rho_R) - ((momx_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R / rho_R) -
    vt)), fabs(((momx_R / rho_R) + vt)))))));
}

static inline void
isothermal_euler_2d_lax_friedrichs_y_wave_family(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((momy_R - momy_L) / fmax(fmax(fabs(((momy_L / rho_L) - vt)),
    fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R / rho_R) - vt)), fabs(((momy_R / rho_R) + vt)))))));
  wave_family->wave1.wave_momx = (0.5 * ((momx_R - momx_L) - ((((momy_R * momx_R) / rho_R) - ((momy_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R / rho_R) -
    vt)), fabs(((momy_R / rho_R) + vt)))))));
  wave_family->wave1.wave_momy = (0.5 * ((momy_R - momy_L) - ((((momy_R * (momy_R / rho_R)) + (rho_R * (vt * vt))) -
    ((momy_L * (momy_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L /
    rho_L) + vt))), fmax(fabs(((momy_R / rho_R) - vt)), fabs(((momy_R / rho_R) + vt)))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((momy_R - momy_L) / fmax(fmax(fabs(((momy_L / rho_L) - vt)),
    fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R / rho_R) - vt)), fabs(((momy_R / rho_R) + vt)))))));
  wave_family->wave2.wave_momx = (0.5 * ((momx_R - momx_L) + ((((momy_R * momx_R) / rho_R) - ((momy_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R / rho_R) -
    vt)), fabs(((momy_R / rho_R) + vt)))))));
  wave_family->wave2.wave_momy = (0.5 * ((momy_R - momy_L) + ((((momy_R * (momy_R / rho_R)) + (rho_R * (vt * vt))) -
    ((momy_L * (momy_L / rho_L)) + (rho_L * (vt * vt)))) / fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L /
    rho_L) + vt))), fmax(fabs(((momy_R / rho_R) - vt)), fabs(((momy_R / rho_R) + vt)))))));
}

static inline isothermal_euler_2d_lax_friedrichs_waves_2D
create_waves()
{
  isothermal_euler_2d_lax_friedrichs_waves_2D waves;

  waves.x_wave_family = isothermal_euler_2d_lax_friedrichs_x_wave_family;
  waves.y_wave_family = isothermal_euler_2d_lax_friedrichs_y_wave_family;
  
  return waves;
}

static inline bool
isothermal_euler_2d_lax_friedrichs_x_waves_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_x_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double momx_wave1 = wave_family.wave1.wave_momx;
  double momx_wave2 = wave_family.wave2.wave_momx;
  double momy_wave1 = wave_family.wave1.wave_momy;
  double momy_wave2 = wave_family.wave2.wave_momy;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(momx_wave1) < 1.0e-8) && (fabs(momx_wave2) < 1.0e-8) &&
    (fabs(momy_wave1) < 1.0e-8) && (fabs(momy_wave2) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_y_waves_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_y_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double momx_wave1 = wave_family.wave1.wave_momx;
  double momx_wave2 = wave_family.wave2.wave_momx;
  double momy_wave1 = wave_family.wave1.wave_momy;
  double momy_wave2 = wave_family.wave2.wave_momy;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(momx_wave1) < 1.0e-8) && (fabs(momx_wave2) < 1.0e-8) &&
    (fabs(momy_wave1) < 1.0e-8) && (fabs(momy_wave2) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_x_waves_valid(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R, const isothermal_euler_2d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;

  double rho_jump = rho_R - rho_L;
  double momx_jump = momx_R - momx_L;
  double momy_jump = momy_R - momy_L;

  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double momx_wave_sum = wave_family.wave1.wave_momx + wave_family.wave2.wave_momx;
  double momy_wave_sum = wave_family.wave1.wave_momy + wave_family.wave2.wave_momy;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(momx_jump - momx_wave_sum) < 1.0e-8) && (fabs(momy_jump -
    momy_wave_sum) < 1.0e-8);
}

static inline bool
isothermal_euler_2d_lax_friedrichs_y_waves_valid(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R, const isothermal_euler_2d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;

  double rho_jump = rho_R - rho_L;
  double momx_jump = momx_R - momx_L;
  double momy_jump = momy_R - momy_L;

  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double momx_wave_sum = wave_family.wave1.wave_momx + wave_family.wave2.wave_momx;
  double momy_wave_sum = wave_family.wave1.wave_momy + wave_family.wave2.wave_momy;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(momx_jump - momx_wave_sum) < 1.0e-8) && (fabs(momy_jump -
    momy_wave_sum) < 1.0e-8);
}

typedef struct {
  double speed1;
  double speed2;
} isothermal_euler_2d_lax_friedrichs_speed_family;

typedef struct {
  void (*x_speed_family)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_speed_family *speed_family);
  void (*y_speed_family)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_speed_family *speed_family);
} isothermal_euler_2d_lax_friedrichs_speeds_2D;

static inline void
isothermal_euler_2d_lax_friedrichs_x_speed_family(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  speed_family->speed1 = -(fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R /
    rho_R) - vt)), fabs(((momx_R / rho_R) + vt)))));
  speed_family->speed2 = fmax(fmax(fabs(((momx_L / rho_L) - vt)), fabs(((momx_L / rho_L) + vt))), fmax(fabs(((momx_R /
    rho_R) - vt)), fabs(((momx_R / rho_R) + vt))));
}

static inline void
isothermal_euler_2d_lax_friedrichs_y_speed_family(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  speed_family->speed1 = -(fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R /
    rho_R) - vt)), fabs(((momy_R / rho_R) + vt)))));
  speed_family->speed2 = fmax(fmax(fabs(((momy_L / rho_L) - vt)), fabs(((momy_L / rho_L) + vt))), fmax(fabs(((momy_R /
    rho_R) - vt)), fabs(((momy_R / rho_R) + vt))));
}

static inline isothermal_euler_2d_lax_friedrichs_speeds_2D
create_speeds()
{
  isothermal_euler_2d_lax_friedrichs_speeds_2D speeds;

  speeds.x_speed_family = isothermal_euler_2d_lax_friedrichs_x_speed_family;
  speeds.y_speed_family = isothermal_euler_2d_lax_friedrichs_y_speed_family;

  return speeds;
}

typedef struct {
  double fluctuation_rho;
  double fluctuation_momx;
  double fluctuation_momy;
} isothermal_euler_2d_lax_friedrichs_fluctuation;

typedef struct {
  void (*x_fluctuation)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *fluctuation);
  void (*y_fluctuation)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *fluctuation);
} isothermal_euler_2d_lax_friedrichs_fluctuations_2D;

static inline void
isothermal_euler_2d_lax_friedrichs_x_left_fluctuation(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *left_fluctuation)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_2d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_2d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmin(speed_family.speed2, 0.0));
}

static inline void
isothermal_euler_2d_lax_friedrichs_y_left_fluctuation(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *left_fluctuation)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_2d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_2d_lax_friedrichs_y_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmin(speed_family.speed2, 0.0));
}

static inline void
isothermal_euler_2d_lax_friedrichs_x_right_fluctuation(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *right_fluctuation)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_2d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_2d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmax(speed_family.speed2, 0.0));
}

static inline void
isothermal_euler_2d_lax_friedrichs_y_right_fluctuation(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_lax_friedrichs_fluctuation *right_fluctuation)
{
  isothermal_euler_2d_lax_friedrichs_wave_family wave_family;
  isothermal_euler_2d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  isothermal_euler_2d_lax_friedrichs_speed_family speed_family;
  isothermal_euler_2d_lax_friedrichs_y_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmax(speed_family.speed2, 0.0));
}

static inline isothermal_euler_2d_lax_friedrichs_fluctuations_2D
create_left_fluctuations()
{
  isothermal_euler_2d_lax_friedrichs_fluctuations_2D left_fluctuations;

  left_fluctuations.x_fluctuation = isothermal_euler_2d_lax_friedrichs_x_left_fluctuation;
  left_fluctuations.y_fluctuation = isothermal_euler_2d_lax_friedrichs_y_left_fluctuation;

  return left_fluctuations;
}

static inline isothermal_euler_2d_lax_friedrichs_fluctuations_2D
create_right_fluctuations()
{
  isothermal_euler_2d_lax_friedrichs_fluctuations_2D right_fluctuations;

  right_fluctuations.x_fluctuation = isothermal_euler_2d_lax_friedrichs_x_right_fluctuation;
  right_fluctuations.y_fluctuation = isothermal_euler_2d_lax_friedrichs_y_right_fluctuation;

  return right_fluctuations;
}

static inline bool
isothermal_euler_2d_lax_friedrichs_x_left_fluctuations_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_2d_lax_friedrichs_x_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double momx_left_fluctuation = left_fluctuation.fluctuation_momx;
  double momy_left_fluctuation = left_fluctuation.fluctuation_momy;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(momx_left_fluctuation) < 1.0e-8) &&
    (fabs(momy_left_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_y_left_fluctuations_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_2d_lax_friedrichs_y_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double momx_left_fluctuation = left_fluctuation.fluctuation_momx;
  double momy_left_fluctuation = left_fluctuation.fluctuation_momy;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(momx_left_fluctuation) < 1.0e-8) &&
    (fabs(momy_left_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_x_right_fluctuations_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_2d_lax_friedrichs_x_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double momx_right_fluctuation = right_fluctuation.fluctuation_momx;
  double momy_right_fluctuation = right_fluctuation.fluctuation_momy;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(momx_right_fluctuation) < 1.0e-8) &&
    (fabs(momy_right_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_y_right_fluctuations_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
  const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_2d_lax_friedrichs_y_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double momx_right_fluctuation = right_fluctuation.fluctuation_momx;
  double momy_right_fluctuation = right_fluctuation.fluctuation_momy;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(momx_right_fluctuation) < 1.0e-8) &&
    (fabs(momy_right_fluctuation) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_lax_friedrichs_x_fluctuations_valid(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R, const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_flux left_flux;
  isothermal_euler_2d_x_flux(C_L, P, U_L, &left_flux);

  isothermal_euler_2d_flux right_flux;
  isothermal_euler_2d_x_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double momx_flux_jump = right_flux.flux_momx - left_flux.flux_momx;
  double momy_flux_jump = right_flux.flux_momy - left_flux.flux_momy;

  isothermal_euler_2d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_2d_lax_friedrichs_x_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  isothermal_euler_2d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_2d_lax_friedrichs_x_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double momx_fluctuation_sum = left_fluctuation.fluctuation_momx + right_fluctuation.fluctuation_momx;
  double momy_fluctuation_sum = left_fluctuation.fluctuation_momy + right_fluctuation.fluctuation_momy;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(momx_flux_jump - momx_fluctuation_sum) < 1.0e-8)
    && (fabs(momy_flux_jump - momy_fluctuation_sum) < 1.0e-8);
}

static inline bool
isothermal_euler_2d_lax_friedrichs_y_fluctuations_valid(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C_R,
  const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U_R, const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_flux left_flux;
  isothermal_euler_2d_y_flux(C_L, P, U_L, &left_flux);

  isothermal_euler_2d_flux right_flux;
  isothermal_euler_2d_y_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double momx_flux_jump = right_flux.flux_momx - left_flux.flux_momx;
  double momy_flux_jump = right_flux.flux_momy - left_flux.flux_momy;

  isothermal_euler_2d_lax_friedrichs_fluctuation left_fluctuation;
  isothermal_euler_2d_lax_friedrichs_y_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  isothermal_euler_2d_lax_friedrichs_fluctuation right_fluctuation;
  isothermal_euler_2d_lax_friedrichs_y_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double momx_fluctuation_sum = left_fluctuation.fluctuation_momx + right_fluctuation.fluctuation_momx;
  double momy_fluctuation_sum = left_fluctuation.fluctuation_momy + right_fluctuation.fluctuation_momy;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(momx_flux_jump - momx_fluctuation_sum) < 1.0e-8)
    && (fabs(momy_flux_jump - momy_fluctuation_sum) < 1.0e-8);
}

typedef struct {
  double reconstruction_rho;
  double reconstruction_momx;
  double reconstruction_momy;
} isothermal_euler_2d_minmod_reconstruction;

typedef struct {
  void (*x_reconstruction)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *reconstruction);
  void (*y_reconstruction)(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_coordinates *C_R,
    const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
    const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *reconstruction);
} isothermal_euler_2d_minmod_reconstruction_2D;

static inline void
isothermal_euler_2d_minmod_x_left_reconstruction(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C,
  const isothermal_euler_2d_coordinates *C_R, const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_momx = (momx - (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  left_reconstruction->reconstruction_momy = (momy - (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
}

static inline void
isothermal_euler_2d_minmod_y_left_reconstruction(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C,
  const isothermal_euler_2d_coordinates *C_R, const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_momx = (momx - (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  left_reconstruction->reconstruction_momy = (momy - (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
}

static inline void
isothermal_euler_2d_minmod_x_right_reconstruction(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C,
  const isothermal_euler_2d_coordinates *C_R, const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_momx = (momx + (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  right_reconstruction->reconstruction_momy = (momy + (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
}

static inline void
isothermal_euler_2d_minmod_y_right_reconstruction(const isothermal_euler_2d_coordinates *C_L, const isothermal_euler_2d_coordinates *C,
  const isothermal_euler_2d_coordinates *C_R, const isothermal_euler_2d_state *U_L, const isothermal_euler_2d_state *U, const isothermal_euler_2d_state *U_R,
  const isothermal_euler_2d_parameters *P, isothermal_euler_2d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double vt = P->vt;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_momx = (momx + (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  right_reconstruction->reconstruction_momy = (momy + (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
}

static inline isothermal_euler_2d_minmod_reconstruction_2D
create_left_reconstruction()
{
  isothermal_euler_2d_minmod_reconstruction_2D left_reconstruction;

  left_reconstruction.x_reconstruction = isothermal_euler_2d_minmod_x_left_reconstruction;
  left_reconstruction.y_reconstruction = isothermal_euler_2d_minmod_y_left_reconstruction;

  return left_reconstruction;
}

static inline isothermal_euler_2d_minmod_reconstruction_2D
create_right_reconstruction()
{
  isothermal_euler_2d_minmod_reconstruction_2D right_reconstruction;

  right_reconstruction.x_reconstruction = isothermal_euler_2d_minmod_x_right_reconstruction;
  right_reconstruction.y_reconstruction = isothermal_euler_2d_minmod_y_right_reconstruction;

  return right_reconstruction;
}

static inline bool
isothermal_euler_2d_minmod_x_left_reconstruction_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_minmod_reconstruction left_reconstruction;
  isothermal_euler_2d_minmod_x_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_left_reconstruction = left_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_left_reconstruction = left_reconstruction.reconstruction_momy;
  double momy = U->momy;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(momx_left_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_left_reconstruction - momy) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_minmod_y_left_reconstruction_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_minmod_reconstruction left_reconstruction;
  isothermal_euler_2d_minmod_y_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_left_reconstruction = left_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_left_reconstruction = left_reconstruction.reconstruction_momy;
  double momy = U->momy;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(momx_left_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_left_reconstruction - momy) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_minmod_x_right_reconstruction_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_minmod_reconstruction right_reconstruction;
  isothermal_euler_2d_minmod_x_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_right_reconstruction = right_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_right_reconstruction = right_reconstruction.reconstruction_momy;
  double momy = U->momy;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(momx_right_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_right_reconstruction - momy) < 1.0e-8));
}

static inline bool
isothermal_euler_2d_minmod_y_right_reconstruction_consistent(const isothermal_euler_2d_coordinates *C, const isothermal_euler_2d_state *U,
const isothermal_euler_2d_parameters *P)
{
  isothermal_euler_2d_minmod_reconstruction right_reconstruction;
  isothermal_euler_2d_minmod_y_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_right_reconstruction = right_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_right_reconstruction = right_reconstruction.reconstruction_momy;
  double momy = U->momy;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(momx_right_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_right_reconstruction - momy) < 1.0e-8));
}

int
main(int argc, char *argv[])
{
  // Insert simulation drivers here.
  
  return 0;
}
                