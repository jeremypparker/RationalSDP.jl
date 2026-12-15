# Single-parameter searches

Some quadratic constraints become affine when one variable is fixed.
RationalSDP can bisect an interval of parameter values if feasibility is
monotone. Establish this property before you solve.

- Minimize or maximize the parameter alone, with coefficient one and no offset.
- Give it finite lower and upper variable bounds.
- Every quadratic term must contain the parameter, possibly twice.
  The remaining fixed-parameter problem must be a supported affine SDP.
- For minimization, increasing the parameter must preserve feasibility.
  For maximization, decreasing it must preserve feasibility.

For example, `gamma^2 >= 1` is monotone on `[0, 2]`, but its feasible
set on `[-2, 2]` has two disjoint pieces. For scalar and PSD constraints
JuMP handles the coefficient convention automatically. When constructing
MOI functions directly, use a diagonal coefficient of `2a` for `a*gamma^2`
and an off-diagonal coefficient of `a` for `a*gamma*x`.

## A scalar constraint

With `0 ≤ x ≤ 1`, the equation `gamma * x = 1` is feasible exactly when
`gamma ≥ 1` over the chosen interval. The solver does not infer this fact.

```@example parameter
using JuMP, RationalSDP
Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
set_optimizer_attribute(model, "quasiconvex_bisection_iterations", 12)
@variable(model, 0 <= gamma <= 2)
@variable(model, 0 <= x <= 1)
@constraint(model, gamma * x == 1)
@objective(model, Min, gamma)
optimize!(model)

primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
@assert value(gamma) * value(x) == 1 && 0 <= value(x) <= 1
(value(gamma), raw_status(model))
```

For a matrix example, replace the scalar equality with the following
constraint before solving. Its determinant condition is `gamma * x^2 ≥ 1`,
so the same monotonicity argument works.

```julia
using LinearAlgebra
@constraint(model, Symmetric([gamma * x 1; 1 x]) in PSDCone())
```

## Interpreting the interval

The solver assembles a template once, substitutes each rational trial value
into the coefficients and right-hand side, and solves for feasibility. It
checks fixed negative scalars and fully fixed PSD blocks exactly. Probes use
certified reductions without tentative restrictions, evidence merging or
rank expansion.

The best endpoint is the lower bound for minimization and the upper bound
for maximization. A feasible best endpoint gives `OPTIMAL`. By default the
opposite endpoint is tried first. If it needs no reduction, later probes
first skip reduction and retry inconclusive probes with it enabled. An
unknown best endpoint can still lead to bisection from a feasible opposite
endpoint.

An opposite endpoint proved infeasible exactly (inconsistent equations, a
fixed negative scalar or a fixed non-PSD block) gives `INFEASIBLE`. One that
only the floating-point Phase I solver reports infeasible gives
`LOCALLY_INFEASIBLE`. An inconclusive one gives `NUMERICAL_ERROR`. Every
feasible probe point is lifted and validated exactly against the
fixed-parameter problem as stated before it can be reported; a point that
fails makes the probe inconclusive. At an inconclusive midpoint the search stops with
`NUMERICAL_ERROR` and keeps the best feasible point. After `k` completed
bisections, the interval width is its initial width divided by `2^k` and
the result is `ITERATION_LIMIT` with the best feasible point. Hypatia's
primal infeasibility and near-infeasibility reports can move the interval,
so its width alone is no proof of accuracy.
