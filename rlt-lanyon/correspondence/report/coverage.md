Cells: pair tag, then counts by class (E EXACT, N NORMALIZED, P PROVED, M MISMATCH, O OPEN).
Pairs: R-L Racket->Lean, R-C Racket->C, L-C Lean->C, K Lean-internal relation, L Lean-only, C C-only.

| Item | compressible_euler_1d | isothermal_euler_1d | compressible_euler_2d | isothermal_euler_2d | compressible_euler_3d | isothermal_euler_3d |
|---|---|---|---|---|---|---|
| declarations | E3 | E3 | E3 | E3 | E3 | E3 |
| flux | R-L E1 N2<br>R-C E3<br>L-C E1 N2 | R-L E2<br>R-C E2<br>L-C E2 | R-L E4 N4<br>R-C E8<br>L-C E4 N4 | R-L E6<br>R-C E6<br>L-C E6 | R-L E9 N6<br>R-C E15<br>L-C E9 N6 | R-L E12<br>R-C E12<br>L-C E12 |
| wavespeed | R-L E1 N2<br>R-C E3<br>L-C E1 N2 | R-L E2<br>R-C E2<br>L-C E2 | R-L E4 N4<br>R-C E8<br>L-C E4 N4 | R-L E6<br>R-C E6<br>L-C E6 | R-L E9 N6<br>R-C E15<br>L-C E9 N6 | R-L E12<br>R-C E12<br>L-C E12 |
| eigenvalues | R-L E1 N2<br>L-C E1 N2 | R-L E2<br>L-C E2 | R-L E4 N4<br>L-C E4 N4 | R-L E6<br>L-C E6 | R-L E9 N6<br>L-C E9 N6 | R-L E12<br>L-C E12 |
| diffusive_flux | R-L E3<br>R-C E3<br>L-C E3 | R-L E2<br>R-C E2<br>L-C E2 | R-L E8<br>R-C E8<br>L-C E8 | R-L E6<br>R-C E6<br>L-C E6 | R-L E15<br>R-C E15<br>L-C E15 | R-L E12<br>R-C E12<br>L-C E12 |
| waves | R-L N6<br>R-C E6<br>L-C N6 | R-L N4<br>R-C E4<br>L-C N4 | R-L N16<br>R-C E16<br>L-C N16 | R-L N12<br>R-C E12<br>L-C N12 | R-L N30<br>R-C E30<br>L-C N30 | R-L N24<br>R-C E24<br>L-C N24 |
| speeds | R-L N2<br>R-C E2<br>L-C N2 | R-L E2<br>R-C E2<br>L-C E2 | R-L N4<br>R-C E4<br>L-C N4 | R-L E4<br>R-C E4<br>L-C E4 | R-L N6<br>R-C E6<br>L-C N6 | R-L E6<br>R-C E6<br>L-C E6 |
| left_reconstruction | R-L N3<br>R-C E3<br>L-C N3 | R-L N2<br>R-C E2<br>L-C N2 | R-L N8<br>R-C E8<br>L-C N8 | R-L N6<br>R-C E6<br>L-C N6 | R-L N15<br>R-C E15<br>L-C N15 | R-L N12<br>R-C E12<br>L-C N12 |
| right_reconstruction | R-L N3<br>R-C E3<br>L-C N3 | R-L N2<br>R-C E2<br>L-C N2 | R-L N8<br>R-C E8<br>L-C N8 | R-L N6<br>R-C E6<br>L-C N6 | R-L N15<br>R-C E15<br>L-C N15 | R-L N12<br>R-C E12<br>L-C N12 |
| left_fluctuation | L-C N3 | L-C N2 | L-C N8 | L-C N6 | L-C N15 | L-C N12 |
| right_fluctuation | L-C N3 | L-C N2 | L-C N8 | L-C N6 | L-C N15 | L-C N12 |
| state-assumptions | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 |
| parameters-assumptions | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 | R-C E1<br>R-L O1 |
| pressure | E3 | n/a | E3 | n/a | E3 | n/a |
| flux_jacobian | K P1 | K O1 | K O2 | K O2 | K O3 | K O3 |
| characteristic_speeds | K P1 | K O1 | K O2 | K O2 | K O3 | K O3 |
| lean-only | L O4 | L O4 | L O8 | L O8 | L O12 | L O12 |
| c-only | C O16 | C O16 | C O23 | C O23 | C O30 | C O30 |
| **model status** | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
