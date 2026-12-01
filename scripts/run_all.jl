# Run all three parts:  julia --project=. scripts/run_all.jl
for f in ("part1_space.jl", "part2_time.jl", "part3_coupled.jl")
    println("\n######## $f ########")
    include(joinpath(@__DIR__, f))
end
