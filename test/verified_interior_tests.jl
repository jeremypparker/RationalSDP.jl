@testset "Verified floating-point interior tests" begin
    R = RationalSDP
    Rat = Rational{BigInt}
    rng_state = Ref(UInt64(0x2545F4914F6CDD1D))
    function next_rational()
        # Small deterministic xorshift generator, so tests are reproducible
        # without a Random dependency.
        x = rng_state[]
        x ⊻= x << 13; x ⊻= x >> 7; x ⊻= x << 17
        rng_state[] = x
        return Rat(Int(x % 2001) - 1000, Int((x >> 20) % 97) + 1)
    end
    random_matrix(n) = [next_rational() for _ in 1:n, _ in 1:n]
    symmetric(M) = (M + transpose(M)) / 2

    function agrees(X)
        exact = R._positive_definite_exact(X)
        verified = R._positive_definite_verified_float(X)
        # The float test may be inconclusive, but never wrong.
        @test verified === nothing || verified == exact
        @test R._positive_definite_checked(X, true) == exact
        @test R._positive_definite_checked(X, false) == exact
        return verified
    end

    decided = 0
    for n in (1, 2, 5, 12, 30)
        for _ in 1:4
            G = random_matrix(n)
            pd = G * transpose(G) + Rat(1, 10^6) * Matrix{Rat}(I, n, n)
            decided += agrees(pd) === true
            indefinite = symmetric(random_matrix(n))
            decided += agrees(indefinite) === false
            # Rank-deficient PSD (singular) is never strictly interior.
            v = [next_rational() for _ in 1:n]
            n > 1 && @test agrees(v * transpose(v)) !== true
        end
    end
    # Well-conditioned cases are decided in floating point.
    @test decided >= 30

    # Nearly singular PD: below Float64 resolution, so the filter must defer
    # to exact LDL, which still proves positive definiteness.
    v = Rat[1, 2, 3, 4]
    near = v * transpose(v) + Rat(1, BigInt(10)^40) * Matrix{Rat}(I, 4, 4)
    @test R._positive_definite_verified_float(near) === nothing
    @test R._positive_definite_checked(near, true)
    near_indefinite = v * transpose(v) - Rat(1, BigInt(10)^40) * Matrix{Rat}(I, 4, 4)
    @test R._positive_definite_verified_float(near_indefinite) === nothing
    @test !R._positive_definite_checked(near_indefinite, true)

    # Entries far outside Float64 range are left to exact arithmetic.
    huge = Rat[BigInt(10)^400 0; 0 1]
    @test R._positive_definite_verified_float(huge) === nothing
    @test R._positive_definite_checked(huge, true)
    tiny = Rat[1//BigInt(10)^400 0; 0 1]
    @test R._positive_definite_checked(tiny, true)
    @test !R._positive_definite_checked(Rat[1 0; 1 1], true)  # not symmetric

    block = R.BlockStructure(2, fill(nothing, 3), [1, 2, 3], [(1, 1), (2, 1), (2, 2)], [1, 3])
    for x in (Rat[2, 1, 2, 1], Rat[1, 1, 1, 1], Rat[1, 2, 1, 1], Rat[2, 1, 2, 0])
        @test R._strictly_interior_exact(x, [block], [4]; verified = true) ==
              R._strictly_interior_exact(x, [block], [4])
    end
end

@testset "Phase I dyadic rounding" begin
    R = RationalSDP
    opt = R.Optimizer{Rational{BigInt}}(verbose = false, phase1_rational_rounding = :dyadic)
    coordinates = [1 / 3, -2 / 7, 0.1, 5.0, 0.0]
    tolerance = 1.0e-9
    rounded = R._phase1_exact_recovery_rationalize_coordinates(opt, coordinates, tolerance, "test")
    @test all(abs.(Float64.(rounded) .- coordinates) .<= tolerance)
    # A shared power-of-two grid: every denominator divides 2^bits.
    grid = BigInt(2)^ceil(Int, -log2(tolerance))
    @test all(iszero(rem(grid, denominator(value))) for value in rounded)

    opt_cf = R.Optimizer{Rational{BigInt}}(verbose = false)
    @test opt_cf.settings.phase1_rational_rounding == :continued_fraction
    @test opt_cf.settings.exact_interior_check == :verified_float
    rounded_cf = R._phase1_exact_recovery_rationalize_coordinates(opt_cf, coordinates, tolerance, "test")
    @test rounded_cf[1] == 1 // 3
    @test all(abs.(Float64.(rounded_cf) .- coordinates) .<= tolerance)

    @test_throws ArgumentError R._validate_settings(R.Settings(phase1_rational_rounding = :other))
    @test_throws ArgumentError R._validate_settings(R.Settings(exact_interior_check = :other))
end
