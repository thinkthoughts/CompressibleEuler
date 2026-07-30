#include <math.h>
#include <stdlib.h>
#include <stdbool.h>

typedef struct {
  double x;
  double y;
  double z;
} compressible_euler_3d_coordinates;

typedef struct {
  double rho;
  double momx;
  double momy;
  double momz;
  double energy;
} compressible_euler_3d_state;

static inline bool
compressible_euler_3d_state_valid(const compressible_euler_3d_state *U)
{
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;
  
  return (rho > 0.0 && energy > 0.0);
}

typedef struct {
  double gas_gamma;
} compressible_euler_3d_parameters;

static inline bool
compressible_euler_3d_parameters_valid(const compressible_euler_3d_parameters *P)
{
  double gas_gamma = P->gas_gamma;

  return (gas_gamma > 1.0);
}

typedef struct {
  double flux_rho;
  double flux_momx;
  double flux_momy;
  double flux_momz;
  double flux_energy;
} compressible_euler_3d_flux;

typedef struct {
  void (*x_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux);
  void (*y_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux);
  void (*z_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux);
} compressible_euler_3d_fluxes_3D;

static inline void
compressible_euler_3d_x_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  flux->flux_rho = momx;
  flux->flux_momx = (((momx * momx) / rho) + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy *
    momy) / rho) + ((momz * momz) / rho))))));
  flux->flux_momy = ((momx * momy) / rho);
  flux->flux_momz = ((momx * momz) / rho);
  flux->flux_energy = ((energy + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy * momy) / rho) +
    ((momz * momz) / rho)))))) * (momx / rho));
}

static inline void
compressible_euler_3d_y_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  flux->flux_rho = momy;
  flux->flux_momx = ((momy * momx) / rho);
  flux->flux_momy = (((momy * momy) / rho) + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy *
    momy) / rho) + ((momz * momz) / rho))))));
  flux->flux_momz = ((momy * momz) / rho);
  flux->flux_energy = ((energy + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy * momy) / rho) +
    ((momz * momz) / rho)))))) * (momy / rho));
}

static inline void
compressible_euler_3d_z_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_flux *flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  flux->flux_rho = momz;
  flux->flux_momx = ((momz * momx) / rho);
  flux->flux_momy = ((momz * momy) / rho);
  flux->flux_momz = (((momz * momz) / rho) + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy *
    momy) / rho) + ((momz * momz) / rho))))));
  flux->flux_energy = ((energy + ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) + ((momy * momy) / rho) +
    ((momz * momz) / rho)))))) * (momz / rho));
}

static inline compressible_euler_3d_fluxes_3D
create_fluxes()
{
  compressible_euler_3d_fluxes_3D fluxes;

  fluxes.x_flux = compressible_euler_3d_x_flux;
  fluxes.y_flux = compressible_euler_3d_y_flux;
  fluxes.z_flux = compressible_euler_3d_z_flux;
  
  return fluxes;
}

typedef struct {
  double mu1;
  double mu2;
  double mu3;
  double mu4;
  double mu5;
} compressible_euler_3d_wavespeed;

typedef struct {
  void (*x_wavespeed)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed);
  void (*y_wavespeed)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed);
  void (*z_wavespeed)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed);
} compressible_euler_3d_wavespeed_estimate_3D;

static inline void
compressible_euler_3d_x_wavespeed(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  wavespeed->mu1 = ((momx / rho) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
  wavespeed->mu2 = (momx / rho);
  wavespeed->mu3 = (momx / rho);
  wavespeed->mu4 = (momx / rho);
  wavespeed->mu5 = ((momx / rho) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
}

static inline void
compressible_euler_3d_y_wavespeed(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  wavespeed->mu1 = ((momy / rho) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
  wavespeed->mu2 = (momy / rho);
  wavespeed->mu3 = (momy / rho);
  wavespeed->mu4 = (momy / rho);
  wavespeed->mu5 = ((momy / rho) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
}

static inline void
compressible_euler_3d_z_wavespeed(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_wavespeed *wavespeed)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;

  wavespeed->mu1 = ((momz / rho) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
  wavespeed->mu2 = (momz / rho);
  wavespeed->mu3 = (momz / rho);
  wavespeed->mu4 = (momz / rho);
  wavespeed->mu5 = ((momz / rho) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy - (0.5 * (((momx * momx) / rho) +
    ((momy * momy) / rho) + ((momz * momz) / rho)))))) / rho)));
}

static inline compressible_euler_3d_wavespeed_estimate_3D
create_wavespeeds()
{
  compressible_euler_3d_wavespeed_estimate_3D wavespeed_estimate;

  wavespeed_estimate.x_wavespeed = compressible_euler_3d_x_wavespeed;
  wavespeed_estimate.y_wavespeed = compressible_euler_3d_y_wavespeed;
  wavespeed_estimate.z_wavespeed = compressible_euler_3d_z_wavespeed;
  
  return wavespeed_estimate;
}

typedef struct {
  double rho_x;
  double momx_x;
  double momy_x;
  double momz_x;
  double energy_x;
  double rho_y;
  double momx_y;
  double momy_y;
  double momz_y;
  double energy_y;
  double rho_z;
  double momx_z;
  double momy_z;
  double momz_z;
  double energy_z;
} compressible_euler_3d_gradient;

typedef struct {
  double diffusive_flux_rho;
  double diffusive_flux_momx;
  double diffusive_flux_momy;
  double diffusive_flux_momz;
  double diffusive_flux_energy;
} compressible_euler_3d_diffusive_flux;

typedef struct {
  void (*x_diffusive_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *flux);
  void (*y_diffusive_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *flux);
  void (*z_diffusive_flux)(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
    const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *flux);
} compressible_euler_3d_diffusive_fluxes_3D;

static inline void
compressible_euler_3d_x_diffusive_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;
  double rho_x = DU->rho_x;
  double momx_x = DU->momx_x;
  double momy_x = DU->momy_x;
  double momz_x = DU->momz_x;
  double energy_x = DU->energy_x;
  double rho_y = DU->rho_y;
  double momx_y = DU->momx_y;
  double momy_y = DU->momy_y;
  double momz_y = DU->momz_y;
  double energy_y = DU->energy_y;
  double rho_z = DU->rho_z;
  double momx_z = DU->momx_z;
  double momy_z = DU->momy_z;
  double momz_z = DU->momz_z;
  double energy_z = DU->energy_z;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_momx = 0.0;
  diffusive_flux->diffusive_flux_momy = 0.0;
  diffusive_flux->diffusive_flux_momz = 0.0;
  diffusive_flux->diffusive_flux_energy = 0.0;
}

static inline void
compressible_euler_3d_y_diffusive_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;
  double rho_x = DU->rho_x;
  double momx_x = DU->momx_x;
  double momy_x = DU->momy_x;
  double momz_x = DU->momz_x;
  double energy_x = DU->energy_x;
  double rho_y = DU->rho_y;
  double momx_y = DU->momx_y;
  double momy_y = DU->momy_y;
  double momz_y = DU->momz_y;
  double energy_y = DU->energy_y;
  double rho_z = DU->rho_z;
  double momx_z = DU->momx_z;
  double momy_z = DU->momy_z;
  double momz_z = DU->momz_z;
  double energy_z = DU->energy_z;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_momx = 0.0;
  diffusive_flux->diffusive_flux_momy = 0.0;
  diffusive_flux->diffusive_flux_momz = 0.0;
  diffusive_flux->diffusive_flux_energy = 0.0;
}

static inline void
compressible_euler_3d_z_diffusive_flux(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_parameters *P,
  const compressible_euler_3d_state *U, compressible_euler_3d_gradient *DU, compressible_euler_3d_diffusive_flux *diffusive_flux)
{
  double x = C->x;
  double y = C->y;
  double z = C->z;
  double gas_gamma = P->gas_gamma;
  double rho = U->rho;
  double momx = U->momx;
  double momy = U->momy;
  double momz = U->momz;
  double energy = U->energy;
  double rho_x = DU->rho_x;
  double momx_x = DU->momx_x;
  double momy_x = DU->momy_x;
  double momz_x = DU->momz_x;
  double energy_x = DU->energy_x;
  double rho_y = DU->rho_y;
  double momx_y = DU->momx_y;
  double momy_y = DU->momy_y;
  double momz_y = DU->momz_y;
  double energy_y = DU->energy_y;
  double rho_z = DU->rho_z;
  double momx_z = DU->momx_z;
  double momy_z = DU->momy_z;
  double momz_z = DU->momz_z;
  double energy_z = DU->energy_z;

  diffusive_flux->diffusive_flux_rho = 0.0;
  diffusive_flux->diffusive_flux_momx = 0.0;
  diffusive_flux->diffusive_flux_momy = 0.0;
  diffusive_flux->diffusive_flux_momz = 0.0;
  diffusive_flux->diffusive_flux_energy = 0.0;
}

static inline compressible_euler_3d_diffusive_fluxes_3D
create_diffusive_fluxes()
{
  compressible_euler_3d_diffusive_fluxes_3D diffusive_fluxes;

  diffusive_fluxes.x_diffusive_flux = compressible_euler_3d_x_diffusive_flux;
  diffusive_fluxes.y_diffusive_flux = compressible_euler_3d_y_diffusive_flux;
  diffusive_fluxes.z_diffusive_flux = compressible_euler_3d_z_diffusive_flux;
  
  return diffusive_fluxes;
}

typedef struct {
  double wave_rho;
  double wave_momx;
  double wave_momy;
  double wave_momz;
  double wave_energy;
} compressible_euler_3d_lax_friedrichs_wave;

typedef struct {
  compressible_euler_3d_lax_friedrichs_wave wave1;
  compressible_euler_3d_lax_friedrichs_wave wave2;
} compressible_euler_3d_lax_friedrichs_wave_family;

typedef struct {
  void (*x_wave_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family);
  void (*y_wave_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family);
  void (*z_wave_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family);
} compressible_euler_3d_lax_friedrichs_waves_3D;

static inline void
compressible_euler_3d_lax_friedrichs_x_wave_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((momx_R - momx_L) / fmax(fmax(fabs(((momx_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momx = (0.5 * ((momx_R - momx_L) - (((((momx_R * momx_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momx_L * momx_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momy = (0.5 * ((momy_R - momy_L) - ((((momx_R * momy_R) / rho_R) - ((momx_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momz = (0.5 * ((momz_R - momz_L) - ((((momx_R * momz_R) / rho_R) - ((momx_L * momz_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_energy = (0.5 * ((energy_R - energy_L) - ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momx_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momx_L / rho_L))) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((momx_R - momx_L) / fmax(fmax(fabs(((momx_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momx = (0.5 * ((momx_R - momx_L) + (((((momx_R * momx_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momx_L * momx_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momy = (0.5 * ((momy_R - momy_L) + ((((momx_R * momy_R) / rho_R) - ((momx_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momz = (0.5 * ((momz_R - momz_L) + ((((momx_R * momz_R) / rho_R) - ((momx_L * momz_L) /
    rho_L)) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_energy = (0.5 * ((energy_R - energy_L) + ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momx_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momx_L / rho_L))) / fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momx_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
}

static inline void
compressible_euler_3d_lax_friedrichs_y_wave_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((momy_R - momy_L) / fmax(fmax(fabs(((momy_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momx = (0.5 * ((momx_R - momx_L) - ((((momy_R * momx_R) / rho_R) - ((momy_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momy = (0.5 * ((momy_R - momy_L) - (((((momy_R * momy_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momy_L * momy_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momz = (0.5 * ((momz_R - momz_L) - ((((momy_R * momz_R) / rho_R) - ((momy_L * momz_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_energy = (0.5 * ((energy_R - energy_L) - ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momy_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momy_L / rho_L))) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((momy_R - momy_L) / fmax(fmax(fabs(((momy_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momx = (0.5 * ((momx_R - momx_L) + ((((momy_R * momx_R) / rho_R) - ((momy_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momy = (0.5 * ((momy_R - momy_L) + (((((momy_R * momy_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momy_L * momy_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momz = (0.5 * ((momz_R - momz_L) + ((((momy_R * momz_R) / rho_R) - ((momy_L * momz_L) /
    rho_L)) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_energy = (0.5 * ((energy_R - energy_L) + ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momy_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momy_L / rho_L))) / fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momy_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
}

static inline void
compressible_euler_3d_lax_friedrichs_z_wave_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_wave_family *wave_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  wave_family->wave1.wave_rho = (0.5 * ((rho_R - rho_L) - ((momz_R - momz_L) / fmax(fmax(fabs(((momz_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momx = (0.5 * ((momx_R - momx_L) - ((((momz_R * momx_R) / rho_R) - ((momz_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momy = (0.5 * ((momy_R - momy_L) - ((((momz_R * momy_R) / rho_R) - ((momz_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_momz = (0.5 * ((momz_R - momz_L) - (((((momz_R * momz_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momz_L * momz_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave1.wave_energy = (0.5 * ((energy_R - energy_L) - ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momz_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momz_L / rho_L))) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));

  wave_family->wave2.wave_rho = (0.5 * ((rho_R - rho_L) + ((momz_R - momz_L) / fmax(fmax(fabs(((momz_L / rho_L) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) /
    rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) /
    rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 *
    (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))),
    fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) +
    ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momx = (0.5 * ((momx_R - momx_L) + ((((momz_R * momx_R) / rho_R) - ((momz_L * momx_L) /
    rho_L)) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momy = (0.5 * ((momy_R - momy_L) + ((((momz_R * momy_R) / rho_R) - ((momz_L * momy_L) /
    rho_L)) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L *
    momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L /
    rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R *
    momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_momz = (0.5 * ((momz_R - momz_L) + (((((momz_R * momz_R) / rho_R) + ((gas_gamma - 1.0) *
    (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) -
    (((momz_L * momz_L) / rho_L) + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L *
    momy_L) / rho_L) + ((momz_L * momz_L) / rho_L))))))) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
  wave_family->wave2.wave_energy = (0.5 * ((energy_R - energy_L) + ((((energy_R + ((gas_gamma - 1.0) * (energy_R - (0.5
    * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) * (momz_R / rho_R))
    - ((energy_L + ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) +
    ((momz_L * momz_L) / rho_L)))))) * (momz_L / rho_L))) / fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma *
    ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L *
    momz_L) / rho_L)))))) / rho_L)))), fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5
    * (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))),
    fmax(fabs(((momz_R / rho_R) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) /
    rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) +
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))))))));
}

static inline compressible_euler_3d_lax_friedrichs_waves_3D
create_waves()
{
  compressible_euler_3d_lax_friedrichs_waves_3D waves;

  waves.x_wave_family = compressible_euler_3d_lax_friedrichs_x_wave_family;
  waves.y_wave_family = compressible_euler_3d_lax_friedrichs_y_wave_family;
  waves.z_wave_family = compressible_euler_3d_lax_friedrichs_z_wave_family;
  
  return waves;
}

static inline bool
compressible_euler_3d_lax_friedrichs_x_waves_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_x_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double momx_wave1 = wave_family.wave1.wave_momx;
  double momx_wave2 = wave_family.wave2.wave_momx;
  double momy_wave1 = wave_family.wave1.wave_momy;
  double momy_wave2 = wave_family.wave2.wave_momy;
  double momz_wave1 = wave_family.wave1.wave_momz;
  double momz_wave2 = wave_family.wave2.wave_momz;
  double energy_wave1 = wave_family.wave1.wave_energy;
  double energy_wave2 = wave_family.wave2.wave_energy;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(momx_wave1) < 1.0e-8) && (fabs(momx_wave2) < 1.0e-8) &&
    (fabs(momy_wave1) < 1.0e-8) && (fabs(momy_wave2) < 1.0e-8) &&
    (fabs(momz_wave1) < 1.0e-8) && (fabs(momz_wave2) < 1.0e-8) &&
    (fabs(energy_wave1) < 1.0e-8) && (fabs(energy_wave2) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_y_waves_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_y_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double momx_wave1 = wave_family.wave1.wave_momx;
  double momx_wave2 = wave_family.wave2.wave_momx;
  double momy_wave1 = wave_family.wave1.wave_momy;
  double momy_wave2 = wave_family.wave2.wave_momy;
  double momz_wave1 = wave_family.wave1.wave_momz;
  double momz_wave2 = wave_family.wave2.wave_momz;
  double energy_wave1 = wave_family.wave1.wave_energy;
  double energy_wave2 = wave_family.wave2.wave_energy;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(momx_wave1) < 1.0e-8) && (fabs(momx_wave2) < 1.0e-8) &&
    (fabs(momy_wave1) < 1.0e-8) && (fabs(momy_wave2) < 1.0e-8) &&
    (fabs(momz_wave1) < 1.0e-8) && (fabs(momz_wave2) < 1.0e-8) &&
    (fabs(energy_wave1) < 1.0e-8) && (fabs(energy_wave2) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_z_waves_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_z_wave_family(C, C, U, U, P, &wave_family);

  double rho_wave1 = wave_family.wave1.wave_rho;
  double rho_wave2 = wave_family.wave2.wave_rho;
  double momx_wave1 = wave_family.wave1.wave_momx;
  double momx_wave2 = wave_family.wave2.wave_momx;
  double momy_wave1 = wave_family.wave1.wave_momy;
  double momy_wave2 = wave_family.wave2.wave_momy;
  double momz_wave1 = wave_family.wave1.wave_momz;
  double momz_wave2 = wave_family.wave2.wave_momz;
  double energy_wave1 = wave_family.wave1.wave_energy;
  double energy_wave2 = wave_family.wave2.wave_energy;

  return ((fabs(rho_wave1) < 1.0e-8) && (fabs(rho_wave2) < 1.0e-8) &&
    (fabs(momx_wave1) < 1.0e-8) && (fabs(momx_wave2) < 1.0e-8) &&
    (fabs(momy_wave1) < 1.0e-8) && (fabs(momy_wave2) < 1.0e-8) &&
    (fabs(momz_wave1) < 1.0e-8) && (fabs(momz_wave2) < 1.0e-8) &&
    (fabs(energy_wave1) < 1.0e-8) && (fabs(energy_wave2) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_x_waves_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;

  double rho_jump = rho_R - rho_L;
  double momx_jump = momx_R - momx_L;
  double momy_jump = momy_R - momy_L;
  double momz_jump = momz_R - momz_L;
  double energy_jump = energy_R - energy_L;

  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double momx_wave_sum = wave_family.wave1.wave_momx + wave_family.wave2.wave_momx;
  double momy_wave_sum = wave_family.wave1.wave_momy + wave_family.wave2.wave_momy;
  double momz_wave_sum = wave_family.wave1.wave_momz + wave_family.wave2.wave_momz;
  double energy_wave_sum = wave_family.wave1.wave_energy + wave_family.wave2.wave_energy;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(momx_jump - momx_wave_sum) < 1.0e-8) && (fabs(momy_jump -
    momy_wave_sum) < 1.0e-8) && (fabs(momz_jump - momz_wave_sum) < 1.0e-8) && (fabs(energy_jump - energy_wave_sum) <
    1.0e-8);
}

static inline bool
compressible_euler_3d_lax_friedrichs_y_waves_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;

  double rho_jump = rho_R - rho_L;
  double momx_jump = momx_R - momx_L;
  double momy_jump = momy_R - momy_L;
  double momz_jump = momz_R - momz_L;
  double energy_jump = energy_R - energy_L;

  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double momx_wave_sum = wave_family.wave1.wave_momx + wave_family.wave2.wave_momx;
  double momy_wave_sum = wave_family.wave1.wave_momy + wave_family.wave2.wave_momy;
  double momz_wave_sum = wave_family.wave1.wave_momz + wave_family.wave2.wave_momz;
  double energy_wave_sum = wave_family.wave1.wave_energy + wave_family.wave2.wave_energy;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(momx_jump - momx_wave_sum) < 1.0e-8) && (fabs(momy_jump -
    momy_wave_sum) < 1.0e-8) && (fabs(momz_jump - momz_wave_sum) < 1.0e-8) && (fabs(energy_jump - energy_wave_sum) <
    1.0e-8);
}

static inline bool
compressible_euler_3d_lax_friedrichs_z_waves_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;

  double rho_jump = rho_R - rho_L;
  double momx_jump = momx_R - momx_L;
  double momy_jump = momy_R - momy_L;
  double momz_jump = momz_R - momz_L;
  double energy_jump = energy_R - energy_L;

  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_z_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  double rho_wave_sum = wave_family.wave1.wave_rho + wave_family.wave2.wave_rho;
  double momx_wave_sum = wave_family.wave1.wave_momx + wave_family.wave2.wave_momx;
  double momy_wave_sum = wave_family.wave1.wave_momy + wave_family.wave2.wave_momy;
  double momz_wave_sum = wave_family.wave1.wave_momz + wave_family.wave2.wave_momz;
  double energy_wave_sum = wave_family.wave1.wave_energy + wave_family.wave2.wave_energy;

  return (fabs(rho_jump - rho_wave_sum) < 1.0e-8) && (fabs(momx_jump - momx_wave_sum) < 1.0e-8) && (fabs(momy_jump -
    momy_wave_sum) < 1.0e-8) && (fabs(momz_jump - momz_wave_sum) < 1.0e-8) && (fabs(energy_jump - energy_wave_sum) <
    1.0e-8);
}

typedef struct {
  double speed1;
  double speed2;
} compressible_euler_3d_lax_friedrichs_speed_family;

typedef struct {
  void (*x_speed_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family);
  void (*y_speed_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family);
  void (*z_speed_family)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family);
} compressible_euler_3d_lax_friedrichs_speeds_3D;

static inline void
compressible_euler_3d_lax_friedrichs_x_speed_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  speed_family->speed1 = -(fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R)))))));
  speed_family->speed2 = fmax(fmax(fabs(((momx_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momx_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momx_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momx_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R))))));
}

static inline void
compressible_euler_3d_lax_friedrichs_y_speed_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  speed_family->speed1 = -(fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R)))))));
  speed_family->speed2 = fmax(fmax(fabs(((momy_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momy_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momy_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momy_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R))))));
}

static inline void
compressible_euler_3d_lax_friedrichs_z_speed_family(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_speed_family *speed_family)
{
  double x_L = C_L->x;
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  speed_family->speed1 = -(fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R)))))));
  speed_family->speed2 = fmax(fmax(fabs(((momz_L / rho_L) - sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 *
    (((momx_L * momx_L) / rho_L) + ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L)))),
    fabs(((momz_L / rho_L) + sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_L - (0.5 * (((momx_L * momx_L) / rho_L) +
    ((momy_L * momy_L) / rho_L) + ((momz_L * momz_L) / rho_L)))))) / rho_L))))), fmax(fabs(((momz_R / rho_R) -
    sqrt(((gas_gamma * ((gas_gamma - 1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) /
    rho_R) + ((momz_R * momz_R) / rho_R)))))) / rho_R)))), fabs(((momz_R / rho_R) + sqrt(((gas_gamma * ((gas_gamma -
    1.0) * (energy_R - (0.5 * (((momx_R * momx_R) / rho_R) + ((momy_R * momy_R) / rho_R) + ((momz_R * momz_R) /
    rho_R)))))) / rho_R))))));
}

static inline compressible_euler_3d_lax_friedrichs_speeds_3D
create_speeds()
{
  compressible_euler_3d_lax_friedrichs_speeds_3D speeds;

  speeds.x_speed_family = compressible_euler_3d_lax_friedrichs_x_speed_family;
  speeds.y_speed_family = compressible_euler_3d_lax_friedrichs_y_speed_family;
  speeds.z_speed_family = compressible_euler_3d_lax_friedrichs_z_speed_family;

  return speeds;
}

typedef struct {
  double fluctuation_rho;
  double fluctuation_momx;
  double fluctuation_momy;
  double fluctuation_momz;
  double fluctuation_energy;
} compressible_euler_3d_lax_friedrichs_fluctuation;

typedef struct {
  void (*x_fluctuation)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *fluctuation);
  void (*y_fluctuation)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *fluctuation);
  void (*z_fluctuation)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *fluctuation);
} compressible_euler_3d_lax_friedrichs_fluctuations_3D;

static inline void
compressible_euler_3d_lax_friedrichs_x_left_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *left_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmin(speed_family.speed2, 0.0));
}

static inline void
compressible_euler_3d_lax_friedrichs_y_left_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *left_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_y_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmin(speed_family.speed2, 0.0));
}

static inline void
compressible_euler_3d_lax_friedrichs_z_left_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *left_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_z_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_z_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  left_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmin(speed_family.speed2, 0.0));

  left_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmin(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmin(speed_family.speed2, 0.0));
}

static inline void
compressible_euler_3d_lax_friedrichs_x_right_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *right_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_x_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_x_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmax(speed_family.speed2, 0.0));
}

static inline void
compressible_euler_3d_lax_friedrichs_y_right_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *right_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_y_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_y_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmax(speed_family.speed2, 0.0));
}

static inline void
compressible_euler_3d_lax_friedrichs_z_right_fluctuation(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_lax_friedrichs_fluctuation *right_fluctuation)
{
  compressible_euler_3d_lax_friedrichs_wave_family wave_family;
  compressible_euler_3d_lax_friedrichs_z_wave_family(C_L, C_R, U_L, U_R, P, &wave_family);

  compressible_euler_3d_lax_friedrichs_speed_family speed_family;
  compressible_euler_3d_lax_friedrichs_z_speed_family(C_L, C_R, U_L, U_R, P, &speed_family);

  right_fluctuation->fluctuation_rho = 
    (wave_family.wave1.wave_rho * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_rho * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momx = 
    (wave_family.wave1.wave_momx * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momx * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momy = 
    (wave_family.wave1.wave_momy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momy * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_momz = 
    (wave_family.wave1.wave_momz * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_momz * fmax(speed_family.speed2, 0.0));

  right_fluctuation->fluctuation_energy = 
    (wave_family.wave1.wave_energy * fmax(speed_family.speed1, 0.0)) + 
    (wave_family.wave2.wave_energy * fmax(speed_family.speed2, 0.0));
}

static inline compressible_euler_3d_lax_friedrichs_fluctuations_3D
create_left_fluctuations()
{
  compressible_euler_3d_lax_friedrichs_fluctuations_3D left_fluctuations;

  left_fluctuations.x_fluctuation = compressible_euler_3d_lax_friedrichs_x_left_fluctuation;
  left_fluctuations.y_fluctuation = compressible_euler_3d_lax_friedrichs_y_left_fluctuation;
  left_fluctuations.z_fluctuation = compressible_euler_3d_lax_friedrichs_z_left_fluctuation;

  return left_fluctuations;
}

static inline compressible_euler_3d_lax_friedrichs_fluctuations_3D
create_right_fluctuations()
{
  compressible_euler_3d_lax_friedrichs_fluctuations_3D right_fluctuations;

  right_fluctuations.x_fluctuation = compressible_euler_3d_lax_friedrichs_x_right_fluctuation;
  right_fluctuations.y_fluctuation = compressible_euler_3d_lax_friedrichs_y_right_fluctuation;
  right_fluctuations.z_fluctuation = compressible_euler_3d_lax_friedrichs_z_right_fluctuation;

  return right_fluctuations;
}

static inline bool
compressible_euler_3d_lax_friedrichs_x_left_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_x_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double momx_left_fluctuation = left_fluctuation.fluctuation_momx;
  double momy_left_fluctuation = left_fluctuation.fluctuation_momy;
  double momz_left_fluctuation = left_fluctuation.fluctuation_momz;
  double energy_left_fluctuation = left_fluctuation.fluctuation_energy;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(momx_left_fluctuation) < 1.0e-8) &&
    (fabs(momy_left_fluctuation) < 1.0e-8) && (fabs(momz_left_fluctuation) < 1.0e-8) && (fabs(energy_left_fluctuation) <
    1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_y_left_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_y_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double momx_left_fluctuation = left_fluctuation.fluctuation_momx;
  double momy_left_fluctuation = left_fluctuation.fluctuation_momy;
  double momz_left_fluctuation = left_fluctuation.fluctuation_momz;
  double energy_left_fluctuation = left_fluctuation.fluctuation_energy;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(momx_left_fluctuation) < 1.0e-8) &&
    (fabs(momy_left_fluctuation) < 1.0e-8) && (fabs(momz_left_fluctuation) < 1.0e-8) && (fabs(energy_left_fluctuation) <
    1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_z_left_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_z_left_fluctuation(C, C, U, U, P, &left_fluctuation);

  double rho_left_fluctuation = left_fluctuation.fluctuation_rho;
  double momx_left_fluctuation = left_fluctuation.fluctuation_momx;
  double momy_left_fluctuation = left_fluctuation.fluctuation_momy;
  double momz_left_fluctuation = left_fluctuation.fluctuation_momz;
  double energy_left_fluctuation = left_fluctuation.fluctuation_energy;

  return ((fabs(rho_left_fluctuation) < 1.0e-8) && (fabs(momx_left_fluctuation) < 1.0e-8) &&
    (fabs(momy_left_fluctuation) < 1.0e-8) && (fabs(momz_left_fluctuation) < 1.0e-8) && (fabs(energy_left_fluctuation) <
    1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_x_right_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_x_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double momx_right_fluctuation = right_fluctuation.fluctuation_momx;
  double momy_right_fluctuation = right_fluctuation.fluctuation_momy;
  double momz_right_fluctuation = right_fluctuation.fluctuation_momz;
  double energy_right_fluctuation = right_fluctuation.fluctuation_energy;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(momx_right_fluctuation) < 1.0e-8) &&
    (fabs(momy_right_fluctuation) < 1.0e-8) && (fabs(momz_right_fluctuation) < 1.0e-8) &&
    (fabs(energy_right_fluctuation) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_y_right_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_y_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double momx_right_fluctuation = right_fluctuation.fluctuation_momx;
  double momy_right_fluctuation = right_fluctuation.fluctuation_momy;
  double momz_right_fluctuation = right_fluctuation.fluctuation_momz;
  double energy_right_fluctuation = right_fluctuation.fluctuation_energy;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(momx_right_fluctuation) < 1.0e-8) &&
    (fabs(momy_right_fluctuation) < 1.0e-8) && (fabs(momz_right_fluctuation) < 1.0e-8) &&
    (fabs(energy_right_fluctuation) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_z_right_fluctuations_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
  const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_z_right_fluctuation(C, C, U, U, P, &right_fluctuation);

  double rho_right_fluctuation = right_fluctuation.fluctuation_rho;
  double momx_right_fluctuation = right_fluctuation.fluctuation_momx;
  double momy_right_fluctuation = right_fluctuation.fluctuation_momy;
  double momz_right_fluctuation = right_fluctuation.fluctuation_momz;
  double energy_right_fluctuation = right_fluctuation.fluctuation_energy;

  return ((fabs(rho_right_fluctuation) < 1.0e-8) && (fabs(momx_right_fluctuation) < 1.0e-8) &&
    (fabs(momy_right_fluctuation) < 1.0e-8) && (fabs(momz_right_fluctuation) < 1.0e-8) &&
    (fabs(energy_right_fluctuation) < 1.0e-8));
}

static inline bool
compressible_euler_3d_lax_friedrichs_x_fluctuations_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_flux left_flux;
  compressible_euler_3d_x_flux(C_L, P, U_L, &left_flux);

  compressible_euler_3d_flux right_flux;
  compressible_euler_3d_x_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double momx_flux_jump = right_flux.flux_momx - left_flux.flux_momx;
  double momy_flux_jump = right_flux.flux_momy - left_flux.flux_momy;
  double momz_flux_jump = right_flux.flux_momz - left_flux.flux_momz;
  double energy_flux_jump = right_flux.flux_energy - left_flux.flux_energy;

  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_x_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_x_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double momx_fluctuation_sum = left_fluctuation.fluctuation_momx + right_fluctuation.fluctuation_momx;
  double momy_fluctuation_sum = left_fluctuation.fluctuation_momy + right_fluctuation.fluctuation_momy;
  double momz_fluctuation_sum = left_fluctuation.fluctuation_momz + right_fluctuation.fluctuation_momz;
  double energy_fluctuation_sum = left_fluctuation.fluctuation_energy + right_fluctuation.fluctuation_energy;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(momx_flux_jump - momx_fluctuation_sum) < 1.0e-8)
    && (fabs(momy_flux_jump - momy_fluctuation_sum) < 1.0e-8) && (fabs(momz_flux_jump - momz_fluctuation_sum) < 1.0e-8)
    && (fabs(energy_flux_jump - energy_fluctuation_sum) < 1.0e-8);
}

static inline bool
compressible_euler_3d_lax_friedrichs_y_fluctuations_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_flux left_flux;
  compressible_euler_3d_y_flux(C_L, P, U_L, &left_flux);

  compressible_euler_3d_flux right_flux;
  compressible_euler_3d_y_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double momx_flux_jump = right_flux.flux_momx - left_flux.flux_momx;
  double momy_flux_jump = right_flux.flux_momy - left_flux.flux_momy;
  double momz_flux_jump = right_flux.flux_momz - left_flux.flux_momz;
  double energy_flux_jump = right_flux.flux_energy - left_flux.flux_energy;

  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_y_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_y_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double momx_fluctuation_sum = left_fluctuation.fluctuation_momx + right_fluctuation.fluctuation_momx;
  double momy_fluctuation_sum = left_fluctuation.fluctuation_momy + right_fluctuation.fluctuation_momy;
  double momz_fluctuation_sum = left_fluctuation.fluctuation_momz + right_fluctuation.fluctuation_momz;
  double energy_fluctuation_sum = left_fluctuation.fluctuation_energy + right_fluctuation.fluctuation_energy;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(momx_flux_jump - momx_fluctuation_sum) < 1.0e-8)
    && (fabs(momy_flux_jump - momy_fluctuation_sum) < 1.0e-8) && (fabs(momz_flux_jump - momz_fluctuation_sum) < 1.0e-8)
    && (fabs(energy_flux_jump - energy_fluctuation_sum) < 1.0e-8);
}

static inline bool
compressible_euler_3d_lax_friedrichs_z_fluctuations_valid(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C_R,
  const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U_R, const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_flux left_flux;
  compressible_euler_3d_z_flux(C_L, P, U_L, &left_flux);

  compressible_euler_3d_flux right_flux;
  compressible_euler_3d_z_flux(C_R, P, U_R, &right_flux);

  double rho_flux_jump = right_flux.flux_rho - left_flux.flux_rho;
  double momx_flux_jump = right_flux.flux_momx - left_flux.flux_momx;
  double momy_flux_jump = right_flux.flux_momy - left_flux.flux_momy;
  double momz_flux_jump = right_flux.flux_momz - left_flux.flux_momz;
  double energy_flux_jump = right_flux.flux_energy - left_flux.flux_energy;

  compressible_euler_3d_lax_friedrichs_fluctuation left_fluctuation;
  compressible_euler_3d_lax_friedrichs_z_left_fluctuation(C_L, C_R, U_L, U_R, P, &left_fluctuation);

  compressible_euler_3d_lax_friedrichs_fluctuation right_fluctuation;
  compressible_euler_3d_lax_friedrichs_z_right_fluctuation(C_L, C_R, U_L, U_R, P, &right_fluctuation);

  double rho_fluctuation_sum = left_fluctuation.fluctuation_rho + right_fluctuation.fluctuation_rho;
  double momx_fluctuation_sum = left_fluctuation.fluctuation_momx + right_fluctuation.fluctuation_momx;
  double momy_fluctuation_sum = left_fluctuation.fluctuation_momy + right_fluctuation.fluctuation_momy;
  double momz_fluctuation_sum = left_fluctuation.fluctuation_momz + right_fluctuation.fluctuation_momz;
  double energy_fluctuation_sum = left_fluctuation.fluctuation_energy + right_fluctuation.fluctuation_energy;

  return (fabs(rho_flux_jump - rho_fluctuation_sum) < 1.0e-8) && (fabs(momx_flux_jump - momx_fluctuation_sum) < 1.0e-8)
    && (fabs(momy_flux_jump - momy_fluctuation_sum) < 1.0e-8) && (fabs(momz_flux_jump - momz_fluctuation_sum) < 1.0e-8)
    && (fabs(energy_flux_jump - energy_fluctuation_sum) < 1.0e-8);
}

typedef struct {
  double reconstruction_rho;
  double reconstruction_momx;
  double reconstruction_momy;
  double reconstruction_momz;
  double reconstruction_energy;
} compressible_euler_3d_minmod_reconstruction;

typedef struct {
  void (*x_reconstruction)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *reconstruction);
  void (*y_reconstruction)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *reconstruction);
  void (*z_reconstruction)(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C, const compressible_euler_3d_coordinates *C_R,
    const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
    const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *reconstruction);
} compressible_euler_3d_minmod_reconstruction_3D;

static inline void
compressible_euler_3d_minmod_x_left_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_momx = (momx - (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  left_reconstruction->reconstruction_momy = (momy - (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  left_reconstruction->reconstruction_momz = (momz - (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  left_reconstruction->reconstruction_energy = (energy - (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline void
compressible_euler_3d_minmod_y_left_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_momx = (momx - (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  left_reconstruction->reconstruction_momy = (momy - (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  left_reconstruction->reconstruction_momz = (momz - (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  left_reconstruction->reconstruction_energy = (energy - (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline void
compressible_euler_3d_minmod_z_left_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *left_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  left_reconstruction->reconstruction_rho = (rho - (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  left_reconstruction->reconstruction_momx = (momx - (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  left_reconstruction->reconstruction_momy = (momy - (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  left_reconstruction->reconstruction_momz = (momz - (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  left_reconstruction->reconstruction_energy = (energy - (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline void
compressible_euler_3d_minmod_x_right_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_momx = (momx + (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  right_reconstruction->reconstruction_momy = (momy + (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  right_reconstruction->reconstruction_momz = (momz + (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  right_reconstruction->reconstruction_energy = (energy + (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline void
compressible_euler_3d_minmod_y_right_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_momx = (momx + (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  right_reconstruction->reconstruction_momy = (momy + (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  right_reconstruction->reconstruction_momz = (momz + (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  right_reconstruction->reconstruction_energy = (energy + (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline void
compressible_euler_3d_minmod_z_right_reconstruction(const compressible_euler_3d_coordinates *C_L, const compressible_euler_3d_coordinates *C,
  const compressible_euler_3d_coordinates *C_R, const compressible_euler_3d_state *U_L, const compressible_euler_3d_state *U, const compressible_euler_3d_state *U_R,
  const compressible_euler_3d_parameters *P, compressible_euler_3d_minmod_reconstruction *right_reconstruction)
{
  double x_L = C_L->x;
  double x = C->x; 
  double x_R = C_R->x;
  double y_L = C_L->y;
  double y = C->y; 
  double y_R = C_R->y;
  double z_L = C_L->z;
  double z = C->z; 
  double z_R = C_R->z;
  double rho_L = U_L->rho;
  double rho = U->rho;
  double rho_R = U_R->rho;
  double momx_L = U_L->momx;
  double momx = U->momx;
  double momx_R = U_R->momx;
  double momy_L = U_L->momy;
  double momy = U->momy;
  double momy_R = U_R->momy;
  double momz_L = U_L->momz;
  double momz = U->momz;
  double momz_R = U_R->momz;
  double energy_L = U_L->energy;
  double energy = U->energy;
  double energy_R = U_R->energy;
  double gas_gamma = P->gas_gamma;

  right_reconstruction->reconstruction_rho = (rho + (0.5 * (fmax(0.0, fmin((rho - rho_L), (rho_R - rho))) + fmin(0.0,
    fmax((rho - rho_L), (rho_R - rho))))));
  right_reconstruction->reconstruction_momx = (momx + (0.5 * (fmax(0.0, fmin((momx - momx_L), (momx_R - momx))) +
    fmin(0.0, fmax((momx - momx_L), (momx_R - momx))))));
  right_reconstruction->reconstruction_momy = (momy + (0.5 * (fmax(0.0, fmin((momy - momy_L), (momy_R - momy))) +
    fmin(0.0, fmax((momy - momy_L), (momy_R - momy))))));
  right_reconstruction->reconstruction_momz = (momz + (0.5 * (fmax(0.0, fmin((momz - momz_L), (momz_R - momz))) +
    fmin(0.0, fmax((momz - momz_L), (momz_R - momz))))));
  right_reconstruction->reconstruction_energy = (energy + (0.5 * (fmax(0.0, fmin((energy - energy_L), (energy_R -
    energy))) + fmin(0.0, fmax((energy - energy_L), (energy_R - energy))))));
}

static inline compressible_euler_3d_minmod_reconstruction_3D
create_left_reconstruction()
{
  compressible_euler_3d_minmod_reconstruction_3D left_reconstruction;

  left_reconstruction.x_reconstruction = compressible_euler_3d_minmod_x_left_reconstruction;
  left_reconstruction.y_reconstruction = compressible_euler_3d_minmod_y_left_reconstruction;
  left_reconstruction.z_reconstruction = compressible_euler_3d_minmod_z_left_reconstruction;

  return left_reconstruction;
}

static inline compressible_euler_3d_minmod_reconstruction_3D
create_right_reconstruction()
{
  compressible_euler_3d_minmod_reconstruction_3D right_reconstruction;

  right_reconstruction.x_reconstruction = compressible_euler_3d_minmod_x_right_reconstruction;
  right_reconstruction.y_reconstruction = compressible_euler_3d_minmod_y_right_reconstruction;
  right_reconstruction.z_reconstruction = compressible_euler_3d_minmod_z_right_reconstruction;

  return right_reconstruction;
}

static inline bool
compressible_euler_3d_minmod_x_left_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction left_reconstruction;
  compressible_euler_3d_minmod_x_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_left_reconstruction = left_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_left_reconstruction = left_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_left_reconstruction = left_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_left_reconstruction = left_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(momx_left_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_left_reconstruction - momy) < 1.0e-8) && (fabs(momz_left_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_left_reconstruction - energy) < 1.0e-8));
}

static inline bool
compressible_euler_3d_minmod_y_left_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction left_reconstruction;
  compressible_euler_3d_minmod_y_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_left_reconstruction = left_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_left_reconstruction = left_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_left_reconstruction = left_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_left_reconstruction = left_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(momx_left_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_left_reconstruction - momy) < 1.0e-8) && (fabs(momz_left_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_left_reconstruction - energy) < 1.0e-8));
}

static inline bool
compressible_euler_3d_minmod_z_left_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction left_reconstruction;
  compressible_euler_3d_minmod_z_left_reconstruction(C, C, C, U, U, U, P, &left_reconstruction);

  double rho_left_reconstruction = left_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_left_reconstruction = left_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_left_reconstruction = left_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_left_reconstruction = left_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_left_reconstruction = left_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_left_reconstruction - rho) < 1.0e-8) && (fabs(momx_left_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_left_reconstruction - momy) < 1.0e-8) && (fabs(momz_left_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_left_reconstruction - energy) < 1.0e-8));
}

static inline bool
compressible_euler_3d_minmod_x_right_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction right_reconstruction;
  compressible_euler_3d_minmod_x_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_right_reconstruction = right_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_right_reconstruction = right_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_right_reconstruction = right_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_right_reconstruction = right_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(momx_right_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_right_reconstruction - momy) < 1.0e-8) && (fabs(momz_right_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_right_reconstruction - energy) < 1.0e-8));
}

static inline bool
compressible_euler_3d_minmod_y_right_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction right_reconstruction;
  compressible_euler_3d_minmod_y_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_right_reconstruction = right_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_right_reconstruction = right_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_right_reconstruction = right_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_right_reconstruction = right_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(momx_right_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_right_reconstruction - momy) < 1.0e-8) && (fabs(momz_right_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_right_reconstruction - energy) < 1.0e-8));
}

static inline bool
compressible_euler_3d_minmod_z_right_reconstruction_consistent(const compressible_euler_3d_coordinates *C, const compressible_euler_3d_state *U,
const compressible_euler_3d_parameters *P)
{
  compressible_euler_3d_minmod_reconstruction right_reconstruction;
  compressible_euler_3d_minmod_z_right_reconstruction(C, C, C, U, U, U, P, &right_reconstruction);

  double rho_right_reconstruction = right_reconstruction.reconstruction_rho;
  double rho = U->rho;
  double momx_right_reconstruction = right_reconstruction.reconstruction_momx;
  double momx = U->momx;
  double momy_right_reconstruction = right_reconstruction.reconstruction_momy;
  double momy = U->momy;
  double momz_right_reconstruction = right_reconstruction.reconstruction_momz;
  double momz = U->momz;
  double energy_right_reconstruction = right_reconstruction.reconstruction_energy;
  double energy = U->energy;

  return ((fabs(rho_right_reconstruction - rho) < 1.0e-8) && (fabs(momx_right_reconstruction - momx) < 1.0e-8) &&
    (fabs(momy_right_reconstruction - momy) < 1.0e-8) && (fabs(momz_right_reconstruction - momz) < 1.0e-8) &&
    (fabs(energy_right_reconstruction - energy) < 1.0e-8));
}

int
main(int argc, char *argv[])
{
  // Insert simulation drivers here.
  
  return 0;
}
                