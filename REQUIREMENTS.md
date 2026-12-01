# Project requirements: complete simulation of a mode-locked laser

Source: `Project cavity simulation dec.pptx` (15 slides).

The project simulates a Kerr-lens mode-locked laser cavity in three parts:

1. **In space**: Gaussian beam propagation through the cavity with ABCD matrices.
2. **In time**: Gaussian pulse propagation with the space-time analogy (dispersion ↔ free space, Kerr phase ↔ lens).
3. **Both in time and space**: the two simulations coupled together.

The quantity that links the time and space cavities is the **intracavity pulse energy**

$$
W = I_0 \int_0^\infty e^{-2r^2/w^2}\,2\pi r\,dr \int_{-\infty}^{\infty} e^{-2t^2/\tau^2}\,dt
  = \left(\frac{\pi w^2}{2}\right)\tau_g\sqrt{\frac{\pi}{2}}\,I_0 .
$$

---

## Part I: cavity in space

### Cavity geometry

```
B ──────── L ──────── A ── d2 ── K ── d1 ── C
flat end mirror       lens       Kerr       curved mirror
                      f_A = 5 cm crystal    f_C = 2.5 cm (R = 5 cm)
```

- **B**: flat end mirror.
- **A**: focusing element, $f_A = 5$ cm, at distance $L = 1$ m from B.
- **K**: Kerr crystal (thin Kerr lens, focal length $f$), at $d_2$ from A and $d_1$ from C.
- **C**: curved end mirror, $f_C = 2.5$ cm.
- Total A–C distance: $d = d_1 + d_2$.

**Reference result given on slide 2** (cavity without the Kerr lens, $d$ = A–C distance):

$$
\begin{pmatrix}
-1.52d^2 + 23.3d - 79 & -144.4d^2 + 2242d - 7800 \\
-0.01d^2 + 0.24d - 0.8 & -1.52d^2 + 23.3d - 79
\end{pmatrix}
$$

- Stability ranges: $5 < d < 5.26$ cm (A focuses on C) and $10 < d < 10.26$ cm (C's center of curvature at A's focus).
- Use this as a check for the matrix code. *(Checked: B and the stability ranges match exactly; the code gives A = −1.52d² + **23.2**d − 79, so the slide's 23.3 looks like a typo; C's −0.01 is −0.016 rounded.)*

### Parameters

| Case | $L$ | $d_2$ (A→K) | $d_1$ (K→C) | $d = d_1+d_2$ |
|---|---|---|---|---|
| Main | 1 m | 5.05 cm | 5 cm | 10.05 cm (stability range II) |
| **Extra credit** | 1 m | 5.0 cm | 5.25 cm | 10.25 cm (edge of range II) |

Kerr medium:

- $n_2 = 10^{-15}$ cm²/W
- Crystal thickness $\ell = 2$ mm
- Pulse energy $W = 2$ nJ
- Initial pulse duration $\tau = 230$ fs

Kerr focal length (thin lens):

$$
f = \frac{w_0^2}{4 n_2 \ell I_0} = \frac{\pi w^4 \tau_g}{8 n_2 \ell W}
$$

### Tasks

- [x] **R1.** Calculate the ABCD round-trip matrix starting at B, with the Kerr focal length $f$ as the only parameter.
- [x] **R2.** Calculate the matrix $A_f B_f C_f D_f$ from B to K.
- [x] **R3.** Calculate the beam sizes $w_B$ (at B) and $w_K$ (at K) for the linear cavity, $1/f = 0$.
- [x] **R4.** Calculate the Kerr lens $f$ from $W = 2$ nJ, $\tau = 230$ fs, $w_K$ from R3, $n_2$ and $\ell$.
- [x] **R5. Cycle the beam in the cavity (space):** iterate the q-parameter round trip by round trip,

  $$
  \frac{1}{q_i} = \frac{C + D/q_{i-1}}{A + B/q_{i-1}},
  $$

  recomputing the Kerr lens from the current $w_K$ at each round trip.
- [x] **R6.** Plot $w_B$ against round-trip index.
- [x] **R7 (extra credit).** Repeat R5–R6 with $d_2 = 5.0$ cm and $d_1 = 5.25$ cm.

---

## Part II: cavity in time

### Time cavity

```
M1 ── K (Kerr, time lens Φ̈) ─────── negative dispersion ψ'' ─────── M4
```

The physical cavity is M1, the crystal K between two folding mirrors, a prism pair and M4. Its time equivalent is a time lens (Kerr) plus dispersion.

Parameters:

- Negative dispersion $\psi'' = -2200$ fs²
- Pulse energy 2 nJ
- Initial pulse duration 230 fs
- Beam waist 15 μm
- $n_2 = 10^{-15}$ cm²/W
- $d = 2$ mm (crystal)

**Time lens (Kerr lensing in time):** the nonlinear index $n = n_0 + n_2 I(z,r,t)$ gives the phase

$$
\varphi(t) \approx -n_2 \frac{2\pi}{\lambda_\ell} d I_0 \left(1 - 2\frac{t^2}{\tau_g^2}\right),
\qquad
\ddot\Phi = \left(4 n_2 \frac{2\pi}{\lambda_\ell} d I_0\right)/\tau_g^2
= \frac{8\pi n_2 \ell I_0}{\lambda \tau_{g0}^2}
= \frac{16 n_2 \ell W}{\lambda \tau_{g0}^3 w_0^2}
\quad [\mathrm{s^{-2}}].
$$

Pulse area $A = \pi w^2/2$, and $W = A I_0 \int e^{-2t^2/\tau^2}\,dt$.

**Round-trip matrix** (equivalent space cavity):

$$
\begin{pmatrix} 1+2\psi''\ddot\Phi & 2\psi''(1+\psi''\ddot\Phi) \\ 2\ddot\Phi & 1+2\psi''\ddot\Phi \end{pmatrix}
=
\begin{pmatrix} 1 & \psi'' \\ 0 & 1 \end{pmatrix}
\begin{pmatrix} 1 & 0 \\ \ddot\Phi & 1 \end{pmatrix}
\begin{pmatrix} 1 & 0 \\ \ddot\Phi & 1 \end{pmatrix}
\begin{pmatrix} 1 & \psi'' \\ 0 & 1 \end{pmatrix}
$$

Alternatively, start at the crystal, $\begin{pmatrix}1 & 2\psi''\\0&1\end{pmatrix}\begin{pmatrix}1&0\\2\ddot\Phi&1\end{pmatrix}$, to get the pulse duration in the crystal directly.

- Stability: $\left|\frac{A+D}{2}\right| = |1 + 2\psi''\ddot\Phi| \le 1$, so $-1 \le 2\psi''\ddot\Phi \le 0$.
- Pulse duration at the cavity end: $\dfrac{2}{\tau^2} = \dfrac{\sqrt{4-(A+D)^2}}{2|B|}$.
- Pulse duration in the crystal: transform with $\begin{pmatrix}1&\psi''\\0&1\end{pmatrix}$, so $\dfrac{1}{p_K} = \dfrac{1/p_0}{1 + \psi''/p_0}$.

### Tasks

- [x] **R8.** Calculate the time lens $\ddot\Phi$ from the parameters above.
- [x] **R9.** Build the time-cavity round-trip matrix and check stability.
- [x] **R10.** Find the steady-state pulse duration at the cavity end and in the crystal.
- [x] **R11. Cycle the cavity in time:** iterate the time q-parameter with the same recursion as R5, **recalculating $\ddot\Phi$ at each round trip** from the current pulse duration.
- [x] **R12.** Plot pulse duration against round-trip index (implied by analogy with R6).
- [x] **R12b.** Run Part II twice, once with the fixed 15 μm waist and once with $w_K$ from Part I (R3), and compare the results.

---

## Part III: both in time and space

The slides give no explicit tasks for Part III, only reference material:

- Kerr-lens mode-locked cavity design rules (slide 12):
  - Choose folding angles with $\theta_1 \lesssim \theta_2$ for astigmatism compensation.
  - Use the arm-length ratio $2/3 < d_1/d_2 < 3/4$.
  - Determine $f_1, f_2, d_1, d_2$ from $z_{r0}(\delta = -R_2/2) \approx l/n^2$.
  - Place the aperture in the Brewster plane of the short arm.
  - Align to stability range I, then push toward its limit.
  - Translate the Kerr medium toward the short arm.
- A published example (slides 13–15): a Ti:sapphire ring/linear cavity with a dye jet and a prism pair, plus a plot of linear vs nonlinear beam waist along the cavity.

Inferred requirement:

- [x] **R13.** Couple Parts I and II: at each round trip, use the space waist $w_K$ to compute $\ddot\Phi$ (time) and the pulse duration $\tau$ to compute the Kerr lens $f$ (space). Iterate both together to a joint steady state.
- [x] **R14.** Plot $w_B$ and $\tau$ against round-trip index for the coupled simulation.

---

## Assumptions (to confirm)

- Units: the slide-2 matrix is in **cm**.
- $\tau_g$ in the Kerr-lens formulas is the Gaussian $1/e^2$ intensity half-width used in $W$.
- $\psi'' = -2200$ fs² is the single-pass dispersion; the round-trip matrix applies it twice.
- The reusable ABCD helpers in `matrix_calculator.jl` (`translate`, `refract`) can be extended for this project.

## Decisions (answered 2026-11-30)

- **Wavelength:** $\lambda = 800$ nm (Ti:sapphire).
- **Language:** Julia.
- **Time cavity waist:** run both the fixed 15 μm and $w_K$ from Part I, and compare (R12b).
- **Part III:** coupled iteration only. $w_K$ updates $\ddot\Phi$, $\tau$ updates the Kerr $f$; iterate to a joint steady state and plot $w_B$ and $\tau$ against round trip (R13–R14). No waist-along-cavity profile plot.

## Implementation

| Part | Script | Results | Figure |
|---|---|---|---|
| Core model | `src/LaserCavity.jl` | | |
| I, space | `scripts/part1_space.jl` | `results/part1_space.txt` | `figures/part1_stability.png`, `figures/part1_space_cycle.png` |
| II, time | `scripts/part2_time.jl` | `results/part2_time.txt` | `figures/part2_time_cycle.png` |
| III, coupled | `scripts/part3_coupled.jl` | `results/part3_coupled.txt` | `figures/part3_coupled_cycle.png` |
| Tests | `test/runtests.jl` | 11 passing | |

Run everything with `julia --project=. scripts/run_all.jl`.

## Still open

- [ ] Deliverable format (code only, report, slides) and due date.
- [ ] Peak-intensity convention. Slide 4 gives $W = (\pi w^2/2)\,\tau\sqrt{\pi/2}\,I_0$, but the shortcut formulas on slide 3 ($f = \pi w^4\tau/(8n_2\ell W)$, $\ddot\Phi = 16n_2\ell W/(\lambda\tau^3w^2)$) drop the $\sqrt{\pi/2}$. The code uses the slide-4 form (`gauss_time_factor = √(π/2)`). Setting it to 1 makes the Kerr effect 25% stronger; for example, the self-consistent pulse at w = 15 µm goes from 311 fs to 249 fs.
- [ ] Whether 230 fs is $\tau_g$ (the $1/e^2$ half-width used in the formulas, as assumed) or the FWHM.
