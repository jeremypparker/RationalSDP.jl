# Sum of squares

Add `DynamicPolynomials` and `SumOfSquares` to the [JuMP environment](index.md)
with `pkg> add DynamicPolynomials SumOfSquares`. The example uses released
SumOfSquares 0.9. Its bridge turns a polynomial identity into coefficient
equalities and a PSD Gram matrix.

## How much constant term makes a quartic nonnegative?

```@example quartic
using JuMP, RationalSDP, DynamicPolynomials, SumOfSquares

Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
@polyvar z
@variable(model, t)
@constraint(model, z^4 - z^2 + t >= 0, SumOfSquares.SOSCone())
@objective(model, Min, t)
optimize!(model)

primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
r = value(t)
@assert r isa Q && 1//4 <= r < 251//1000
(termination_status(model), Float64(r))
```

Here the certificate can be checked without inspecting the bridge.

```math
z^4-z^2+r = (z^2-1/2)^2 + (r-1/4).
```

The remainder is rational and nonnegative. At `z² = 1/2` the square
vanishes, so any smaller constant than `1//4` fails. This proves sharpness
even if the computed `r` is slightly larger.

For a general certificate write the polynomial as `v' * G * v` in the
chosen basis `v`. Compare every coefficient with the target using exact
arithmetic and check `G` for positive semidefiniteness. On a constrained
domain also include the multiplier terms in the identity. A different Gram
basis can change the block sizes, conditioning and forced zero directions.
Try a smaller basis or inspect [facial reduction](faces.md) if Phase I
finds only singular matrices. Large SOS problems can be expensive.
