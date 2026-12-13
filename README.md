# RationalSDP.jl

[![Docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://jeremypparker.github.io/RationalSDP.jl/dev/)
[![CI](https://github.com/jeremypparker/RationalSDP.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/jeremypparker/RationalSDP.jl/actions/workflows/CI.yml)
[![Coverage](https://codecov.io/gh/jeremypparker/RationalSDP.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/jeremypparker/RationalSDP.jl)

RationalSDP finds rational feasible points for semidefinite programs.
Optimality is generally numerical.

## JuMP quick start

On Julia 1.11 or later, press `]` and run
`add JuMP https://github.com/jeremypparker/RationalSDP.jl`.
After registration, use `add JuMP RationalSDP`.

```julia
using JuMP, RationalSDP

Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
@variable(model, X[1:2, 1:2], PSD)
@constraint(model, X[1, 1] == X[2, 2])
@constraint(model, X[1, 1] == 1)
@objective(model, Max, X[1, 2])
optimize!(model)

primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
value(X[1, 2])  # rational, close to 1
```

[Manual and examples](docs/src/index.md) · Codex assisted with documentation and CI.
