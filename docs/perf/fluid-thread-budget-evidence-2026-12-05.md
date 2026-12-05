# Fluid worker-budget qualification evidence

Candidate 7e05ce7eec22877103e5b35d47ce7b0015dc613d; [run 47575902706](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47575902706): 5/5 jobs passed. Windows and Linux Godot 4.7, 120Hz fixed-tick, each startup count 0/1/2/4 in fresh processes. Rigid worker budget forced 4; conflicting global RAYON_NUM_THREADS=7. Both platforms observed [4,1,2,4] inside actual fluid step for the requested settings, each 1140 post-warmup observations with zero mismatch; 9600 mixed soak ticks, 9120 worker checks, zero test failures. Finite particle population preserved, rigid body settles/moves. This is a finite-state/population/worker-count soak, not a no-escape claim or arbitrary deadlock proof. Separate 2D serial, 3D serial and 3D parallel builds passed.

Linux actual-window 1000-particle 120Hz, 3 repeats per worker count, 240 profile readings each:

| Fluid workers | Mean of per-run profiler means (ms) |
|---:|---:|
| 1 | 2.2735 |
| 2 | 1.6890 |
| 4 | 1.4681 |

Each span value is an average since last drain; no exact p95. X11 virtual-display hosted measurement, no competing CPU processes in this fixture. The independent contention experiments justify explicit budgets but do not dictate owner optimum. Source uses shared rigid pool at 0/equal count and one lazy process-wide dedicated pool otherwise; no per-space dedicated pool. Restart required. No direct global Rayon thread-count effect. Backport onto v0.35.2 exact evaluation source independently created at 855f71c10b86b104483ea3942d4af3923a758bae; [separate build/soak](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47576768085). No production runtime change. 
