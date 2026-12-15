@testset "Phase II numerics" begin
    R = RationalSDP
    Rat = Rational{BigInt}

    @testset "Projected barrier derivatives" begin
        blocks = R.NumericBlock[
            R.NumericBlock(R.BlockStructure(
                2, fill(nothing, 3), [1, 2, 3], [(1, 1), (2, 1), (2, 2)], [1, 3],
            )),
            R.NumericBlock(R.BlockStructure(1, [nothing], [4], [(1, 1)], [4])),
        ]
        positive_scalars = [5, 6]
        for F in (Float64, R.Float64x2)
            x = F[2, 1//2, 3, 5//4, 1//4, 2, 0]
            basis = F[1 2; -1 1; 2 -1; 1 0; 0 1; 1 -2; 2 3]
            reference_value, reference_grad, full_hess =
                R._barrier_value_grad_hess(x, blocks, positive_scalars, R.Settings())
            result = R._phase2_barrier_derivatives(x, basis, blocks, positive_scalars)
            barrier_value, grad, hess = result
            tolerance = 100 * eps(F)
            @test isapprox(barrier_value, reference_value; rtol = tolerance)
            @test isapprox(grad, reference_grad; rtol = tolerance)
            @test isapprox(Hermitian(hess), basis' * full_hess * basis; rtol = tolerance)

            @test R._phase2_barrier_derivatives(
                x, basis, blocks, positive_scalars; compute_hessian = false,
            ) == (barrier_value, grad, nothing)
        end
    end

    @testset "Shared QR preserves affine coordinates" begin
        particular = Rat[1//3, 0, 1, -2]
        nullspace = Rat[1 2; 0 1; -1 1//2; 1//3 -2]
        coordinates = Rat[2//3, -1//4]
        trial = particular + nullspace * coordinates
        for F in (Float64, R.Float64x2)
            affine = R._numeric_affine_data(particular, nullspace, F)
            N = R._numeric_nullspace!(affine)
            factor = R._nullspace_factor!(affine)
            tolerance = 100 * eps(F)
            @test isapprox(N' * N, Matrix{F}(I, 2, 2); rtol = tolerance)
            @test R._numeric_nullspace!(affine) === N
            @test isapprox(
                R._affine_coordinates(R._to_working_array(F, trial), affine),
                R._to_working_array(F, coordinates);
                rtol = tolerance,
            )
            @test R._nullspace_factor!(affine) === factor
        end

        fixed = R._numeric_affine_data(particular, zeros(Rat, 4, 0), Float64)
        @test size(R._numeric_nullspace!(fixed)) == (4, 0)
        @test isempty(R._affine_coordinates(R._to_working_array(Float64, particular), fixed))
    end

    @testset "Direct Hypatia through JuMP" begin
        model = rational_model(Rat)
        @test get_optimizer_attribute(model, "phase2_backend") == :native
        set_optimizer_attribute(model, "phase2_backend", "hypatia")
        @test get_optimizer_attribute(model, "phase2_backend") == :hypatia
        set_optimizer_attribute(model, "phase2_hypatia_fallback", false)
        set_optimizer_attribute(model, "phase2_float_type", Float64)
        set_optimizer_attribute(model, "optimality_gap_tolerance", 1e-5)
        @variable(model, X[1:2, 1:2], PSD)
        @constraint(model, X[1, 1] == 1)
        @constraint(model, X[2, 2] == 1)
        @objective(model, Max, 7 + 2 * X[1, 2])

        # A limit still permits an exactly feasible result. Reusing the model
        # with a larger budget must clear the previous termination status.
        set_optimizer_attribute(model, "max_iterations", 1)
        optimize!(model)
        @test termination_status(model) == MOI.ITERATION_LIMIT
        @test occursin("Hypatia iteration limit", raw_status(model))
        @test primal_status(model) == MOI.FEASIBLE_POINT
        @test is_psd_exact(value.(X))
        @test objective_value(model) == 7 + 2 * value(X[1, 2])

        set_optimizer_attribute(model, "max_iterations", 80)
        optimize!(model)
        @test termination_status(model) == MOI.OPTIMAL
        @test primal_status(model) == MOI.FEASIBLE_POINT
        @test value(X[1, 1]) == value(X[2, 2]) == 1
        @test is_psd_exact(value.(X))
        @test objective_value(model) == 7 + 2 * value(X[1, 2])
        @test 0 <= 9 - objective_value(model) <= 1//100000
    end

    @testset "Hypatia termination requires stationarity and a recovered gap" begin
        H = R.Hypatia.Solvers
        reason = R._phase2_hypatia_termination
        @test reason(H.NearOptimal, 1e-8, 1e-6) == :optimal
        @test reason(H.Optimal, 1e-4, 1e-6) == :hypatia_accuracy_limit
        @test reason(H.NearOptimal, Inf, 1e-6) == :hypatia_accuracy_limit
        @test reason(H.Optimal, NaN, 1e-6) == :hypatia_accuracy_limit
        @test reason(H.IterationLimit, 0.0, 1e-6) == :hypatia_iteration_limit
        @test reason(H.SlowProgress, 0.0, 1e-6) == :hypatia_slow_progress
        @test reason(H.NumericalFailure, 0.0, 1e-6) == :hypatia_numerical_error
    end

    @testset "Independent Phase II float type" begin
        model = rational_model(Rat)
        @test get_optimizer_attribute(model, "phase2_float_type") === R.Float64x2
        set_optimizer_attribute(model, "phase2_float_type", Float64)
        @test get_optimizer_attribute(model, "phase2_float_type") === Float64
        set_optimizer_attribute(model, "phase2_float_type", "auto")
        @test get_optimizer_attribute(model, "phase2_float_type") === R.Float64x2
        @test_throws ErrorException set_optimizer_attribute(model, "phase2_float_type", Int)

        set_optimizer_attribute(model, "phase2_float_type", "Float64")
        set_optimizer_attribute(model, "phase2_hypatia_fallback", false)
        set_optimizer_attribute(model, "optimality_gap_tolerance", "1e-5")
        @test get_optimizer_attribute(model, "phase1_hypatia_float_type") === R.Float64x2
        @variable(model, X[1:2, 1:2], PSD)
        @constraint(model, X[1, 1] == 2)
        @constraint(model, X[2, 2] == 3)
        @constraint(model, 1//3 <= X[1, 2] <= 1)
        @objective(model, Max, X[1, 2])
        optimize!(model)

        @test termination_status(model) == MOI.OPTIMAL
        @test primal_status(model) == MOI.FEASIBLE_POINT
        values = value.(X)
        @test eltype(values) === Rat
        @test values[1, 1] == 2
        @test values[2, 2] == 3
        @test 99999//100000 <= values[1, 2] <= 1
        @test is_psd_exact(values)
    end

    @testset "Native Phase II optimality is checked on the recovered exact point" begin
        gap = R._phase2_native_recovered_gap
        # Recovery that keeps (or improves) the central objective adds nothing.
        @test gap(1e-20, 0.0, 0.0) == 1e-20
        @test gap(1e-20, 0.0, -1.0) == 1e-20
        # Recovery that falls back towards the anchor adds the objective lost.
        @test gap(1e-20, 0.0, 0.5) == 0.5 + 1e-20
        @test gap(Inf, 0.0, 0.0) == Inf
        @test gap(1e-20, Inf, 0.0) == Inf

        function lp_model()
            model = rational_model(Rat)
            @variable(model, x >= 0)
            @variable(model, y >= 0)
            @constraint(model, x + y == 1)
            @objective(model, Min, x)
            return model, x, y
        end

        model, x, y = lp_model()
        optimize!(model)
        @test termination_status(model) == MOI.OPTIMAL
        @test 0 < value(x) <= 1//10^16

        # Rounding on a 1/4 grid without bisection cannot reproduce the
        # boundary optimum, so recovery falls back to the Phase I anchor
        # x = 1/2. The numerical barrier gap alone met the tolerance; the
        # returned exact point does not, and must not be labelled optimal.
        model, x, y = lp_model()
        set_optimizer_attribute(model, "rational_tolerance", "0.25")
        set_optimizer_attribute(model, "exact_refinement_bisections", 0)
        optimize!(model)
        @test termination_status(model) == MOI.OTHER_LIMIT
        @test occursin("recovered exact point did not meet", raw_status(model))
        @test primal_status(model) == MOI.FEASIBLE_POINT
        @test value(x) + value(y) == 1
        @test value(x) > 0 && value(y) > 0
        @test objective_value(model) == value(x) == 1//2
    end
end
