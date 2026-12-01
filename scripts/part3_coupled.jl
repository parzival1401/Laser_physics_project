# Part III — both in time and space (REQUIREMENTS.md R13–R14).
module Part3Coupled
include(joinpath(@__DIR__, "common.jl"))
using Optim

ph = Physics()
rep = Report("part3_coupled.txt")
τ0 = 230.0

"""
Joint steady state: (w_K, τ) such that the space eigenmode for the Kerr lens
f(w_K, τ) has radius w_K at K, and the time eigenmode for Φ̈(w_K, τ) has
duration τ in the crystal. Solved with Nelder–Mead on log-variables.
"""
function joint_steady_state(c, ph; w_guess, τ_guess)
    function next(w, τ)
        M = space_roundtrip(c, kerr_power(ph, w, τ))
        qB = eigen_param(M; upper = false)
        tm = time_mode(ph, kerr_time_lens(ph, w, τ))
        (qB === nothing || !tm.stable) && return nothing
        return beam_radius(propagate(B_to_K(c), qB), ph.λ), tm.τ_K, beam_radius(qB, ph.λ)
    end
    function cost(x)
        w, τ = exp(x[1]), exp(x[2])
        r = next(w, τ)
        r === nothing && return 1e6
        return log(r[1] / w)^2 + log(r[2] / τ)^2
    end
    res = optimize(cost, [log(w_guess), log(τ_guess)], NelderMead(),
                   Optim.Options(g_tol = 1e-16, iterations = 20_000))
    w, τ = exp.(Optim.minimizer(res))
    r = next(w, τ)
    return (; wK = w, τ, wB = r === nothing ? NaN : r[3], resid = sqrt(Optim.minimum(res)),
            f = 1 / kerr_power(ph, w, τ), Φ = kerr_time_lens(ph, w, τ))
end

cases = (("Main cavity", MAIN, BLUE, 400), ("Extra credit", EXTRA_CREDIT, ORANGE, 3000))
sims = []
for (label, c, col, N) in cases
    rep("════ $label (d2 = $(c.d2), d1 = $(c.d1) cm) ════")
    lm = linear_mode(c, ph)
    ss = joint_steady_state(c, ph; w_guess = lm.wK, τ_guess = τ0)
    if isnan(ss.wB) || ss.resid > 1e-6
        rep(@sprintf("R13. No joint steady state found (best residual %.2g)", ss.resid))
    else
        rep(@sprintf("R13. Joint steady state (Optim/Nelder–Mead): w_K = %.3f µm, w_B = %.2f µm, τ = %.2f fs",
                     ss.wK * 1e4, ss.wB * 1e4, ss.τ))
        rep(@sprintf("     Kerr lens f = %.4g cm, time lens Φ̈ = %.4g fs⁻², residual %.1e", ss.f, ss.Φ, ss.resid))
    end
    s = cycle_coupled(c, ph; τ0, N)
    rep(@sprintf("R14. Coupled cycling, %d round trips from the cold-cavity beam and an unchirped 230 fs pulse:", N))
    rep(@sprintf("     w_B %.1f–%.4g µm, w_K %.2f–%.4g µm, τ %.1f–%.4g fs",
                 (extrema(s.wB) .* 1e4)..., (extrema(s.wK) .* 1e4)..., extrema(s.τ)...))
    k = findfirst(>(10τ0), s.τ)
    k === nothing || rep(@sprintf("     τ first exceeds 10× its start (%.0f fs) at round trip %d", 10τ0, s.n[k]))
    rep()
    push!(sims, (; label, col, s, ss, N))
end

fig = Figure(size = (1000, 640))
for (j, r) in enumerate(sims)
    logy = r.label == "Extra credit"
    lw = r.N > 1000 ? 0.8 : 1.5
    ax1 = Axis(fig[1, j]; title = "$(r.label): beam radius at B",
               ylabel = "w_B (µm)")
    lines!(ax1, r.s.n, r.s.wB .* 1e4; color = r.col, linewidth = lw)
    ax2 = Axis(fig[2, j]; title = "$(r.label): pulse duration in crystal", xlabel = "Round trip",
               ylabel = "τ (fs" * (logy ? ", log)" : ")"), yscale = logy ? log10 : identity)
    lines!(ax2, r.s.n, r.s.τ; color = r.col, linewidth = lw)
    if !isnan(r.ss.wB) && r.ss.resid < 1e-6
        hlines!(ax1, [r.ss.wB * 1e4]; color = INK2, linestyle = :dash, linewidth = 1)
        hlines!(ax2, [r.ss.τ]; color = INK2, linestyle = :dash, linewidth = 1)
    end
end
Label(fig[0, :], "Coupled space–time cycling (dashed: joint steady state)"; halign = :left,
      font = :bold, fontsize = 17)
p = savefig("part3_coupled_cycle.png", fig)
rep("Figure: $p")
end
