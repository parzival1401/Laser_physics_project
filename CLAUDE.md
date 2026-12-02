# Laser physics project: Kerr-lens mode-locked cavity simulation

ABCD-matrix simulation of a Kerr-lens mode-locked laser in Julia, in three parts:
space (Gaussian beam, parameter `q`), time (Gaussian pulse, parameter `p`, via the
space-time analogy), and the two coupled. The full spec, with requirement IDs
(R1…) and recorded decisions, is in `REQUIREMENTS.md`, extracted from
`Project cavity simulation dec.pptx`.

## Layout

- `src/LaserCavity.jl`: the whole model, one module (`LaserCavity`). Physical
  constants (`Physics`), cavity geometry (`SpaceCavity`, `MAIN`, `EXTRA_CREDIT`),
  ray matrices, Kerr lens / time lens, eigenmodes, cycling (`cycle_space`,
  `cycle_time`, `cycle_coupled`) and steady-state solvers.
- `scripts/`: one script per part (`part1_space.jl`, `part2_time.jl`,
  `part3_coupled.jl`), plus `convention_comparison.jl` and `run_all.jl`. Each
  script wraps itself in its own module and includes `common.jl` (which loads
  the source file, CairoMakie, the plot theme and the `Report` writer), so it
  can be re-run cleanly in a shared REPL.
- `results/*.txt`: text output written by the scripts. `figures/*.png`: plots
  written by the scripts. Both are generated; regenerate, don't hand-edit.
- `test/runtests.jl`: test suite.
- `report/`: the project report. `build_report.js` builds
  `Laser_Cavity_Simulation_Report.docx` (needs the npm `docx` package).
- `matrix_calculator.jl`, `ray_transfer_bench-3.html`: earlier homework, not
  part of the simulation.
- `dev/` is gitignored scratch space.

## Commands

```bash
julia --project=. test/runtests.jl          # tests
julia --project=. scripts/run_all.jl        # all three parts → results/ + figures/
julia --project=. scripts/part2_time.jl     # one part
node report/build_report.js . report/Laser_Cavity_Simulation_Report.docx
```

The workspace has a persistent Julia REPL (see the `julia-repl` skill); prefer it
over fresh `julia` runs so CairoMakie stays loaded.

## Conventions

- Units: lengths in **cm**, time in **fs**, energy in **J**, GDD `ψ2` in **fs²**,
  time-lens strength `Φ̈` in fs⁻². λ = 800 nm.
- Space: `1/q = 1/R − iλ/(πw²)`, so `Im(1/q) < 0`.
- Time: `1/p = 1/R − i/σ` with `σ = τ²/2`, so `Im(1/p) = −2/τ²` (same sign as
  space). `eigen_param(M; upper = false)` is used for both.
- Thin lens `[1 0; −P 1]` with `P = 1/f`; time lens `[1 0; Φ̈ 1]`.
- Pulse energy and peak intensity: `W = (πw²/2) τ I₀` by default
  (`gauss_time_factor = 1`). `gauss_time_factor = √(π/2)` uses the exact time
  integral of the Gaussian instead.
- Damping: `damp(M, ε) = M + iε·I` keeps the eigenmode and makes a mismatched
  beam/pulse converge onto it. With these sign conventions damping needs
  `ε < 0`; `ε = 0` is the undamped cavity.
- Plot colours come from `common.jl` (blue = main cavity / first series,
  orange = extra credit / second series). Keep that order.

## Working rules

- Commit and push to `main` after every change, without asking.
- In the report and docstrings, state values and formulas plainly; never cite
  the course slides ("slide 3" etc.).
- After changing the model, run the tests, then regenerate `results/` and
  `figures/` with `run_all.jl` so they match the code.
