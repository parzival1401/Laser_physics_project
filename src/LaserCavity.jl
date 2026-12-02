"""
    LaserCavity

ABCD-matrix simulation of a Kerr-lens mode-locked laser:

- in **space**: a Gaussian beam with complex parameter `q`, where
  `1/q = 1/R - i λ/(π w²)`;
- in **time**: a Gaussian pulse with complex parameter `p`, where
  `1/p = 1/R - i/σ` with `σ = τ²/2`, i.e. `Im(1/p) = -2/τ²`;
- **coupled**: the beam radius at the crystal sets the time lens, and the
  pulse duration sets the Kerr lens.

Units: lengths in cm, times in fs, energy in J, intensity in W/cm².
`τ` is the Gaussian half-width of the intensity, `I(t) ∝ exp(-2t²/τ²)`.
"""
module LaserCavity

using LinearAlgebra, Printf, Optim

export Physics, SpaceCavity, MAIN, EXTRA_CREDIT,
       translate, thin_lens, time_lens, propagate, damp,
       beam_radius, q_waist, pulse_duration, p_unchirped, eigen_param,
       peak_intensity, kerr_power, kerr_time_lens,
       B_to_K, space_roundtrip, roundtrip_polynomial, linear_mode,
       time_roundtrip_end, time_roundtrip_crystal, time_mode,
       cycle_space, cycle_time, cycle_coupled,
       time_self_consistent, joint_steady_state

# ───────────────────────── physical constants ─────────────────────────

"""
Physical parameters of the cavity and pulse.

The pulse energy and peak intensity are linked by `W = (πw²/2) τ I₀`
(`gauss_time_factor = 1`), which gives `f = πw⁴τ/(8n₂ℓW)` and
`Φ̈ = 16n₂ℓW/(λτ³w²)`. Setting `gauss_time_factor = √(π/2)` uses the exact
time integral of the Gaussian pulse instead.
"""
Base.@kwdef struct Physics
    λ::Float64  = 800e-7     # wavelength, cm (800 nm)
    n2::Float64 = 1e-15      # nonlinear index, cm²/W
    ℓ::Float64  = 0.2        # crystal thickness, cm (2 mm)
    W::Float64  = 2e-9       # intracavity pulse energy, J (2 nJ)
    ψ2::Float64 = -2200.0    # one-pass group-delay dispersion, fs²
    gauss_time_factor::Float64 = 1.0
end

# ───────────────────────── 2×2 ray matrices ─────────────────────────

"Free propagation over `d` (cm in space, or GDD in fs² in time)."
translate(d) = [1.0 d; 0.0 1.0]

"Thin lens of power `P = 1/f` (so `P = 0` is no lens)."
thin_lens(P) = [1.0 0.0; -P 1.0]

"Time lens of strength `Φ̈` (fs⁻²): `[1 0; Φ̈ 1]`."
time_lens(Φ) = [1.0 0.0; Φ 1.0]

"""
    damp(M, ε)

Damped round trip `M + iε·I`. The cavity eigenmode is unchanged (adding a
multiple of the identity keeps the eigenvectors); a mismatched beam or pulse
now spirals onto it instead of oscillating around it. With the convention
`Im(1/q) < 0` used here, damping needs `ε < 0`.
"""
damp(M, ε) = ε == 0 ? M : M + im * ε * I

"Apply an ABCD matrix to a complex beam/pulse parameter."
propagate(M, q) = (M[1, 1] * q + M[1, 2]) / (M[2, 1] * q + M[2, 2])

# ───────────────────────── complex parameters ─────────────────────────

"Beam radius `w` (cm) from `q`, using `Im(1/q) = -λ/(πw²)`."
beam_radius(q, λ) = sqrt(λ / (π * abs(imag(1 / q))))

"`q` of a beam waist of radius `w` (cm): `q = i π w²/λ`."
q_waist(w, λ) = im * π * w^2 / λ

"Pulse duration `τ` (fs) from `p`, using `Im(1/p) = -2/τ²`."
pulse_duration(p) = sqrt(2 / abs(imag(1 / p)))

"`p` of an unchirped pulse of duration `τ` (fs): `1/p = -2i/τ²`."
p_unchirped(τ) = 1 / (-2im / τ^2)

"""
    eigen_param(M; upper)

Self-consistent complex parameter of the round-trip matrix `M`, or `nothing`
when the cavity is unstable (`|A+D|/2 ≥ 1`). `upper = false` picks
`Im(1/q) < 0` and `Im(1/p) < 0` (the convention used here for both).
"""
function eigen_param(M; upper::Bool)
    A, B, D = M[1, 1], M[1, 2], M[2, 2]
    m = (A + D) / 2
    abs(m) < 1 || return nothing
    s = upper ? 1 : -1
    return 1 / ((D - A) / (2B) + s * im * sqrt(1 - m^2) / abs(B))
end

# ───────────────────────── Kerr effect ─────────────────────────

"Peak intensity (W/cm²) of a Gaussian pulse of radius `w` (cm) and duration `τ` (fs)."
peak_intensity(ph::Physics, w, τ) =
    ph.W / ((π * w^2 / 2) * (τ * 1e-15) * ph.gauss_time_factor)

"Kerr lens power `1/f = 4 n₂ ℓ I₀ / w²` (cm⁻¹)."
kerr_power(ph::Physics, w, τ) = 4 * ph.n2 * ph.ℓ * peak_intensity(ph, w, τ) / w^2

"Time lens `Φ̈ = 8π n₂ ℓ I₀ / (λ τ²)` (fs⁻²)."
kerr_time_lens(ph::Physics, w, τ) =
    8π * ph.n2 * ph.ℓ * peak_intensity(ph, w, τ) / (ph.λ * τ^2)

# ───────────────────────── cavity in space ─────────────────────────

"""
Space cavity `B ── L ── A ── d2 ── K ── d1 ── C` (cm).

B is a flat end mirror, A a lens of focal length `fA`, K the Kerr crystal
(thin lens), and C a curved end mirror of focal length `fC`.
"""
Base.@kwdef struct SpaceCavity
    L::Float64  = 100.0
    fA::Float64 = 5.0
    d2::Float64 = 5.05
    d1::Float64 = 5.0
    fC::Float64 = 2.5
end

"Main configuration: d₂ = 5.05 cm, d₁ = 5 cm."
const MAIN = SpaceCavity()
"Extra-credit configuration: d₂ = 5.0 cm, d₁ = 5.25 cm."
const EXTRA_CREDIT = SpaceCavity(d2 = 5.0, d1 = 5.25)

"Matrix from B to K (`A_f B_f C_f D_f`), before the Kerr lens."
B_to_K(c::SpaceCavity) = translate(c.d2) * thin_lens(1 / c.fA) * translate(c.L)
K_to_B(c::SpaceCavity) = translate(c.L) * thin_lens(1 / c.fA) * translate(c.d2)
K_C_K(c::SpaceCavity) = translate(c.d1) * thin_lens(1 / c.fC) * translate(c.d1)

"""
    space_roundtrip(c, P = 0.0)

Round-trip matrix starting at B, with Kerr lens power `P = 1/f` crossed
twice (going to C and coming back).
"""
space_roundtrip(c::SpaceCavity, P = 0.0) =
    K_to_B(c) * thin_lens(P) * K_C_K(c) * thin_lens(P) * B_to_K(c)

"""
    roundtrip_polynomial(c) -> (M0, M1, M2)

Each element of the round-trip matrix is a quadratic in `P = 1/f`:
`M(P) = M0 + M1 P + M2 P²`. Exact, from three evaluations.
"""
function roundtrip_polynomial(c::SpaceCavity)
    M0 = space_roundtrip(c, 0.0)
    Mp = space_roundtrip(c, 1.0)
    Mm = space_roundtrip(c, -1.0)
    return M0, (Mp - Mm) / 2, (Mp + Mm) / 2 - M0
end

"""
    linear_mode(c, ph)

Eigenmode of the cold cavity (`1/f = 0`): `q` and beam radius at B and K.
"""
function linear_mode(c::SpaceCavity, ph::Physics)
    M = space_roundtrip(c, 0.0)
    qB = eigen_param(M; upper = false)
    qB === nothing && error("cold cavity is unstable: (A+D)/2 = $((M[1,1] + M[2,2]) / 2)")
    qK = propagate(B_to_K(c), qB)
    return (; M, qB, qK, wB = beam_radius(qB, ph.λ), wK = beam_radius(qK, ph.λ))
end

# ───────────────────────── cavity in time ─────────────────────────

"Round trip starting at the far end mirror M4: ψ'', crystal twice, ψ''."
time_roundtrip_end(ph::Physics, Φ) =
    translate(ph.ψ2) * time_lens(Φ) * time_lens(Φ) * translate(ph.ψ2)

"Round trip starting at the crystal: crystal twice, then 2ψ''."
time_roundtrip_crystal(ph::Physics, Φ) = translate(2ph.ψ2) * time_lens(2Φ)

"""
    time_mode(ph, Φ)

Steady state of the time cavity for a fixed time lens `Φ`: stability
parameter `(A+D)/2`, pulse duration at the end mirror and in the crystal.
"""
function time_mode(ph::Physics, Φ)
    Me = time_roundtrip_end(ph, Φ)
    m = (Me[1, 1] + Me[2, 2]) / 2
    pe = eigen_param(Me; upper = false)
    pe === nothing && return (; Φ, m, stable = false, τ_end = NaN, τ_K = NaN)
    pK = propagate(translate(ph.ψ2), pe)          # M4 → crystal
    return (; Φ, m, stable = true, τ_end = pulse_duration(pe), τ_K = pulse_duration(pK))
end

# ───────────────────────── cycling round trips ─────────────────────────

"""
    cycle_space(c, ph; τ = 230.0, N = 200, q0 = linear_mode(c, ph).qB)

Cycle the beam in the space cavity. Each round trip computes the
beam radius at K, the Kerr lens from it (pulse duration `τ` held fixed),
and propagates `q` at B through the round-trip matrix, damped by `ε`
(see [`damp`](@ref); `ε = 0` is the undamped cavity).
"""
function cycle_space(c::SpaceCavity, ph::Physics; τ = 230.0, N = 200, ε = 0.0,
                     q0 = linear_mode(c, ph).qB)
    MBK = B_to_K(c)
    wB = Float64[]; wK = Float64[]; f = Float64[]
    q = q0
    for i in 0:N
        wk = beam_radius(propagate(MBK, q), ph.λ)
        push!(wB, beam_radius(q, ph.λ)); push!(wK, wk)
        i == N && break
        P = kerr_power(ph, wk, τ)
        push!(f, 1 / P)
        q = propagate(damp(space_roundtrip(c, P), ε), q)
    end
    return (; n = 0:N, wB, wK, f)
end

"""
    cycle_time(ph; w, τ0 = 230.0, N = 200)

Cycle the pulse in the time cavity, with the reference plane at
the crystal. `Φ̈` is recalculated at each round trip from the current pulse
duration, with a fixed beam radius `w` (cm) in the crystal.
"""
function cycle_time(ph::Physics; w, τ0 = 230.0, N = 200, ε = 0.0)
    τ = Float64[]; Φs = Float64[]; m = Float64[]
    p = p_unchirped(τ0)
    for i in 0:N
        t = pulse_duration(p)
        push!(τ, t)
        i == N && break
        Φ = kerr_time_lens(ph, w, t)
        push!(Φs, Φ); push!(m, 1 + 2ph.ψ2 * Φ)
        p = propagate(damp(time_roundtrip_crystal(ph, Φ), ε), p)
    end
    return (; n = 0:N, τ, Φ = Φs, m)
end

"""
    cycle_coupled(c, ph; τ0 = 230.0, N = 200, q0 = linear_mode(c, ph).qB)

Part III: space and time cycled together. Each round trip, the beam radius
at K and the pulse duration in the crystal set both the Kerr lens `1/f`
(space) and the time lens `Φ̈` (time).
"""
function cycle_coupled(c::SpaceCavity, ph::Physics; τ0 = 230.0, N = 200, ε = 0.0,
                       q0 = linear_mode(c, ph).qB)
    MBK = B_to_K(c)
    wB = Float64[]; wK = Float64[]; τ = Float64[]; f = Float64[]; Φs = Float64[]
    q = q0; p = p_unchirped(τ0)
    for i in 0:N
        wk = beam_radius(propagate(MBK, q), ph.λ)
        t = pulse_duration(p)
        push!(wB, beam_radius(q, ph.λ)); push!(wK, wk); push!(τ, t)
        i == N && break
        P = kerr_power(ph, wk, t)
        Φ = kerr_time_lens(ph, wk, t)
        push!(f, 1 / P); push!(Φs, Φ)
        q = propagate(damp(space_roundtrip(c, P), ε), q)
        p = propagate(damp(time_roundtrip_crystal(ph, Φ), ε), p)
    end
    return (; n = 0:N, wB, wK, τ, f, Φ = Φs)
end

"""
    time_self_consistent(ph, w)

Pulse duration τ (fs) in the crystal that reproduces itself: the time-cavity
eigenmode for `Φ̈(w, τ)` has duration `τ`. Solved with Optim's Brent method.
Returns `(τ, residual, mode)`.
"""
function time_self_consistent(ph::Physics, w)
    g(τ) = (r = time_mode(ph, kerr_time_lens(ph, w, τ)); r.stable ? (r.τ_K - τ)^2 : 1e12)
    res = optimize(g, 20.0, 5000.0, Brent())
    τs = Optim.minimizer(res)
    return τs, sqrt(Optim.minimum(res)), time_mode(ph, kerr_time_lens(ph, w, τs))
end

"""
Joint steady state: (w_K, τ) such that the space eigenmode for the Kerr lens
f(w_K, τ) has radius w_K at K, and the time eigenmode for Φ̈(w_K, τ) has
duration τ in the crystal. Solved with Nelder–Mead on log-variables.
"""
function joint_steady_state(c::SpaceCavity, ph::Physics; w_guess, τ_guess)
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

end # module
