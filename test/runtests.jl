# julia --project=. test/runtests.jl
module LaserCavityTests
include(joinpath(@__DIR__, "..", "src", "LaserCavity.jl"))
using .LaserCavity, Test, LinearAlgebra

@testset "LaserCavity" begin
    ph = Physics()
    rt(d) = space_roundtrip(SpaceCavity(d2 = d, d1 = 0.0), 0.0)
    coef(i, j) = (y0 = rt(0.0)[i, j]; y1 = rt(1.0)[i, j]; y2 = rt(2.0)[i, j];
                  a = (y2 - 2y1 + y0) / 2; (a, y1 - y0 - a, y0))
    @testset "cold-cavity matrix vs expected polynomial" begin
        @test all(isapprox.(coef(1, 2), (-144.4, 2242.0, -7800.0); rtol = 1e-3))
        @test all(isapprox.(coef(1, 1), (-1.52, 23.2, -79.0); rtol = 1e-3))   # reference value rounds to 23.3
        @test coef(1, 1) == coef(2, 2)
        for d in (5.1, 10.1)
            @test det(rt(d)) ≈ 1
        end
        m(d) = (M = rt(d); (M[1, 1] + M[2, 2]) / 2)
        @test abs(m(5.13)) < 1 && abs(m(10.13)) < 1
        @test abs(m(4.99)) > 1 && abs(m(5.27)) > 1 && abs(m(9.99)) > 1 && abs(m(10.27)) > 1
    end
    @testset "quadratic in 1/f" begin
        M0, M1, M2 = roundtrip_polynomial(EXTRA_CREDIT)
        P = 0.37
        @test M0 + M1 * P + M2 * P^2 ≈ space_roundtrip(EXTRA_CREDIT, P)
    end
    @testset "eigenmodes are self-consistent" begin
        lm = linear_mode(MAIN, ph)
        @test propagate(lm.M, lm.qB) ≈ lm.qB
        Φ = kerr_time_lens(ph, 15e-4, 230.0)
        tm = time_mode(ph, Φ)
        pk = eigen_param(time_roundtrip_crystal(ph, Φ); upper = false)
        @test pulse_duration(pk) ≈ tm.τ_K
    end
    @testset "damping keeps the eigenmode and converges onto it" begin
        lm = linear_mode(MAIN, ph)
        @test propagate(damp(lm.M, -0.1), lm.qB) ≈ lm.qB
        s = cycle_space(MAIN, ph; N = 400, ε = -0.1, q0 = q_waist(500e-4, ph.λ))
        @test s.wB[end] ≈ s.wB[end-1] rtol = 1e-6
    end
    @testset "Gaussian pulse through dispersion" begin
        τ, ψ = 100.0, 5000.0
        @test pulse_duration(propagate(translate(ψ), p_unchirped(τ))) ≈ τ * sqrt(1 + 4ψ^2 / τ^4)
    end
end
end
