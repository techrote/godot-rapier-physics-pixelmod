# Salva tuning and creation-time settings

Godot-Rapier 0.36.1 source 7bd25b62de20078419f059e6a157df5ded350902; Salva 0.11.0. These are existing settings, not new physical behaviour. This patch corrects the misleading percent suffix on smoothing and marks the creation-time smoothing and boundary coefficient as restart-required in the editor.

| Project setting (under physics/rapier/fluid/) | Default | Meaning and scope |
|---|---:|---|
| fluid_particle_radius_2d | 20.0 | Radius in 2D scene units/pixels; one radius for a liquid world |
| fluid_particle_radius_3d | 0.2 | Radius in 3D scene units; one radius for a liquid world |
| fluid_smoothing_factor | 2.0 | Dimensionless multiplier; actual support radius h = 2 × particle radius × factor |
| fluid_boundary_coefficient | 0.00001 | Multiplier for force transmitted from liquids to coupled rigid bodies (not a contact enable/disable mask) |

Radius, smoothing and coefficient are read when constructing the native liquid world; existing worlds do not rebuild when ProjectSettings changes. Restart the project rather than editing settings during simulation; new Fluid2D node's radius/spawn helper may read new settings while a pre-existing world retains its original radius. Per-fluid radius mixing in a single liquid world is not supported. Separate spaces do not interact. Runtime reconstruction and per-fluid radii are intentionally not proposed here.

The Salva library has DFSPH defaults min/max pressure and divergence iterations 1/50, max density error 0.05 and max divergence error 0.1; timestep manager CFL 0.4, min/max substeps 1/10. The addon does not expose these as settings in this base. Prior downstream tests found little effect at ordinary 60Hz/substep regimes; don't expose additional knobs without a causal need. Fluid effects such as XSPH are per-fluid resources, independent of kernel radius.

## Demo

Open pixelmod_bench/tuning as its own Godot 4.7 project after placing the matching addon binary in addons/godot-rapier2d/bin. The demo shows a 1000-particle basin, current startup radius, factor, calculated support and coupling coefficient. Modify project settings (or override.cfg) and restart. Suggested experiments: radius 5 and factor 2.0; radius 5 and factor 1.5/1.75; radius 3 and factor 2.0. Density/particle footprint changes with radius, so these are visual exploration, not matched workload claims. Tiny or huge particles and short kernels can alter leakage, cohesion and appearance; retain experimental isolation. The headless test-only observer verifies actual native radius, h, coefficient, node radius and unchanged live-world h after editing ProjectSettings; no new observer API in production. No visual clip or performance claim until actual rendered data. 
