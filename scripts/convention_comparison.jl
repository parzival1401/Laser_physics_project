# Compare the two ways of linking pulse energy and peak intensity:
#   simplified: W = (πw²/2) τ I0          (gauss_time_factor = 1, the default)
#   exact:      W = (πw²/2) τ √(π/2) I0   (gauss_time_factor = √(π/2))
module ConventionComparison
include(joinpath(@__DIR__, "common.jl"))

rep = Report("convention_comparison.txt")
rep("quantity | simplified, W = (πw²/2)τI₀ (default) | exact, with √(π/2)")
ph_simple = Physics(); ph_exact = Physics(gauss_time_factor = sqrt(π / 2))
wK = linear_mode(MAIN, ph_simple).wK; wKe = linear_mode(EXTRA_CREDIT, ph_simple).wK
row(label, f) = rep(@sprintf("%s | %s | %s", label, f(ph_simple), f(ph_exact)))
row("Peak intensity at w_K main, 230 fs (W/cm²)", ph -> @sprintf("%.3g", peak_intensity(ph, wK, 230.0)))
row("Kerr focal length, main (cm)", ph -> @sprintf("%.3g", 1 / kerr_power(ph, wK, 230.0)))
row("Kerr focal length, extra credit (cm)", ph -> @sprintf("%.3g", 1 / kerr_power(ph, wKe, 230.0)))
row("Main cycling w_B range (µm)", ph -> (s = cycle_space(MAIN, ph; N = 300); @sprintf("%.0f–%.0f", (extrema(s.wB) .* 1e4)...)))
row("Time lens Φ̈, w = 15 µm, 230 fs (fs⁻²)", ph -> @sprintf("%.3g", kerr_time_lens(ph, 15e-4, 230.0)))
row("Self-consistent τ, w = 15 µm (fs)", ph -> @sprintf("%.0f", time_self_consistent(ph, 15e-4)[1]))
row("Self-consistent τ, w = w_K (fs)", ph -> @sprintf("%.0f", time_self_consistent(ph, wK)[1]))
row("Joint steady state, main: w_B (µm) / τ (fs)", ph -> (ss = joint_steady_state(MAIN, ph; w_guess = wK, τ_guess = 230.0); @sprintf("%.0f / %.0f", ss.wB * 1e4, ss.τ)))
end
