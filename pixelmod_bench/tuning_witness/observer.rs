            #[cfg(all(feature = "test", feature = "dim2"))]
            #[func]
            fn space_get_fluid_tuning_test_stats(space: Rid) -> PackedFloat64Array {
                let data = physics_data();
                if let Some(space) = data.spaces.get(&space)
                    && let Some(world) = data.physics_engine.get_world(space.get_state().get_id())
                {
                    let liquid = &world.fluids_pipeline.liquid_world;
                    return PackedFloat64Array::from(&[
                        liquid.particle_radius() as f64,
                        liquid.h() as f64,
                        liquid.boundary_force_coefficient as f64,
                    ][..]);
                }
                PackedFloat64Array::new()
            }
