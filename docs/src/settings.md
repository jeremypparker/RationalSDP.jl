# Solver settings

Pass keywords to [`Optimizer`](@ref) or set JuMP attributes before
`optimize!`. The [facial reduction settings](limits.md) have their own page.

```@example config
using JuMP, RationalSDP
Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_optimizer_attribute(model, "working_float_type", BigFloat)
set_optimizer_attribute(model, "working_precision", 512)
set_optimizer_attribute(model, "phase2_float_type", Float64)
set_optimizer_attribute(model, "phase2_backend", :hypatia)
get_optimizer_attribute(model, "phase2_float_type")
```

For a constructor, use the field types shown below, for example
`RationalSDP.Optimizer(verbose=false, phase1_backend=:native)`.
JuMP's string-named attributes also parse integer, decimal, boolean, symbol
and type names from strings. Use `"1e-30"` to parse directly as `BigFloat`.
For symbol values omit the colon in strings, as in `"native"`. Settings are
validated at solve time.

## Precision and backends

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `working_float_type` | `DataType` | `Float64x2` | Concrete floating-point type for numerical work. Use `Float64` for speed or `BigFloat` for difficult models. |
| `working_precision` | `Int` | `448` | Positive bit precision for `BigFloat` calculations. Fixed-width types ignore it. |
| `phase1_backend` | `Symbol` | `:hypatia` | `:hypatia` maximizes a cone margin. `:native` uses a penalized barrier. |
| `phase1_hypatia_float_type` | `DataType` | `"auto"` | Hypatia Phase I type. Automatic selection inherits `working_float_type`. |
| `phase2_backend` | `Symbol` | `:native` | `:native` follows a primal barrier path. `:hypatia` directly runs a primal-dual search using dense QR/Cholesky. |
| `phase2_float_type` | `DataType` | `"auto"` | Objective search type. Automatic selection inherits `working_float_type`. `Float64` enables BLAS even with higher-precision Phase I. |
| `phase2_hypatia_fallback` | `Bool` | `true` | Retry native Newton and line-search failures with Hypatia. Has no effect on direct Hypatia or an outer iteration limit. |
| `max_iterations` | `Int` | `80` | Positive limit per native Newton solve in either phase, or per Phase II Hypatia solve. |
| `phase1_outer_iterations` | `Int` | `100` | Positive number of penalty stages allowed in native Phase I. |
| `phase2_outer_iterations` | `Int` | `24` | Positive number of native path-following stages allowed. |

MultiFloats v3 types such as `Float64x2`, `Float64x3` and `Float64x4`
can be supplied as types or strings, including `"MultiFloats.Float64x4"`.
In constructors use `AbstractFloat` for `"auto"` on
phase-specific fields. Attribute queries return the resolved type. Problem
size alone never switches the working type to `Float64`.

## Hypatia feasibility search

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `phase1_hypatia_syssolver` | `Symbol` | `:auto` | Linear system solver. `:auto` uses `:symindef_sparse` for `Float64` and `:symindef_dense` otherwise. |
| `phase1_hypatia_orthogonalize` | `Bool` | `false` | Scale and QR-factor the free-coordinate cone map. Can improve conditioning at the cost of a dense factorization. |
| `phase1_hypatia_iter_limit` | `Int` | `400` | Positive Hypatia iteration limit per Phase I attempt. Also used by the exposing oracle. |
| `phase1_hypatia_target_margin` | `BigFloat` | `1e-8` | Nonnegative target. A positive value caps the margin and supplies the boundary test goal. Zero uses the upper cap alone. |
| `phase1_hypatia_margin_upper` | `BigFloat` | `1.0` | Positive ceiling for the artificial cone margin. |
| `phase1_hypatia_min_margin_upper` | `BigFloat` | `1e-8` | Positive starting cap for optimization, clipped to the effective ceiling. |
| `phase1_hypatia_margin_shrink` | `BigFloat` | `0.1` | Factor in `(0, 1)`. Divide the current cap by this number to increase it on retries. |
| `phase1_hypatia_boundary_margin_fraction` | `BigFloat` | `0.01` | Fraction in `[0, 1]` of the current positive goal at or below which an optimal or near-optimal margin suggests a boundary. Zero disables this positive-margin test. |

Explicit system solvers are `:symindef_sparse` (only `Float64`),
`:symindef_dense`, `:symindef_indirect`, `:qrchol_dense`, `:naive_dense`
and `:naiveelim_dense`. The oracle can [override this choice](limits.md).
For zero objective coefficients the solver tries only the effective ceiling.
With the default target and starting cap, optimization also has just one cap.

Zero or a negative value leaves the corresponding Hypatia default in place.
These controls apply to Phase I and the exposing oracle. Phase II sets its
own tolerances.

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `phase1_hypatia_tol_rel_opt` | `BigFloat` | `-1` | Relative optimality tolerance. |
| `phase1_hypatia_tol_abs_opt` | `BigFloat` | `-1` | Absolute optimality tolerance. |
| `phase1_hypatia_tol_feas` | `BigFloat` | `-1` | Feasibility tolerance in the numerical conic solve. |
| `phase1_hypatia_default_tol_power` | `BigFloat` | `-1` | Exponent applied to machine epsilon to derive default tolerances. |
| `phase1_hypatia_default_tol_relax` | `BigFloat` | `-1` | Multiplier for tolerances derived from machine epsilon. |
| `phase1_hypatia_tol_slow` | `BigFloat` | `-1` | Minimum improvement used in the slow-progress test. |

## Native method and recovery

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `initial_scale` | `BigFloat` | `3.0` | Positive initial floor for scalar slacks and diagonal shift for non-interior PSD blocks. Doubles on unsuccessful seed attempts. |
| `initial_penalty` | `BigFloat` | `1.0` | Positive initial weight on the squared affine residual in Phase I. |
| `penalty_growth` | `BigFloat` | `8.0` | Multiplier greater than one for the Phase I penalty. |
| `phase1_center_weight` | `BigFloat` | `1e-2` | Positive weight penalizing squared distance from the Phase I seed. |
| `iterative_linear_solver` | `Bool` | `true` | Use the Schur complement path above the dimension threshold in native Phase I. It still factors a dense Schur matrix. |
| `iterative_solver_min_dimension` | `Int` | `384` | Positive minimum length of the extracted primal vector for that path. |
| `feasibility_tolerance` | `BigFloat` | `1e-22` | Positive native Phase I residual threshold for recovery and stopping. A small residual alone cannot establish feasibility. |
| `gradient_tolerance` | `BigFloat` | `1e-24` | Positive Newton stopping tolerance, subject to the precision floors below. |
| `optimality_gap_tolerance` | `BigFloat` | `1e-16` | Positive Phase II gap target, also used to budget recovery error. |
| `path_parameter_growth` | `BigFloat` | `8.0` | Multiplier greater than one for the native Phase II barrier parameter. |
| `boundary_fraction` | `BigFloat` | `0.99` | Fraction in `(0, 1)` of the step to the cone boundary allowed before backtracking. |
| `line_search_shrink` | `BigFloat` | `0.5` | Backtracking step multiplier in `(0, 1)`. |
| `armijo_fraction` | `BigFloat` | `1e-4` | Required fraction in `(0, 1)` of the predicted first-order decrease. |
| `min_step` | `BigFloat` | `1e-28` | Positive lower step threshold for the native line search. |
| `rational_tolerance` | `BigFloat` | `1e-40` | Positive final absolute tolerance for recovering rational affine coordinates. |
| `recovery_tolerance_shrink` | `BigFloat` | `0.1` | Multiply successive recovery tolerances by this factor in `(0, 1)`. Smaller values try fewer intermediate grids. |
| `exact_refinement_bisections` | `Int` | `48` | Nonnegative limit on bisections toward a better point during Phase II recovery. Zero permits direct recovery only. |
| `exact_interior_check` | `Symbol` | `:verified_float` | Strict-interior tests inside the Phase I and Phase II recovery loops. `:verified_float` first runs a rigorous `Float64` test (a shifted Cholesky accepts, a certified negative Rayleigh quotient rejects) and falls back to rational LDL only when that is inconclusive; `:exact` always uses rational LDL. Both give identical answers. Final validation is always exact. |
| `phase1_rational_rounding` | `Symbol` | `:continued_fraction` | Phase I rounding of affine coordinates. `:continued_fraction` takes the simplest rational per coordinate; `:dyadic` uses one power-of-two grid, as Phase II does. Dyadic rounding gives much smaller denominators and was 6-34% faster on periodic KSE models, but can return a slightly different (sometimes worse) bound and larger denominators on small models. |

For numerical type `F`, let `u = sqrt(eps(F))`. The gradient tolerance
is at least `u` in native Phase I and `100u` in Phase II. The Phase II gap
tolerance is at least `10u`. Increase precision to lower these floors.
Recovery starts at `max(1e-8, sqrt(rational_tolerance))` and includes the
final tolerance. Exact checks use no numerical tolerance.

## Parameter search

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `quasiconvex_bisection_iterations` | `Int` | `24` | Positive number of midpoint probes after the endpoint tests. Each successful probe halves the interval. |
| `quasiconvex_skip_facial_reduction_after_clean_endpoint` | `Bool` | `true` | Try the fallback endpoint first. If it needs no reduction, defer reduction at later probes until an inconclusive result. Disable to try the best endpoint first. |

## Logging, threads and memory

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `verbose` | `Bool` | `true` | Print progress unless MOI silence is enabled with `set_silent(model)`. |
| `verbose_newton` | `Bool` | `false` | Include native Newton details when both `verbose` and `live_progress` are enabled. |
| `inner_log_frequency` | `Int` | `10` | Positive interval between Newton log entries after the first iteration. |
| `live_progress` | `Bool` | `true` | Show native iteration tables and Hypatia iteration output when verbose. Set to `false` to retain summaries and diagnostics without iteration output. |
| `phase1_candidate_diagnostics` | `Bool` | `false` | Log numerical scalar margins and PSD spectra without rationalizing kernels or checking certificates. |
| `phase1_stop_after_candidate_diagnostics` | `Bool` | `false` | Stop the Hypatia attempt before exact recovery, even if diagnostic printing is off. Use only to investigate a candidate. |
| `phase1_exact_recovery_diagnostics` | `Bool` | `false` | Trace rational recovery and exact positive-definiteness checks. |
| `phase1_exact_recovery_pivot_log_frequency` | `Int` | `10` | Nonnegative pivot log interval. Zero keeps the first and final pivot messages only. |
| `threaded` | `Bool` | `true` | Allow threaded barrier assembly and selected face checks when Julia has multiple threads. MultiFloat multiplication has separate thresholds. |
| `threading_min_block_size` | `Int` | `48` | Positive minimum packed entry count for threading within a PSD block. Independent blocks can run concurrently. |
| `gc_collect_extraction` | `Bool` | `false` | Request garbage collection at extraction and selected solver checkpoints. |
| `gc_collect_full` | `Bool` | `true` | Follow a requested incremental collection with a full one. |
| `gc_log` | `Bool` | `false` | Log memory and collection information before and after checkpoints. |
