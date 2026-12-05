# Native windowed fluid timing and actual registration — 2026-12-05

Exact lab source 9fbf8ae72d2f0fd875955e024317ac32618d8a71; [CI run](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47562236710). Stock and Salva 0.10 combined backport built on same host, same Rust 1.100.1, identical addon diagnostics. Cargo lock package delta limited to salva2d. 120 Hz, X11/Xvfb/llvmpipe, four Rayon workers, three interleaved repetitions, 200 actual native samples per run. Instant brackets only Salva step; boundary and registration diagnostics outside timer. Not production evaluation binary or owner desktop performance.

## native (1000)
AMD EPYC 9V45 96-Core Processor; [job evidence](https://github.com/techrote/godot-rapier-physics-pixelmod/actions/runs/47562236710/job/145805922185).

| Mode | Actual boundaries | Stock mean ms | Candidate mean ms | Ratio | Stock p95 ms | Candidate p95 ms | Stock registration ms | Candidate registration ms | Stock max escapes | Candidate max escapes |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| large | 3 | 1.0615 | 1.1019 | 1.0380 | 1.5219 | 1.6503 | 0.0022 | 0.0023 | 0 | 0 |
| tiles | 16 | 1.2424 | 1.1568 | 0.9311 | 1.6170 | 1.6827 | 0.0044 | 0.0042 | 0 | 0 |
| excluded | 19 | 1.0773 | 1.0586 | 0.9827 | 1.5613 | 1.5993 | 0.0079 | 0.0070 | 0 | 0 |
| many | 1600 | 35.7531 | 24.5318 | 0.6861 | 46.3712 | 31.8083 | 0.1157 | 0.1166 | 0 | 0 |
| many_excluded | 1603 | 1.8652 | 1.2148 | 0.6513 | 2.2797 | 1.6314 | 0.1123 | 0.1249 | 0 | 0 |

At capture 1/2 cohorts complete. Other jobs: native (5000): in_progress.

Actual registration explains the first coarse windowed campaign: TileMapLayer merges 256 authored tiles into 16 registered colliders/boundaries in this geometry. 1600 separate solid bodies register 1600 boundaries; 1600 excluded bodies plus three active basin rectangles register 1603. In the 1000-particle case all 30 windowed runs have zero escapes at 120 Hz. Large few-boundary case remains noisy; registration setup totals are ~0.1 ms for 1600 calls; recurring step cost is the target. Dynamic active subdivision changes actual sample/contact workload (approximately 9700 samples and 1.95M contacts), not pure launch overhead; masked case preserves about 502 points. Rely on Salva optimisations first, preserve Godot's existing tile merging, and consider coarse collision geometry if independently simulated small colliders create huge sample/contact populations. No speculative registration suppression without group-change lifecycle qualification.

Raw per-run summary retained with this report; 200 native samples per run and full logs/locks in CI artifacts. No production migration or admission.
