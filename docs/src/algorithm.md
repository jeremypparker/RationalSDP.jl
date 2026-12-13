# Solver internals

## Exact elimination

`extraction.jl` packs symmetric blocks in MOI triangle order, adds auxiliary
entries for affine PSD constraints and nonnegative slacks for inequalities,
and turns a maximum into a minimum internally. The resulting problem has
affine equations `A*x = b`, free coordinates, nonnegative scalars and PSD
blocks. The original objective and its constant are kept for reporting.

`algebra.jl` computes `x = p + N*z` over the rationals. It orders nonempty
columns by increasing nonzero count, with empty columns last, and restores
the original order after elimination. Nemo uses FLINT for expensive exact
matrix operations. At the Julia interface and between stages, coefficients
are `Rational{BigInt}`. The pivot scan advances through the reduced row
echelon form (RREF) once. Its construction gives `A*p = b` and `A*N = 0`
without repeating either dense product. Inconsistent rows end the solve.

A zero diagonal in a PSD matrix forces its whole row and column to vanish.
The solver prunes these directions before and after elimination, and drops
identically zero scalar cone entries. If no cones remain, the objective
is constant when `N' * c = 0` and unbounded otherwise.

## Phase I finds an interior point

A scaled, pivoted QR selects independent nullspace columns on the cone
coordinates. The solver uses the corresponding exact columns for recovery
and reselects them if the numerical type changes.

- **Hypatia** searches the affine space for a positive common margin on
  scalar entries and PSD eigenvalues. A nonpositive margin, or a small
  positive margin at optimal or near-optimal termination, suggests a
  boundary. The solver still tries exact recovery if the reconstructed
  point is strictly inside the original cones. Optional QR conditioning
  retains the inverse coordinate map and exact columns, avoiding a second QR.
- **Native Phase I** starts inside the cones, possibly outside the affine
  space. Newton steps minimize the logarithmic barrier plus quadratic
  penalties for affine residual and displacement from the seed. The
  residual penalty increases between stages. Dense solves reuse `A' * A`
  across stages and Newton iterations. Large systems can use
  blockwise barrier inverses and a Schur complement in equation space.

Rationalizing free coordinates gives an exactly affine point. Recovery
checks strict positivity and positive definiteness in the current cones.
A Hypatia boundary candidate can trigger [facial reduction](faces.md).
The recovered point anchors Phase II. Problems with zero objective
coefficients finish here.

## Phase II improves the objective

Phase II includes objective coordinates in the QR rank test. The full
orthonormal basis allows ordinary orthogonal projection. With fewer
columns, the initial fit uses only cone and objective coordinates so that
unconstrained entries cannot push a good starting point outside the cones.
The complete basis is retried if necessary. The QR factorization is reused
for recovery in the original rational basis.

For positive scalar entries `s` and positive definite blocks `X`, native
centering minimizes

```math
t\,c^\top x-\sum_i\log s_i-\sum_j\log\det X_j.
```

For `X = L*L'` the PSD Hessian entry for directions `D` and `E` is the
Frobenius inner product of `L \ D / L'` and `L \ E / L'`. The Newton solve
uses the upper triangle. Backtracking enforces interiority and sufficient
decrease. Once the scaled gradient test passes, the displayed gap estimate
is `ν/t`, where `ν` counts scalar cones plus the sum of PSD orders. An
uncentered iterate displays `--`. Native convergence uses this numerical
estimate before rational recovery.

### When centering fails

Minimizing `x` over `x, y ≥ 0` has optimum zero, yet
`t*x - log(x) - log(y)` tends to minus infinity as `y` grows. Select
Hypatia directly when such a direction makes centering slow or impossible.

```julia
set_optimizer_attribute(model, "phase2_backend", :hypatia)
set_optimizer_attribute(model, "phase2_float_type", Float64)
set_optimizer_attribute(model, "max_iterations", 80)
```

Direct and fallback Hypatia start from the Phase I center. A failed native
iteration may have moved far along a weakly penalized direction. The dense
QR/Cholesky solve uses a tighter relative gap budget, scaled for the affine
offset, with the homogeneous absolute gap test disabled. A slightly
exterior point moves back toward the center by a fraction chosen to limit
objective loss.

Both routes require an optimal or near-optimal Hypatia status, scaled dual
stationarity and a small absolute difference between the recovered objective
and the numerical dual objective. The comparison uses the same minimization
sign and omits the original additive constant on both sides. A failed retry
retains the native limit. See [Models and results](models.md) for direct
solve statuses.

## Recovering and checking a point

The solver keeps the best objective seen during centering and compares
native and fallback candidates. Phase II rounds free coordinates on a
shared power-of-two grid. This avoids many unrelated denominators in exact
matrix arithmetic. For a numerical interior it tightens the grid first.
When needed it bisects the segment from the best exact interior toward a
better candidate, reusing improvements. Recovery aims to spend at most
one quarter of the effective gap tolerance on objective error.

The final sparse lift restores the original variables. Exact PSD checks
take Schur complements at positive pivots and require a zero remainder
when no positive pivot exists. This admits singular solutions. Numerical
conversion divides large rational values through `BigFloat` to avoid
overflow from converting numerator and denominator separately.

## Parallel arithmetic

Start Julia with `--threads=auto` to allow parallel block assembly and
face checks. RationalSDP uses a private MultiFloat kernel for dense
products in the native barrier methods, including the Phase I normal
matrix and Phase II Gram matrices. It accepts strided matrices and
transpose, adjoint, symmetric or Hermitian views of them. Hypatia and
other packages retain their usual `LinearAlgebra.mul!` methods.

For `C = α*A*B + β*C`, the kernel specializes zero `α` and zero or unit
`β`. With multiple Julia threads, products of work `m*k*n ≥ 16_384` can
use dynamic scheduling even inside a threaded region. At `2_000_000` the
Tullio kernel takes over. Smaller products avoid scheduling overhead.
These thresholds are independent of the [barrier settings](settings.md).
