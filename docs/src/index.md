# RationalSDP.jl

RationalSDP is an experimental JuMP solver for small and medium semidefinite
programs (SDPs) with rational data. It searches in floating point and recovers
a rational primal point. A feasible matrix can certify a bound even when the
solver stops early.

## Installation

Use Julia 1.11 or later in the 1.x series. Press `]` at the Julia prompt.

```text
pkg> add JuMP https://github.com/jeremypparker/RationalSDP.jl
```

After registration, use `pkg> add JuMP RationalSDP`. In a local checkout
use `pkg> develop .` and `pkg> add JuMP` in your modelling environment.

## A two-by-two SDP

Minimize `y` subject to `y ≥ 1/2` and a positive semidefinite (PSD) matrix
with diagonal entries one and off-diagonal entries `y`.

```@example correlation
using JuMP, RationalSDP

Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
@variable(model, X[1:2, 1:2], PSD)
@variable(model, y)
@constraint(model, X[1, 1] == 1)
@constraint(model, X[2, 2] == 1)
@constraint(model, X[1, 2] == y)
@constraint(model, y >= 1//2)
@objective(model, Min, y)
optimize!(model)

primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
Y = value.(X)
r = value(y)
@assert Y == [1 r; r 1] && r >= 1//2 && 1 - r^2 >= 0
@assert r == objective_value(model) && r isa Q
(termination_status(model), Float64(r))
```

The determinant is `1 - y^2`. Substitution of `1//2` gives `3//4`, so
the imposed lower bound is attainable. That proves the optimum independently
of how close `r` is to it. Use `r` for exact calculations and `Float64(r)`
only for display.

## Where to go next

- [Models and results](models.md) explains which constraints work and what a status establishes.
- [Sum of squares](sos.md) and [parameter searches](parameters.md) give worked examples.
- [Solver settings](settings.md) and [facial reduction settings](limits.md) list every option.
- [Solver internals](algorithm.md) and [facial reduction](faces.md) describe recovery and caching.
- [API and statistics](api.md) documents the exported names. [Development](development.md) covers tests, benchmarks and releases.
