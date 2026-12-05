# CyberSand evaluation build — v0.35.2

**EXPERIMENTAL / HOLD.** Not a production runtime replacement, not upstream-ready.

- Godot-Rapier base: 172c66f5a88bf1164c2b8cf2d775ed889edefd75 (v0.35.2).
- Salva 0.10.0: bf9d35f009b72812d297782a65563fca4df71c71, combined flattened dispatch and dynamic-only noninteracting boundary skip. No profiling or experimental behaviour switches.
- Build using PowerShell 7 and the repository Rust toolchain: `./scripts/build_pixelmod.ps1`.
- Cargo updates only the patched Salva package resolution, validates the git commit and version, and compiles with the official 2D MSVC feature set. The resulting artifact contains the binary, exact resolved Cargo.lock, SHA256SUMS and provenance.json.
- Install the Windows DLL only into an isolated test copy using its packaged filename under addons/godot-rapier2d/bin. Preserve the stock DLL for A/B. Do not modify the CyberSand production pin.
- Godot-Rapier is MIT; Salva is Apache-2.0. Preserve the stock third-party notices and add the Salva patch source/version attribution. Full distribution licensing and standalone windowed scene qualification are not yet completed.
- Independently qualify against stock in identical windowed scenarios, measure particle counts/escapes, timestep mean/p95, stability and shutdown, and collect exact machine/worker/scene/commit provenance. The artifact itself establishes compilation, not simulation equivalence.
