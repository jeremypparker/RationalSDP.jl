# Facial reduction settings

Set these like the other [solver settings](settings.md). For the distinction
between a proven face and a search restriction, see [Facial reduction](faces.md).

## Search and conditioning

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `facial_reduction` | `Bool` | `true` | Enable the row Sieve and boundary search. Exact coordinate pruning and validation of a supplied cache remain active when disabled. |
| `facial_reduction_max_rounds` | `Int` | `24` | Nonnegative limit on the Phase I boundary loop. Zero skips this loop. Cache replay and the initial Sieve are separate. |
| `facial_reduction_rank_expansion_rounds` | `Int` | `0` | Nonnegative number of extra exposing solves allowed after a newly certified face. Usually the first face suffices. |
| `facial_reduction_orthogonalize` | `Bool` | `false` | Use exactly orthogonal rational columns of approximately unit norm for each retained basis. Use a separate cache when changing this. |
| `facial_reduction_float_type` | `DataType` | `"auto"` | Numerical type for face work. Automatic screening and cache reconstruction use the working type. The automatic oracle follows Hypatia Phase I. |
| `facial_reduction_exposure_tolerance` | `BigFloat` | `1e-8` | Nonnegative numerical threshold for identifying candidate kernel directions and nonzero exposures. Precision-dependent floors apply. |
| `facial_reduction_rank_tolerance` | `BigFloat` | `1e-8` | Nonnegative threshold for numerical rank and pivot selection. Precision-dependent floors apply. |
| `facial_reduction_subspace_max_charts` | `Int` | `8` | Positive maximum number of pivot charts for reconstructing a candidate subspace. |
| `facial_reduction_projector_recovery` | `Bool` | `true` | Also rationalize the orthogonal projector and check symmetry and idempotence exactly. |
| `facial_reduction_multiblock_recovery` | `Bool` | `true` | Allow a coupled search for weights on several PSD blocks after the initial evidence and oracle routes fail. |
| `facial_reduction_stable_projective_recovery` | `Bool` | `true` | Use ratios that agree at adjacent rounding tolerances to reconstruct part of an exposing slack and solve for the rest. |
| `facial_reduction_irrational_behavior` | `Symbol` | `:error` | `:error` reports an unrecoverable rational face or inconsistent restriction as a numerical failure. `:warn` logs and skips the failed reduction. |
| `facial_reduction_save_file` | `String` | `""` | Path for checkpointing certified reductions. An empty string disables saving. |
| `facial_reduction_load_file` | `String` | `""` | Path to a trusted serialized cache. An empty string disables loading. |

## Oracle and retries

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `facial_reduction_oracle_syssolver` | `Symbol` | `:auto` | `:auto` tries the Phase I solver then a different stable solver when available. An explicit [system solver](settings.md) is used exclusively for the oracle. |
| `facial_reduction_oracle_precision_escalation_max_retries` | `Int` | `1` | Nonnegative limit on higher-precision oracle retries. The larger of this and the Phase I retry setting is used. |
| `facial_reduction_precision_escalation_max_retries` | `Int` | `0` | Nonnegative number of higher-precision Hypatia Phase I retries after a boundary candidate. Can also raise the oracle budget. |

Automatic retries ascend from the chosen precision through `Float64`,
`Float64x2`, `Float64x4` and `BigFloat`, stopping at the configured limit.
`Float64x3` is available explicitly. Automatic retries from double or
double-double precision skip it to get a larger increase per solve. A
type outside this sequence can retry with `BigFloat`. Higher-precision
Phase I retries use dense QR/Cholesky.

## Certificate work limits

The following limits are nonnegative integers. They bound optional work
estimates, not total process memory or elapsed time. Zero disables the
corresponding positive-cost route. A skipped check never turns uncertain
evidence into a certificate.

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `facial_reduction_row_space_max_entries` | `Int` | `250_000` | Entries in the augmented affine row-space matrix for recovering optional exact multipliers. |
| `facial_reduction_sieve_transform_max_entries` | `Int` | `250_000` | Entries in `[A b]` allowed for dense transformed-row provenance. Larger systems try budgeted sparse combinations. Original rows remain eligible. |
| `facial_reduction_individual_max_affine_products` | `Int` | `5_000_000` | Estimated exact products for individual kernel checks. Also controls when to defer oracle subspace reconstruction. |
| `facial_reduction_cheap_weighted_subspace_max_weight_dimension` | `Int` | `6` | Independent entries in the symmetric weight matrix for an early exact attempt. |
| `facial_reduction_cheap_weighted_subspace_max_form_entries` | `Int` | `25_000` | Entries in the early exact exposing-form matrix. |
| `facial_reduction_cheap_weighted_subspace_max_affine_products` | `Int` | `500_000` | Estimated products evaluating that matrix on the affine parametrization. |
| `facial_reduction_numeric_weighted_subspace_max_form_entries` | `Int` | `1_000_000` | Entries in the numerical scout's form matrix. |
| `facial_reduction_numeric_weighted_subspace_max_affine_products` | `Int` | `25_000_000` | Estimated floating-point products for the scout. |
| `facial_reduction_weighted_subspace_max_form_entries` | `Int` | `250_000` | Entries in a full exact weighted exposing-form matrix. |
| `facial_reduction_weighted_subspace_max_affine_products` | `Int` | `5_000_000` | Estimated products testing that exact form on the affine parametrization. |
| `facial_reduction_weighted_max_candidate_sets` | `Int` | `9` | Distinct ranked candidates per PSD block admitted to more expensive individual or weighted tests during one exact cache lifetime. |
| `facial_reduction_weighted_max_total_affine_products` | `Int` | `2_000_000_000` | Cumulative estimated products across all blocks for individual, numerical and full exact attempts in that cache. |
| `facial_reduction_weighted_exact_without_scout_limit` | `Int` | `2` | Full exact attempts available without a promising scout, shared across blocks. Also sizes the reserved set of simple candidates. |

## Restrictions and affine lifts

A tentative batch must fit both the tentative limits and the general lift
limits. Counts refer to rational matrix entries unless otherwise stated.
All values here are nonnegative integers, except the chunk size must be
positive.

| Attribute | Type | Default | Effect |
|:--|:--|:--|:--|
| `facial_reduction_tentative_max_directions` | `Int` | `8` | Independent proposed kernel directions in one tentative batch. |
| `facial_reduction_tentative_max_coordinate_entries` | `Int` | `5_000_000` | Entries in the augmented system for restricting the old free coordinates. |
| `facial_reduction_tentative_max_lift_products` | `Int` | `250_000_000` | Estimated products for lifting the tentative affine basis. |
| `facial_reduction_tentative_max_estimated_bytes` | `Int` | `1_000_000_000` | Estimated bytes retained by a tentative lift, using the current average rational entry size with a 32-byte floor. |
| `facial_reduction_affine_lift_max_output_entries` | `Int` | `5_000_000` | Output entries retained by an exact affine lift. Zero disables optional lifting. |
| `facial_reduction_affine_lift_max_estimated_bytes` | `Int` | `1_000_000_000` | Estimated retained bytes for an exact lift, accounting for coefficient sizes. |
| `facial_reduction_affine_lift_chunk_columns` | `Int` | `32` | Columns per Nemo multiplication chunk. Smaller chunks reduce temporary storage. |
| `facial_reduction_sparse_affine_validation_max_products` | `Int` | `5_000_000` | Products allowed for redundant validation of sparse restriction equations after solving. |
| `facial_reduction_affine_compaction_factor` | `Int` | `4` | Request redundant-row elimination when rows exceed this multiple of the previous row count (at least one). Zero requests it for any nonempty system. |
| `facial_reduction_affine_compaction_max_entries` | `Int` | `5_000_000` | Entries in `[A b]` eligible for optional compaction. Zero disables compaction even if requested. |
