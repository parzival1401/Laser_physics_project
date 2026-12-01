# Part I — cavity in space (REQUIREMENTS.md R1–R7).
module Part1Space
include(joinpath(@__DIR__, "common.jl"))

ph = Physics()
rep = Report("part1_space.txt")
τ0 = 230.0

# ── Check against slide 2: cold-cavity matrix as a polynomial in d ──
rt_d(d) = space_roundtrip(SpaceCavity(d2 = d, d1 = 0.0), 0.0)
rep("Slide-2 check: cold-cavity round-trip matrix vs d = A–C distance (cm)")
for (i, j, name) in ((1, 1, "A"), (1, 2, "B"), (2, 1, "C"), (2, 2, "D"))
    y0, y1, y2 = rt_d(0.0)[i, j], rt_d(1.0)[i, j], rt_d(2.0)[i, j]
    a = (y2 - 2y1 + y0) / 2; b = y1 - y0 - a
    rep(@sprintf("  %s(d) = %+.6g d² %+.6g d %+.6g", name, a, b, y0))
end
ds = range(4.9, 10.4; length = 1_100_001)
m_d = [(M = rt_d(d); (M[1, 1] + M[2, 2]) / 2) for d in ds]
stable = abs.(m_d) .< 1
edges = ds[findall(diff(stable) .!= 0)]
rep("  stability ranges (cm): " * join((@sprintf("%.4f–%.4f", edges[k], edges[k+1]) for k in 1:2:length(edges)), ", "))
rep("  slide 2: 5 < d < 5.26 and 10 < d < 10.26")
rep()

for (label, c) in (("MAIN (d2 = 5.05, d1 = 5 cm)", MAIN), ("EXTRA CREDIT (d2 = 5.0, d1 = 5.25 cm)", EXTRA_CREDIT))
    rep("════ $label ════")
    M0, M1, M2 = roundtrip_polynomial(c)
    rep("R1. Round-trip matrix from B, M(P) = M0 + M1·P + M2·P², P = 1/f (cm⁻¹):")
    rep("M0 =\n" * fmtmat(M0)); rep("M1 =\n" * fmtmat(M1)); rep("M2 =\n" * fmtmat(M2))
    rep("R2. Matrix B → K (A_f B_f C_f D_f):\n" * fmtmat(B_to_K(c)))
    lm = linear_mode(c, ph)
    m = (lm.M[1, 1] + lm.M[2, 2]) / 2
    rep(@sprintf("R3. Cold cavity (1/f = 0): (A+D)/2 = %.5f, w_B = %.2f µm, w_K = %.3f µm", m, lm.wB * 1e4, lm.wK * 1e4))
    I0 = peak_intensity(ph, lm.wK, τ0); P = kerr_power(ph, lm.wK, τ0)
    rep(@sprintf("R4. Kerr lens at w_K, τ = %.0f fs, W = %.0f nJ: I0 = %.4g W/cm², f = %.4g cm", τ0, ph.W * 1e9, I0, 1 / P))
    Mh = space_roundtrip(c, P)
    rep(@sprintf("    hot cavity with this f: (A+D)/2 = %.5f", (Mh[1, 1] + Mh[2, 2]) / 2))
    rep()
end

# ── R5–R7: cycle the beam ──
N_main, N_ec = 300, 3000
s_main = cycle_space(MAIN, ph; τ = τ0, N = N_main)
s_ec = cycle_space(EXTRA_CREDIT, ph; τ = τ0, N = N_ec)
rep("R5/R6. Cycling (Kerr lens recomputed from w_K every round trip, τ = 230 fs):")
rep(@sprintf("  MAIN: w_B oscillates %.1f–%.1f µm over %d round trips; f ranges %.3g–%.3g cm",
             (extrema(s_main.wB) .* 1e4)..., N_main, extrema(s_main.f)...))
onset = findfirst(>(2 * s_ec.wB[1]), s_ec.wB)
rep(@sprintf("  EXTRA CREDIT: w_B stays %.1f–%.1f µm for the first 200 round trips;",
             (extrema(s_ec.wB[1:200]) .* 1e4)...))
rep(onset === nothing ? "    no divergence within $N_ec round trips" :
    @sprintf("    first exceeds 2× its start at round trip %d; max %.3g µm", s_ec.n[onset], maximum(s_ec.wB) * 1e4))

# ── Figures ──
fig = Figure(size = (900, 360))
for (k, (lo, hi, title)) in enumerate(((4.98, 5.29, "Stability range I"), (9.98, 10.29, "Stability range II")))
    ax = Axis(fig[1, k]; title, xlabel = "A–C distance d (cm)", ylabel = k == 1 ? "(A + D)/2" : "",
              limits = (lo, hi, -2.5, 2.5))
    band!(ax, [lo, hi], [-1, -1], [1, 1]; color = (INK2, 0.08))
    hlines!(ax, [-1, 1]; color = INK2, linestyle = :dash, linewidth = 1)
    sel = lo .<= ds .<= hi
    lines!(ax, collect(ds[sel][1:50:end]), m_d[sel][1:50:end]; color = INK)
    if k == 2
        for (c, col, lab) in ((MAIN, BLUE, "main, d = 10.05"), (EXTRA_CREDIT, ORANGE, "extra credit, d = 10.25"))
            d = c.d1 + c.d2; M = space_roundtrip(c, 0.0)
            scatter!(ax, [d], [(M[1, 1] + M[2, 2]) / 2]; color = col, markersize = 12,
                     strokecolor = :white, strokewidth = 2, label = lab)
        end
        axislegend(ax; position = :lb)
    end
end
p1 = savefig("part1_stability.png", fig)

fig = Figure(size = (900, 640))
nshow = 60
ax1 = Axis(fig[1, 1]; title = "Main cavity: beam radius at B (first $nshow of $N_main round trips)",
           xlabel = "Round trip", ylabel = "w_B (µm)", limits = (nothing, (690, 758)))
hlines!(ax1, [s_main.wB[1] * 1e4]; color = INK2, linestyle = :dash, linewidth = 1)
text!(ax1, nshow, s_main.wB[1] * 1e4; text = "cold-cavity mode", align = (:right, :top),
      color = INK2, fontsize = 12, offset = (0, -3))
scatterlines!(ax1, s_main.n[1:nshow+1], s_main.wB[1:nshow+1] .* 1e4; color = BLUE,
              markersize = 8, strokecolor = :white, strokewidth = 1)
ax2 = Axis(fig[2, 1]; title = "Extra credit: beam radius at B (all $N_ec round trips)",
           xlabel = "Round trip", ylabel = "w_B (µm, log scale)", yscale = log10)
lines!(ax2, s_ec.n, s_ec.wB .* 1e4; color = ORANGE, linewidth = 0.8)
p2 = savefig("part1_space_cycle.png", fig)
rep(); rep("Figures: $p1\n         $p2")
end
