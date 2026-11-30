using Printf

# Refraction at a spherical surface (n1 -> n2, radius R)
refract(n1, n2, R) = [1.0 0.0; -(n2-n1)/(n2*R) n1/n2]

# Free-space translation over distance t
translate(t) = [1.0 t; 0.0 1.0]

# Trace a ray through a thick lens, printing [y, θ] after each matrix
function trace(y0, θ0, L1, R1, d, n, R2, L2, label)
    v = [y0, θ0]
    steps = [translate(L1), refract(1.0, n, R1), translate(d),
             refract(n, 1.0, R2), translate(L2)]
    names = ["T1", "R1", "Td", "R2", "T2"]
    println(label)
    @printf("  start  y=%+9.5f  θ=%+9.6f\n", v[1], v[2])
    for (name, M) in zip(names, steps)
        v = M * v
        @printf("  %s     y=%+9.5f  θ=%+9.6f\n", name, v[1], v[2])
    end
    lens = refract(n, 1.0, R2) * translate(d) * refract(1.0, n, R1)
    @printf("  EFL f' = %.4f mm\n\n", -1/lens[2,1])
end

trace(12.0,  0.020, 45,  60, 15, 1.60,  -50, 100, "Problem 4 (n=1.60)")
trace(-10.0, -0.060, 90, 120,  8, 1.458, -800, 60, "Problem 5 (n=1.458)")
