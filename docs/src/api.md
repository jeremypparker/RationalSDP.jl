# API and statistics

```@docs
RationalSDP.Optimizer
RationalSDP.Settings
RationalSDP.facial_reduction_statistics
RationalSDP.FacialReductionStatistics
```

## Inspecting a solve

Here a PSD matrix with trace one has a forced null vector `[1,1]`.
The equality forces the sum of all entries to vanish. Positive
semidefiniteness then forces both row sums to vanish.

```@example stats
using JuMP, RationalSDP
Q = Rational{BigInt}
model = GenericModel{Q}(RationalSDP.Optimizer{Q})
set_silent(model)
@variable(model, X[1:2, 1:2], PSD)
@constraint(model, X[1, 1] + X[2, 2] == 1)
@constraint(model, sum(X) == 0)
optimize!(model)
primal_status(model) == FEASIBLE_POINT || error(raw_status(model))
@assert value.(X) == [1//2 -1//2; -1//2 1//2]
s = facial_reduction_statistics(unsafe_backend(model))
(s.certified_reductions_applied, s.cone_dimension_removed_per_round)
```

Read `unsafe_backend` after synchronization by `optimize!`. Leave the
optimizer unmodified so that JuMP's cached model stays consistent.

## Snapshot fields

Counts cover the entire solve, including repeated parameter probes.
Timings can overlap. The snapshot is a named tuple with independent copies
of its collections.

| Fields | Meaning |
|:--|:--|
| `phase1_attempts`, `phase1_time_sec` | Calls to the Phase I anchor search and elapsed seconds. |
| `oracle_attempts`, `oracle_iterations`, `oracle_time_sec` | Exposing-vector solves, total iterations and elapsed seconds. |
| `exact_rref_calls`, `exact_rref_dimensions`, `exact_rref_time_sec` | Exact row reductions, input (row, column) pairs and elapsed seconds. |
| `exact_row_space_checks`, `exact_row_space_check_time_sec` | Row membership tests and elapsed seconds. |
| `exact_certificate_checks`, `exact_certificate_time_sec` | Certificate checks and elapsed seconds. |
| `psd_eigendecompositions_by_block_size`, `psd_eigendecomposition_time_sec` | Counts by matrix order and aggregate time. |
| `certified_directions_proposed`, `certified_directions_accepted`, `certified_directions_rejected` | Direction counts for exact reductions. |
| `tentative_directions_proposed`, `tentative_directions_accepted`, `tentative_directions_rejected` | Direction counts for restricted searches. |
| `certified_reductions_applied`, `tentative_restrictions_applied` | Numbers of applied reductions of each kind. |
| `cone_dimension_removed_per_round` | Decrease in scalar cone count plus sum of PSD orders at each recorded step. |
| `affine_cache_peak_bytes`, `facial_reduction_cache_peak_bytes` | Estimated peak cache sizes. Affine estimates count exact basis array storage without traversing each `BigInt`. |
| `rational_subspace_charts_attempted`, `rational_projectors_attempted` | Rational reconstruction attempts by method. |
| `precision_escalations_attempted` | Higher-precision retries. |
| `tentative_batches_skipped_by_budget`, `affine_lifts_skipped_by_budget` | Work skipped by the configured limits. |
| `recovery_path_attempts`, `recovery_path_successes` | Counts keyed by recovery method symbol. |
