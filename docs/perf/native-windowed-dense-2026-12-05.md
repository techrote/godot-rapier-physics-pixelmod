# Dense native windowed cohort — completed 2026-12-05

[Run](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47562236710) — 2/2 jobs passed. [Dense job](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47562236710/job/145805921888). AMD EPYC 9V74 80-Core Processor; four Rayon workers, 120 Hz, three interleaved repeats, 200 actual native step samples per run. Same lock delta confined to salva2d, identical addon instrumentation. Windowed X11/Xvfb software display, not owner GPU timing.

| Mode | Actual boundaries | Stock mean ms | Candidate mean ms | Candidate/stock | Stock p95 ms | Candidate p95 ms | Stock max escapes | Candidate max escapes |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| large | 3 | 8.8877 | 8.6526 | 0.9735 | 17.3636 | 18.8654 | 0 | 0 |
| tiles | 16 | 8.9652 | 8.7343 | 0.9742 | 17.5482 | 17.3632 | 0 | 0 |
| excluded | 19 | 8.4388 | 8.3466 | 0.9891 | 16.9470 | 16.9163 | 0 | 0 |
| many | 1600 | 74.9959 | 53.7735 | 0.7170 | 84.2316 | 56.8609 | 0 | 0 |
| many_excluded | 1603 | 9.6199 | 8.6369 | 0.8978 | 18.4995 | 17.3650 | 1 | 0 |

All 30 dense runs completed; no candidate escapes; one stock many_excluded run recorded one escape. 60 total native windowed runs, 12000 actual native step observations across both cohorts. At 1600 active boundaries the 5000-particle mean improves by 28.3%; masked 1603-boundary workload improves by 10.2%. Three-large-boundary mean improves 2.6% but p95 increases from 17.364 to 18.865 ms (+8.6%); do not assert universal no-regression. At 1000 particles earlier large case mean was +3.8%. Actual registration remains ~0.17 ms total for 1600 calls in this dense cohort. Main cost is repeated step processing. Original 60 Hz scene is separately leaking, not silently relabelled. All source/host/lock/binary provenance and raw native rows retained by CI. Owner and upstream-example general qualification remain open.
