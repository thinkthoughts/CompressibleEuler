import sympy as s
r,m,E,g=s.symbols('rho mom energy gamma',positive=True)
p=(g-1)*(E-s.Rational(1,2)*m*m/r)
F=s.Matrix([m, m*m/r+p, (E+p)*m/r]); U=[r,m,E]
J=F.jacobian(U)
# Jacobian rows transcribed from proofs/compressible_euler_1d.lean xFluxJacobianExprs
h=s.Rational(1,2)
L=s.Matrix([[0,1,0],
 [(-m*m)/(r*r)+(g-1)*(-1*(h*((-m*m)/(r*r)))), (r*(m+m))/(r*r)+(g-1)*(-1*(h*((r*(m+m))/(r*r)))), g-1],
 [((g-1)*(-1*(h*((-m*m)/(r*r)))))*(m/r)+(E+p)*((-m)/(r*r)), ((g-1)*(-1*(h*((r*(m+m))/(r*r)))))*(m/r)+(E+p)*(r/(r*r)), (1+(g-1))*(m/r)]])
print("Lean Jacobian == dF/dU :", s.simplify(J-L)==s.zeros(3))
c=s.sqrt(g*p/r)
for lam in (m/r-c, m/r, m/r+c):
    print("det(J - lam I) == 0 :", s.simplify((J-lam*s.eye(3)).det())==0)
