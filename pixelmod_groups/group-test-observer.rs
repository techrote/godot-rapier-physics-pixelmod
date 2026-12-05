            // Measurement-only native observation, compiled out of normal addons.
            #[cfg(all(feature = "test", feature = "dim2"))]
            #[func]
            fn space_get_fluid_group_test_stats(space: Rid) -> PackedInt64Array {
                let data = physics_data();
                if let Some(space) = data.spaces.get(&space)
                    && let Some(world) = data.physics_engine.get_world(space.get_state().get_id())
                {
                    let liquid = &world.fluids_pipeline.liquid_world;
                    let fluids = liquid.fluids().as_slice();
                    let boundaries = liquid.boundaries().as_slice();
                    let mut out = vec![
                        fluids.len() as i64,
                        fluids.iter().map(|f| f.num_particles() as i64).sum(),
                        boundaries.len() as i64,
                        boundaries.iter().map(|b| b.positions.len() as i64).sum(),
                        liquid.counters.cd.ncontacts as i64,
                    ];
                    for fluid in fluids {
                        out.push(fluid.interaction_groups.memberships.bits() as i64);
                        out.push(fluid.interaction_groups.filter.bits() as i64);
                    }
                    return PackedInt64Array::from(out.as_slice());
                }
                PackedInt64Array::new()
            }

