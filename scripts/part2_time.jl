# Part II — cavity in time (REQUIREMENTS.md R8–R12b).
module Part2Time
include(joinpath(@__DIR__, "common.jl"))
using Optim

ph = Physics()
rep = Report("part2_time.txt")
τ0 = 230.0
wK_lin = linear_mode(MAIN, ph).wK
waists = (("w = 15 µm (slide 9)", 15e-4, BLUE),
          (@sprintf("w = w_K = %.2f µm (Part I cold cavity)", wK_lin * 1e4), wK_lin, ORANGE))

"Self-consistent pulse duration in the crystal: τ such that the cavity mode for Φ̈(τ) has duration τ."
function self_consistent(ph, w)
    g(τ) = (r = time_mode(ph, kerr_time_lens(ph, w, τ)); r.stable ? (r.τ_K - τ)^2 : 1e12)
    res = optimize(g, 20.0, 5000.0, Brent())
    τs = Optim.minimizer(res)
    return τs, sqrt(Optim.minimum(res)), time_mode(ph, kerr_time_lens(ph, w, τs))
end

rep(@sprintf("Time cavity: ψ'' = %.0f fs² per pass, n2 = %.0e cm²/W, ℓ = %.1f mm, W = %.0f nJ, λ = %.0f nm",
             ph.ψ2, ph.n2, ph.ℓ * 10, ph.W * 1e9, ph.λ * 1e7))
rep()
runs = []
for (label, w, col) in waists
    rep("════ $label ════")
    I0 = peak_intensity(ph, w, τ0)
    Φ = kerr_time_lens(ph, w, τ0)
    rep(@sprintf("R8.  I0 = %.4g W/cm², Φ̈ = %.4g fs⁻²  (Kerr phase 4n₂kℓI₀ = %.4f rad)", I0, Φ, Φ * τ0^2))
    Me = time_roundtrip_end(ph, Φ); Mk = time_roundtrip_crystal(ph, Φ)
    rep("R9.  Round trip from end mirror M4 (slide 7):\n" * fmtmat(Me))
    rep("     Round trip from the crystal (slide 8):\n" * fmtmat(Mk))
    tm = time_mode(ph, Φ)
    rep(@sprintf("     stability (A+D)/2 = 1 + 2ψ''Φ̈ = %.5f → %s", tm.m, tm.stable ? "stable" : "UNSTABLE"))
    pk = eigen_param(Mk; upper = true)
    rep(@sprintf("R10. With Φ̈(230 fs): τ at M4 = %.2f fs, τ in crystal = %.2f fs (check from crystal matrix: %.2f fs)",
                 tm.τ_end, tm.τ_K, pulse_duration(pk)))
    τs, resid, ts = self_consistent(ph, w)
    rep(@sprintf("     Self-consistent (Optim/Brent): τ_crystal = %.2f fs, τ_M4 = %.2f fs, (A+D)/2 = %.5f, residual %.1e fs",
                 τs, ts.τ_end, ts.m, resid))
    ph1 = Physics(gauss_time_factor = 1.0)
    τs1, _, _ = self_consistent(ph1, w)
    rep(@sprintf("     (with the slide-3 shortcut W = (πw²/2)τI₀, i.e. no √(π/2): Φ̈(230 fs) = %.4g fs⁻², self-consistent τ = %.2f fs)",
                 kerr_time_lens(ph1, w, τ0), τs1))
    t = cycle_time(ph; w, τ0, N = 400)
    rep(@sprintf("R11. Cycling 400 round trips from an unchirped 230 fs pulse: τ oscillates %.1f–%.1f fs, mean %.1f fs",
                 extrema(t.τ)..., sum(t.τ) / length(t.τ)))
    rep()
    push!(runs, (; label, w, col, t, τs))
end

fig = Figure(size = (900, 420))
ax = Axis(fig[1, 1]; title = "Pulse duration in the crystal, cycling the time cavity",
          subtitle = "Dashed lines: self-consistent duration for each waist",
          xlabel = "Round trip", ylabel = "τ (fs)")
for r in runs
    hlines!(ax, [r.τs]; color = r.col, linestyle = :dash, linewidth = 1)
    lines!(ax, r.t.n, r.t.τ; color = r.col, label = r.label)
end
Legend(fig[2, 1], ax; orientation = :horizontal, tellheight = true, tellwidth = false)
p = savefig("part2_time_cycle.png", fig)
rep("Figure: $p")
end
