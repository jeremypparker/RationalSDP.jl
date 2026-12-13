# Facial reduction

A feasible set can lie entirely on the boundary of a cone. For example,
if `X` is PSD and `u' * X * u = 0`, then `X*u = 0`. Representing
`X = V*Y*V'` with columns of `V` spanning the orthogonal complement of
`u` may give `Y` a strict interior. A singular sample alone proves nothing
about that whole set. Both `diag(1,0)` and the identity satisfy `X[1,1] = 1`.

## What certifies a face?

For an affine system `A*x = b` an exposing slack has the form

```math
\ell=A^\top y,\qquad b^\top y=0.
```

It must vanish on free entries, be nonnegative on scalar cones and PSD
on matrix blocks, with at least one nonzero exposure. Its pairing with
every feasible point is zero. Each positive scalar exposure therefore
fixes a scalar at zero, and each matrix slack's range belongs to the
corresponding primal kernel. In a packed symmetric linear form, an
off-diagonal coefficient splits equally between the two matrix entries.

For `x = p + N*z` the equalities `ℓ' * p = 0` and `ℓ' * N = 0` also
certify vanishing. A cached exact row-space calculation for `[A'; b']`
recovers explicit multipliers when affordable. Direct vanishing checks
avoid a dense RREF just for provenance. Constructing full block slices
for every nullspace coordinate is reserved for small problems.

## Finding certificates

1. **Row Sieve.** Before Phase I, test both signs of each equality with
   zero right-hand side. A nonzero PSD slack has only one admissible sign.
   Numerical screening skips clearly indefinite blocks. Conversion or
   eigensolver failure leaves the exact test in place. Workers use private
   matrices in bounded batches. The caller constructs kernels, logs and
   combines successful rows.
2. **Row combinations.** The Sieve also checks row-reduced combinations.
   A square independent selection of original rows recovers multipliers
   without appending a full identity. For larger systems, bounded sparse
   elimination prioritizes free entries and the right-hand side, carrying multipliers
   through the same operations. Even indefinite rows can serve as pivots.
   Successful passes repeat while the barrier dimension decreases.
3. **Phase I evidence.** If exact interior recovery fails, inspect the
   Hypatia cone-dual slack and the primal candidate's numerical kernels.
   Merge certified scalar and matrix exposures from both sources before
   rebuilding the ordinary SDP.
4. **Exposing oracle.** A separate Hypatia feasibility solve seeks a
   normalized exposing vector. Automatic selection tries the Phase I
   solver and then dense QR/Cholesky or, for large `Float64` systems,
   an indirect solve. A completed solve without an exact certificate
   can still trigger another solver or higher precision. Near-infeasibility
   is tolerance-dependent and merits a retry. Large systems defer expensive
   subspace recovery until these alternatives have run.
5. **Additional recovery.** Stable ratios from successive rationalizations
   can determine some slack entries and leave a smaller exact system.
   A joint search can couple weights across several PSD blocks. Optional
   rank expansion seeks another slack normalized on the remaining face
   and merges it with a newly certified reduction.

## Rational reconstruction

An eigenvector's unit normalization can be irrational even for a rational
line. Recover ratios relative to a pivot. For a higher-dimensional
subspace, use several well-conditioned pivot charts and several rounding
tolerances. A canonical RREF key identifies equal spans regardless of
basis. A rationalized orthogonal projector is another candidate only if
it is exactly symmetric and idempotent.

For a proposed kernel basis `U`, try an exposing matrix `U*W*U'` with
a symmetric PSD weight `W`. A singular weight certifies only the exact
range of that product. An approximate projector or numerical fit alone
cannot justify removing a direction.

### How the work limits apply

The [limits](limits.md) separate cheap checks from expensive ones.

- Generate distinct spans before doing work proportional to the affine
  nullity. Try invariant trace and small exact weight checks first.
  Each packed entry contributes to at most two annihilation rows per
  direction in the individual check estimate.
- Rank candidates by projector error and rational complexity. Approximate
  projector clusters diversify both rankings. Reserve simple candidates
  within the available budget and promote them ahead of expensive fits.
  This keeps a large-denominator fit from delaying a small exact certificate.
- Candidate counts are per block. Product and unassisted exact-attempt
  budgets span blocks. Reserve enough work for the individual checks,
  numerical weight search and full exact fallback. An unpromising early
  numerical search cannot spend another candidate's reserved attempt.
  Failures are memoized for the current problem, type and precision.
- Preserve column scales during numerical conversion when finite. For
  overflow, scale directions exactly or form affine ratios at the chosen
  precision. Nonfinite projector errors exclude expensive work but leave
  cheap exact checks available. A scout exception reports the operation
  and error and leaves the numerical evidence unavailable.

## Applying a face

The solver immediately eliminates replaced entries, their defining
equations and further forced zeros. A sparse rational map lifts compact
solutions back through every step. For a map `x = T*y` containing a
permuted identity, `y` can be read from selected rows of `x`. If cheaper,
only the remaining rows need equations. General bases use an extended
coordinate solve with an implicit identity block and chunked Nemo products.

Solving restrictions in the old free coordinates preserves the affine
identities without repeating large rational matrix products. If that
representation is unavailable, the solver can repeat full elimination.
Removing redundant rows by exact row operations preserves the parametrization.
Optional rational orthogonalization changes the basis by invertible column
operations and cannot certify a proposed face.

## Tentative restrictions

If certification fails, a rationalized numerical kernel can restrict a
search for a feasible point. The solver selects independent directions in
each block and tries the whole batch on a copy of the original problem.
A failed batch permits deterministic one-at-a-time admission, rebuilding
from the same problem each time. When the batch exceeds its budget, the
solver tries a fitting single direction and refreshes the numerical evidence
after Phase I. A fallback must also fit its own budget.

Every accepted point must pass the original SDP checks. For zero objective
coefficients that point settles feasibility. Otherwise the result has
`OTHER_LIMIT` and `FEASIBLE_POINT`. Tentative restrictions cannot prove
infeasibility or an optimality bound and never enter the cache.

## Reusing a face

Set paths before solving. For two models with the same constraints and
different objectives, use the first solve to save a certified reduction.

```julia
set_optimizer_attribute(model, "facial_reduction_save_file", "faces.rsdpcache")
optimize!(model)
set_optimizer_attribute(next_model, "facial_reduction_load_file", "faces.rsdpcache")
optimize!(next_model)
```

A save path produces a checkpoint when a certified face is recorded.
Only load trusted Julia serialization files. Bad headers, unsupported
versions and missing input files raise errors. A shared load/save path
may start empty. Use separate files when changing basis conditioning.

Records form a chain keyed to successive compact problems. Each must pass
exact validation on the current affine slice and cover every removed
direction. Objective changes are compatible. Incompatible constraints
can prevent reuse and allow normal search to resume. An applied cache
skips the initial Sieve. Disable `facial_reduction` to request cache-only
replay without new face searches.

Replay proceeds without expanding intermediate faces or repeating certificate
tests. Later rank expansion applies only to new faces. Merged slacks
replace weaker records through a temporary-file checkpoint. With different
load and save paths, validated records are written again in the current
coordinates so the new file can replay the whole chain independently.
