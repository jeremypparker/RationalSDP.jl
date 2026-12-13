@testset "Exact constraint results" begin
    @testset "Squared parameter in a $kind constraint" for kind in (:scalar, :psd)
        model = rational_model(Rational{BigInt})
        set_optimizer_attribute(model, "quasiconvex_bisection_iterations", 8)
        @variable(model, 0 <= gamma <= 2)
        @objective(model, Min, gamma)
        if kind == :scalar
            c = @constraint(model, gamma^2 >= 1)
        else
            c = @constraint(model, Symmetric([gamma^2 - 1 0; 0 1]) in PSDCone())
        end

        optimize!(model)
        @test primal_status(model) == MOI.FEASIBLE_POINT
        g = value(gamma)
        @test g == 1
        @test g^2 >= 1
        # Query the solver directly so JuMP cannot reconstruct a missing value.
        primal = MOI.get(unsafe_backend(model), MOI.ConstraintPrimal(), optimizer_index(c))
        @test primal == (kind == :scalar ? g^2 : [g^2 - 1, 0, 1])
    end

    @testset "ConstraintPrimal after affine elimination" begin
        Q = Rational{BigInt}
        opt = RationalSDP.Optimizer{Q}(verbose = false)
        x = MOI.add_variable(opt)
        f = MOI.ScalarAffineFunction([MOI.ScalarAffineTerm(Q(2), x)], Q(3))
        c = MOI.add_constraint(opt, f, MOI.EqualTo(Q(7)))
        for free_variable in (false, true)
            # Exercise both the unique point and the constant-on-a-subspace exits.
            free_variable && MOI.add_variable(opt)
            MOI.optimize!(opt)
            @test MOI.get(opt, MOI.TerminationStatus()) == MOI.OPTIMAL
            @test MOI.get(opt, MOI.VariablePrimal(), x) == 2
            @test MOI.get(opt, MOI.ConstraintPrimal(), c) == 7
            @test_throws MOI.ResultIndexBoundsError MOI.get(opt, MOI.ConstraintPrimal(2), c)
        end
    end
end
