# Development

Run these commands in the repository root. The package requires Julia
1.11 or later in the 1.x series.

## Build the manual

```sh
julia --project=docs -e "using Pkg; Pkg.instantiate()"
julia --project=docs docs/make.jl
```

Open `docs/build/index.html`. The build runs the README example,
checks setting names, types and defaults, executes Documenter examples and
checks exported docstrings. For a clean checkout the docs and test projects
resolve RationalSDP from the parent directory. Both use released SumOfSquares.
Keep local manifests and generated documentation out of Git.

## Tests and benchmarks

```sh
julia --project=. -e "using Pkg; Pkg.test()"
julia --project=test test/runfasttests.jl
julia --project=test test/runslowtests.jl
```

The first two commands run the standard suite. It checks JuMP and
SumOfSquares integration, exact affine and PSD recovery, reduction and
cache replay, numerical convergence, parameter probes and repeated solves.
The slow suite includes larger log-domain SOS problems. To include the
end-to-end `n = 2` SAIRS regression on a POSIX shell, run

```sh
RATIONALSDP_EXTRA_SLOW_TESTS=1 julia --project=test test/runslowtests.jl
```

In PowerShell use

```powershell
$env:RATIONALSDP_EXTRA_SLOW_TESTS = "1"
julia --project=test test/runslowtests.jl
```

The benchmark environment keeps a tracked manifest. The first two scripts
below read `RATIONALSDP_BENCH_REPS` (default 3). The last warms up both
column orderings before timing them and checks exact feasibility and nullity.

```sh
julia --project=benchmark -e "using Pkg; Pkg.instantiate()"
julia --project=benchmark benchmark/runbenchmarks.jl
julia --project=benchmark benchmark/extraction_benchmarks.jl
julia --project=benchmark benchmark/affine_column_ordering.jl
```

## Finding the implementation

`src/RationalSDP.jl` defines the module. `src/optimizer.jl` loads the
following files from `src/optimizer/`.

| File | Responsibility |
|:--|:--|
| `core.jl` | Optimizer storage, settings, MOI attributes, logging and counters |
| `extraction.jl`, `algebra.jl` | Conic form, exact elimination, coordinate pruning, matrix checks and QR caches |
| `barrier.jl`, `phases.jl` | Barrier derivatives, Newton systems, Hypatia integration and rational recovery |
| `facial_reduction.jl` | Exposing vectors, certification, compact coordinates and checkpoints |
| `quasiconvex.jl` | Parameter detection, substitution and bisection |
| `solve.jl` | Solve order, failure statuses, original-coordinate checks and results |

`src/multifloat_matmul.jl` provides threaded multiplication. For exact
linear algebra failures, look for the operation and underlying library
message. When available, the error helper reads FLINT's message directly
to avoid secondary enum display errors in long-lived Julia sessions.

## CI and releases

CI tests Linux and Windows with Julia 1.11 and current stable Julia. The
stable Linux job processes coverage and uploads `lcov.info` to Codecov.
Configure `CODECOV_TOKEN` as an Actions secret for authenticated uploads.
Use the manual **Slow tests** workflow and its **extra_slow** input for
the longer suites.

The documentation workflow builds pull requests and deploys pushes to
`main` and version tags with Documenter. Set GitHub Pages to serve the
root of `gh-pages` once that branch exists. The development manual is under
`/dev/`. See [Documenter hosting](https://documenter.juliadocs.org/stable/man/hosting/)
for deployment permissions and tagged builds.

For the first release use version `0.1.0`. Review the changes by hand,
including any generated material, and check
[General's registration guidance](https://github.com/JuliaRegistries/General#is-there-any-policy-regarding-the-use-of-llms-in-registered-packages).
Update `Project.toml` before each subsequent release. Push the reviewed
commit, install the Julia Registrator GitHub app if needed, then comment
`@JuliaRegistrator register` on that commit. A new version creates a new
registration PR.

Once General accepts the version, TagBot uses `GITHUB_TOKEN` with repository
contents write access to create a tag and release. Check the
[TagBot setup](https://github.com/JuliaRegistries/TagBot#setup) if repository
policies restrict that permission. For commits changing workflows see
[TagBot's workflow guidance](https://github.com/JuliaRegistries/TagBot#commits-that-modify-workflow-files).
A maintainer can also create the first tag and release manually. Tags created
with `GITHUB_TOKEN` do not automatically trigger the documentation workflow.
