#define main upstream_main
#include "compressible_euler_1d.c"  /* compiled with -I ../implementations; upstream file unmodified */
#undef main
#include <stdio.h>
int main(void){
  compressible_euler_1d_coordinates C={0}; compressible_euler_1d_parameters P={1.4};
  /* Case A: state accepted by the generated validity predicate, but pressure < 0 */
  compressible_euler_1d_state U={1.0,2.0,1.0};
  double p=(P.gas_gamma-1)*(U.energy-0.5*U.mom*U.mom/U.rho);
  compressible_euler_1d_wavespeed w; compressible_euler_1d_x_wavespeed(&C,&P,&U,&w);
  printf("A state_valid=%d p=%g mu1=%g mu3=%g\n",compressible_euler_1d_state_valid(&U),p,w.mu1,w.mu3);
  printf("A waves_consistent=%d fluct_valid(U,U)=%d\n",
    compressible_euler_1d_lax_friedrichs_x_waves_consistent(&C,&U,&P),
    compressible_euler_1d_lax_friedrichs_x_fluctuations_valid(&C,&C,&U,&U,&P));
  /* Case B: large-magnitude valid states: absolute tolerance 1e-8 vs. rounding */
  compressible_euler_1d_state L={1e6,3e8,1e12}, R={2e6,-1e8,3e12};
  printf("B L,R valid=%d,%d waves_valid=%d fluct_valid=%d\n",compressible_euler_1d_state_valid(&L),compressible_euler_1d_state_valid(&R),
    compressible_euler_1d_lax_friedrichs_x_waves_valid(&C,&C,&L,&R,&P),
    compressible_euler_1d_lax_friedrichs_x_fluctuations_valid(&C,&C,&L,&R,&P));
  /* Case C: Sod left/right states (ordinary regime) */
  compressible_euler_1d_state SL={1.0,0.0,1.0/0.4}, SR={0.125,0.0,0.1/0.4};
  printf("C sod waves_valid=%d fluct_valid=%d\n",compressible_euler_1d_lax_friedrichs_x_waves_valid(&C,&C,&SL,&SR,&P),
    compressible_euler_1d_lax_friedrichs_x_fluctuations_valid(&C,&C,&SL,&SR,&P));
  return 0;}
