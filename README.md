# Kerr-lens mode-locked laser: cavity simulation

ABCD-matrix simulation of a Kerr-lens mode-locked laser cavity, written in Julia.

1. **Space:** a Gaussian beam (complex parameter `q`) propagates around the
   cavity; the Kerr lens in the crystal is recomputed from the beam radius each
   round trip.
2. **Time:** a Gaussian pulse (complex parameter `p`) propagates through the
   space–time analogue of the cavity: dispersion plays the role of free space
   and the Kerr phase the role of a lens.
3. **Coupled:** both are cycled together; the beam radius in the crystal sets
   the time lens and the pulse duration sets the Kerr lens.

The write-up is `report/Laser_Cavity_Simulation_Report.docx`.

## Running

Requires Julia 1.12 (the Manifest was resolved with 1.12.5).

```bash
julia --project=. -e 'using Pkg; Pkg.instantiate()'   # first time only
julia --project=. test/runtests.jl                    # unit tests
julia --project=. scripts/run_all.jl                  # Parts I–III → results/ and figures/
julia --project=. scripts/convention_comparison.jl    # optional: intensity-convention comparison
```

## Contents

| Path | What it is |
|---|---|
| `src/LaserCavity.jl` | The model: ray matrices, Kerr lens and time lens, cavity eigenmodes, round-trip cycling, steady-state solvers |
| `scripts/part1_space.jl` | Part I: cavity in space, main and extra-credit configurations |
| `scripts/part2_time.jl` | Part II: cavity in time, for a 15 µm beam and for the Part I beam radius |
| `scripts/part3_coupled.jl` | Part III: space and time coupled |
| `scripts/convention_comparison.jl` | Key results with and without the √(π/2) factor in the pulse energy |
| `scripts/common.jl` | Shared setup for the scripts (plot style, output files) |
| `results/` | Numerical output of each script |
| `figures/` | Figures produced by the scripts |
| `test/runtests.jl` | Unit tests against the reference cold-cavity matrix and known Gaussian-beam results |

## Parameters and conventions

- Units: lengths in cm, time in fs, energy in J; group-delay dispersion in fs².
- λ = 800 nm, n₂ = 10⁻¹⁵ cm²/W, crystal length 2 mm, intracavity pulse energy
  2 nJ, dispersion ψ'' = −2200 fs² per pass.
- Cavity: flat mirror B, lens A (f = 5 cm) at L = 1 m, Kerr crystal K, curved
  mirror C (f = 2.5 cm). Main configuration d₂ = 5.05 cm, d₁ = 5 cm; extra
  credit d₂ = 5.0 cm, d₁ = 5.25 cm.
- Beam: `1/q = 1/R − iλ/(πw²)`. Pulse: `Im(1/p) = −2/τ²`.
- Pulse energy and peak intensity: `W = (πw²/2) τ I₀`, which gives
  `f = πw⁴τ/(8n₂ℓW)` and `Φ̈ = 16n₂ℓW/(λτ³w²)`.
