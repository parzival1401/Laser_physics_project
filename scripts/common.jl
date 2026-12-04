# Shared setup for the part scripts. Each script wraps itself in its own
# module and includes this file, so re-running in a shared REPL is clean.
include(joinpath(@__DIR__, "..", "src", "LaserCavity.jl"))
using .LaserCavity, Printf, CairoMakie

const ROOT = normpath(joinpath(@__DIR__, ".."))
const FIGDIR = joinpath(ROOT, "figures")
const RESDIR = joinpath(ROOT, "results")
mkpath(FIGDIR); mkpath(RESDIR)

# Categorical slots (validated reference palette, light mode), fixed order.
const BLUE   = colorant"#257de0"   # slot 1: main cavity / first series
const ORANGE = colorant"#f47230"   # slot 2: extra credit / second series
const INK    = colorant"#191919"
const INK2   = colorant"#666666"
const GRID   = colorant"#e6e6e6"

set_theme!(Theme(
    fontsize = 15,
    Axis = (xgridcolor = GRID, ygridcolor = GRID, xminorgridvisible = false,
            topspinevisible = false, rightspinevisible = false,
            leftspinecolor = INK2, bottomspinecolor = INK2,
            xtickcolor = INK2, ytickcolor = INK2,
            titlealign = :left, titlefont = :bold, titlesize = 16),
    Lines = (linewidth = 2,),
    Legend = (framevisible = false,),
))

"Print to stdout and append to a results text file."
struct Report
    path::String
    function Report(name)
        p = joinpath(RESDIR, name)
        write(p, "")
        new(p)
    end
end
function (r::Report)(s::AbstractString = "")
    println(s)
    open(io -> println(io, s), r.path, "a")
end

fmtmat(M; d = 5) = join(("[" * join((@sprintf("%12.*g", d, x) for x in M[i, :]), " ") * " ]"
                         for i in 1:size(M, 1)), "\n")

"Save a figure to figures/ and return its path relative to the project root."
function savefig(name, fig)
    p = joinpath(FIGDIR, name)
    save(p, fig; px_per_unit = 2)
    return relpath(p, ROOT)
end
