# Models and results

## Choosing the data type

Use `GenericModel{Q}(RationalSDP.Optimizer{Q})` with `Q = Rational{BigInt}`.
Write `1//10` for one tenth. The literal `0.1` has already been rounded in
binary before JuMP sees it. Use `big(1)//n` when arithmetic itself might
overflow before a coefficient reaches the model.

Other rational types, such as `Rational{Int}`, also work. Conversion raises an
error if a recovered numerator or denominator does not fit. Choosing a faster
floating-point [working type](settings.md) leaves rational output unchanged
in type, though the recovered point can differ.

## Supported constraints

The optimizer implements the incremental MathOptInterface (MOI) interface.
JuMP can bridge additional formulations to the following forms.

| JuMP input | Native representation |
|:--|:--|
| Real scalar variable, free or bounded | `VariableIndex` with optional scalar bounds |
| Equality, lower bound, upper bound, interval | `ScalarAffineFunction` in `EqualTo`, `GreaterThan`, `LessThan` or `Interval` |
| Symmetric PSD matrix variable | `VectorOfVariables` in `PositiveSemidefiniteConeTriangle` |
| Affine PSD condition | `VectorAffineFunction` in the same triangular cone |
| Minimize or maximize an affine expression | Variable or scalar affine objective, including a constant |
| Feasibility | Omit the objective or give it zero variable coefficients |
| Restricted quadratic terms | [Single-parameter search](parameters.md) |

Use a separate variable for each independent entry of each PSD variable
block. For shared entries use affine PSD constraints or link separate entries
by equalities. For example, this affine constraint bounds `x` between −2 and 2.

```@example affine
using JuMP, RationalSDP, LinearAlgebra
Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
@variable(model, x)
@constraint(model, Symmetric([1 x; x 4]) in PSDCone())
@objective(model, Max, x)
optimize!(model)
primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
@assert value(x)^2 <= 4
Float64(objective_value(model))
```

Integer variables, arbitrary cones and general quadratic or nonlinear
programs are outside the solver's scope. Use another optimizer for dual
solutions, dual certificates or broader conic support.

## Reading a result

Read `termination_status(model)` for the stopping reason and
`primal_status(model)` for point availability. Only read `value` and
`objective_value` with a feasible result. `raw_status(model)` gives details.
For direct MOI code, install `MathOptInterface`, then use
`import MathOptInterface as MOI` and `MOI.get(opt, MOI.RawStatusString())`.

| Termination | Interpretation |
|:--|:--|
| `OPTIMAL` | Exact affine elimination, a feasible constant objective, a feasible best parameter endpoint, or Phase II convergence whose recovered exact point meets the gap target. |
| `ITERATION_LIMIT` | Newton, outer, Hypatia or bisection budget reached. Check for a feasible incumbent. |
| `SLOW_PROGRESS` | Native line search stalled or direct Hypatia reported slow progress. |
| `OTHER_LIMIT` | Optimization used a tentative face, Hypatia missed the stationarity or recovered gap target, or native Phase II converged but rational recovery lost more objective than the gap target allows. |
| `NUMERICAL_ERROR` | Recovery, validation or a numerical solve failed. A direct Phase II solve or an inconclusive midpoint can still leave a feasible point. |
| `INFEASIBLE` | Inconsistent affine equations, or the fallback endpoint of a monotone search was proved infeasible exactly. |
| `LOCALLY_INFEASIBLE` | The fallback endpoint of a monotone search was reported infeasible by the floating-point Phase I solver only; infeasibility is not certified. |
| `DUAL_INFEASIBLE` | With no remaining cone, an affine nullspace direction makes the objective unbounded. |
| `OTHER_ERROR` | Unrecognized Phase II stopping reason. |

`MOI.ConstraintPrimal` evaluates the original constraint function from
the returned variable values on demand, including after affine elimination.

Before solving, the status is `OPTIMIZE_NOT_CALLED`. Each solve clears prior
results and returns at most one primal point. A failed exact check or
unrecoverable face gives `NO_SOLUTION`. Invalid settings and unsupported
models can throw exceptions. A failed search alone says nothing about
infeasibility.

For an ordinary SDP, the solver lifts the result to the original coordinates
and checks the affine equations, scalar signs and PSD blocks in rational
arithmetic. It evaluates the original objective, including any offset.
For a minimization this gives an upper bound on the minimum. For a
maximization it gives a lower bound on the maximum. Independently verify the
identities and cone conditions your proof needs. An exact optimum generally
requires a matching bound from a separate argument.
