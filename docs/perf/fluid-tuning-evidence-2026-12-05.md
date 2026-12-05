# Creation-time tuning evidence

Candidate 103b6db4b9b02a3e006b19f52ef485178de68547; [run 47576474770](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47576474770) 1/1 passed. Godot 4.7 real runtime on Linux, headless correctness witness. Actual native liquid-world radius, kernel reach, boundary-force coefficient and node radius checked in three independent startup configurations:

| Radius | Smoothing | Actual native h | Boundary force coefficient | Live space unchanged after setting edit |
|---:|---:|---:|---:|---|
| 5 | 2 | 20 | 0.00001 | Yes |
| 5 | 1.5 | 15 | 0.01 | Yes |
| 3 | 1.75 | 10.5 | 0 | Yes |

No runtime retuning API was introduced; edit settings before restarting. The demo visualizes startup configuration; no visual clip or performance/style claim made here. Source metadata now marks smoothing and coefficient restart-required and removes the misleading percent suffix. Existing settings and library-only solver knobs documented. Test-only observer not part of production addon.
