use rapier::prelude::*;
use salva::object::*;
use salva::solver::*;

use crate::rapier_wrapper::prelude::*;
#[cfg(feature = "dim2")]
fn point_array_to_salva_vec(pixel_data: &[Vector]) -> Vec<salva::math::Vector<Real>> {
    pixel_data
        .iter()
        .map(|point| salva::math::Vector::new(point.x, point.y))
        .collect()
}
#[cfg(feature = "dim3")]
fn point_array_to_salva_vec(pixel_data: &[Vector]) -> Vec<salva::math::Vector<Real>> {
    pixel_data
        .iter()
        .map(|point| salva::math::Vector::new(point.x, point.y, point.z))
        .collect()
}
#[cfg(feature = "dim2")]
fn velocity_array_to_salva_vec(pixel_data: &[Vector]) -> Vec<salva::math::Vector<Real>> {
    pixel_data
        .iter()
        .map(|point| salva::math::Vector::new(point.x, point.y))
        .collect()
}
#[cfg(feature = "dim3")]
fn velocity_array_to_salva_vec(pixel_data: &[Vector]) -> Vec<salva::math::Vector<Real>> {
    pixel_data
        .iter()
        .map(|point| salva::math::Vector::new(point.x, point.y, point.z))
        .collect()
}
#[cfg(feature = "dim2")]
fn salva_vector_to_godot(vec: salva::math::Vector<Real>) -> crate::types::Vector {
    crate::types::Vector::new(vec.x, vec.y)
}
#[cfg(feature = "dim3")]
fn salva_vector_to_godot(vec: salva::math::Vector<Real>) -> crate::types::Vector {
    crate::types::Vector::new(vec.x, vec.y, vec.z)
}
// Keep edits atomic: validate the whole request before changing any vector.
// Positions, velocities, volumes, accelerations, non-pressure force state and
// creation times retain their particle indexing. The next step rebuilds Salva's grid.
#[cfg(feature = "dim2")]
fn edit_particle_vectors(
    fluid: &mut Fluid,
    indices: &[i32],
    values: &[salva::math::Vector<Real>],
    positions: bool,
) -> bool {
    if indices.len() != values.len() || fluid.num_deleted_particles() != 0 {
        return false;
    }
    let mut seen = std::collections::BTreeSet::new();
    for (&index, value) in indices.iter().zip(values) {
        if index < 0
            || index as usize >= fluid.num_particles()
            || !seen.insert(index)
            || !value.iter().all(|component| component.is_finite())
        {
            return false;
        }
    }
    let target = if positions {
        &mut fluid.positions
    } else {
        &mut fluid.velocities
    };
    for (&index, &value) in indices.iter().zip(values) {
        target[index as usize] = value;
    }
    true
}

impl PhysicsEngine {
    pub fn fluid_create(
        &mut self,
        world_handle: WorldHandle,
        density: Real,
        interaction_groups: salva::object::interaction_groups::InteractionGroups,
    ) -> HandleDouble {
        if let Some(physics_world) = self.get_mut_world(world_handle) {
            let particle_radius = physics_world.fluids_pipeline.liquid_world.particle_radius();
            let fluid = Fluid::new(Vec::new(), particle_radius, density, interaction_groups);
            return fluid_handle_to_handle(
                physics_world.fluids_pipeline.liquid_world.add_fluid(fluid),
            );
        }
        invalid_handle_double()
    }

    pub fn fluid_change_density(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        density: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            fluid.density0 = density;
        }
    }

    pub fn fluid_change_interaction_groups(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        interaction_groups: salva::object::interaction_groups::InteractionGroups,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            fluid.interaction_groups = interaction_groups;
        }
    }

    pub fn fluid_change_points_and_velocities(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        points: &[Vector],
        velocity_points: &[Vector],
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let points = point_array_to_salva_vec(points);
            let velocity_points = velocity_array_to_salva_vec(velocity_points);
            // 1. Mark all existing particles for deletion using the Salva API.
            for i in 0..fluid.num_particles() {
                fluid.delete_particle_at_next_timestep(i);
            }
            // 2. Add the new particles using the Salva API.
            // This correctly notifies the internal grid and prevents desync.
            fluid.add_particles(&points, Some(&velocity_points));
        }
    }

    pub fn fluid_change_points(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        points: &[Vector],
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let points = point_array_to_salva_vec(points);
            // 1. Mark all existing particles for deletion.
            for i in 0..fluid.num_particles() {
                fluid.delete_particle_at_next_timestep(i);
            }
            // 2. Add the new particles with zero velocity.
            fluid.add_particles(&points, None);
        }
    }

    #[cfg(feature = "dim2")]
    pub fn fluid_edit_particle_vectors(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        indices: &[i32],
        values: &[Vector],
        positions: bool,
    ) -> bool {
        if let Some(world) = self.get_mut_world(world_handle)
            && let Some(fluid) = world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let converted = point_array_to_salva_vec(values);
            return edit_particle_vectors(fluid, indices, &converted, positions);
        }
        false
    }

    #[cfg(feature = "dim2")]
    pub fn fluid_get_pending_deletions(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
    ) -> i64 {
        if let Some(world) = self.get_world(world_handle)
            && let Some(fluid) = world
                .fluids_pipeline
                .liquid_world
                .fluids()
                .get(handle_to_fluid_handle(fluid_handle))
        {
            return fluid.num_deleted_particles() as i64;
        }
        -1
    }

    pub fn fluid_delete_points(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        indices: Vec<i32>,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            for index in indices {
                if index >= 0 && (index as usize) < fluid.num_particles() {
                    fluid.delete_particle_at_next_timestep(index as usize);
                }
            }
        }
    }

    pub fn fluid_add_points_and_velocities(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        points: &[Vector],
        velocity_points: &[Vector],
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let points = point_array_to_salva_vec(points);
            let velocity_points = velocity_array_to_salva_vec(velocity_points);
            fluid.add_particles(&points, Some(&velocity_points));
        }
    }

    pub fn fluid_get_points(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
    ) -> Vec<crate::types::Vector> {
        let mut array = Vec::new();
        if let Some(physics_world) = self.get_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids()
                .get(handle_to_fluid_handle(fluid_handle))
        {
            for position in &fluid.positions {
                array.push(salva_vector_to_godot(*position));
            }
        }
        array
    }

    pub fn fluid_get_velocities(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
    ) -> Vec<crate::types::Vector> {
        let mut array = Vec::new();
        if let Some(physics_world) = self.get_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids()
                .get(handle_to_fluid_handle(fluid_handle))
        {
            for velocity in &fluid.velocities {
                array.push(vector_to_godot(*velocity));
            }
        }
        array
    }

    pub fn fluid_get_accelerations(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
    ) -> Vec<crate::types::Vector> {
        let mut array = Vec::new();
        if let Some(physics_world) = self.get_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids()
                .get(handle_to_fluid_handle(fluid_handle))
        {
            for acceleration in &fluid.accelerations {
                array.push(vector_to_godot(*acceleration));
            }
        }
        array
    }

    pub fn fluid_get_particles_in_aabb(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        aabb: crate::types::Rect,
    ) -> Vec<i32> {
        let mut indices = Vec::new();
        if let Some(physics_world) = self.get_world(world_handle) {
            let salva_aabb = crate::rapier_wrapper::convert::aabb_to_salva_aabb(aabb);
            let liquid_world = &physics_world.fluids_pipeline.liquid_world;
            let r_fluid_handle = handle_to_fluid_handle(fluid_handle);
            if let Some(fluid) = liquid_world.fluids().get(r_fluid_handle) {
                for particle in liquid_world.particles_intersecting_aabb(salva_aabb) {
                    if let salva::object::ParticleId::FluidParticle(
                        found_fluid_handle,
                        particle_index,
                    ) = particle
                        && found_fluid_handle == r_fluid_handle
                        && particle_index < fluid.num_particles()
                    {
                        indices.push(particle_index as i32);
                    }
                }
            }
        }
        indices
    }

    pub fn fluid_get_particles_in_ball(
        &self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        center: crate::types::Vector,
        radius: Real,
    ) -> Vec<i32> {
        let mut indices = Vec::new();
        if radius <= 0.0 {
            return indices;
        }
        if let Some(physics_world) = self.get_world(world_handle) {
            let godot_aabb = crate::types::Rect::new(
                center - crate::types::Vector::ONE * radius,
                crate::types::Vector::ONE * radius * 2.0,
            );
            let salva_aabb = crate::rapier_wrapper::convert::aabb_to_salva_aabb(godot_aabb);
            let liquid_world = &physics_world.fluids_pipeline.liquid_world;
            let r_fluid_handle = handle_to_fluid_handle(fluid_handle);
            let radius_sq = radius * radius;
            #[cfg(feature = "dim2")]
            let r_center = salva::math::Vector::new(center.x, center.y);
            #[cfg(feature = "dim3")]
            let r_center = salva::math::Vector::new(center.x, center.y, center.z);
            for particle in liquid_world.particles_intersecting_aabb(salva_aabb) {
                if let salva::object::ParticleId::FluidParticle(found_fluid_handle, particle_index) =
                    particle
                    && found_fluid_handle == r_fluid_handle
                    && let Some(fluid) = liquid_world.fluids().get(found_fluid_handle)
                    && particle_index < fluid.num_particles()
                {
                    let particle_pos = fluid.positions[particle_index];
                    if (particle_pos - r_center).norm_squared() <= radius_sq {
                        indices.push(particle_index as i32);
                    }
                }
            }
        }
        indices
    }

    pub fn fluid_clear_effects(&mut self, world_handle: WorldHandle, fluid_handle: HandleDouble) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            fluid.nonpressure_forces.clear();
        }
    }

    pub fn fluid_add_effect_elasticity(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        young_modulus: Real,
        poisson_ratio: Real,
        nonlinear_strain: bool,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: Becker2009Elasticity =
                Becker2009Elasticity::new(young_modulus, poisson_ratio, nonlinear_strain);
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_surface_tension_akinci(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_tension_coefficient: Real,
        boundary_adhesion_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: Akinci2013SurfaceTension = Akinci2013SurfaceTension::new(
                fluid_tension_coefficient,
                boundary_adhesion_coefficient,
            );
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_surface_tension_he(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_tension_coefficient: Real,
        boundary_adhesion_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: He2014SurfaceTension =
                He2014SurfaceTension::new(fluid_tension_coefficient, boundary_adhesion_coefficient);
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_surface_tension_wcsph(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_tension_coefficient: Real,
        boundary_adhesion_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: WCSPHSurfaceTension =
                WCSPHSurfaceTension::new(fluid_tension_coefficient, boundary_adhesion_coefficient);
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_viscosity_artificial(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_viscosity_coefficient: Real,
        boundary_viscosity_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: ArtificialViscosity = ArtificialViscosity::new(
                fluid_viscosity_coefficient,
                boundary_viscosity_coefficient,
            );
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_viscosity_dfsph(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_viscosity_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: DFSPHViscosity = DFSPHViscosity::new(fluid_viscosity_coefficient);
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_add_effect_viscosity_xsph(
        &mut self,
        world_handle: WorldHandle,
        fluid_handle: HandleDouble,
        fluid_viscosity_coefficient: Real,
        boundary_viscosity_coefficient: Real,
    ) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            let effect: XSPHViscosity =
                XSPHViscosity::new(fluid_viscosity_coefficient, boundary_viscosity_coefficient);
            fluid.nonpressure_forces.push(Box::new(effect));
        }
    }

    pub fn fluid_destroy(&mut self, world_handle: WorldHandle, fluid_handle: HandleDouble) {
        if let Some(physics_world) = self.get_mut_world(world_handle)
            && let Some(_fluid) = physics_world
                .fluids_pipeline
                .liquid_world
                .fluids_mut()
                .get_mut(handle_to_fluid_handle(fluid_handle))
        {
            physics_world
                .fluids_pipeline
                .liquid_world
                .remove_fluid(handle_to_fluid_handle(fluid_handle));
        }
    }
}

#[cfg(all(test, feature = "dim2"))]
mod particle_edit_tests {
    use super::*;
    use salva::object::interaction_groups::InteractionGroups;
    use salva::math::Vector as SalvaVector;

    #[test]
    fn validated_edits_are_atomic_and_keep_population() {
        let mut fluid = Fluid::new(
            vec![SalvaVector::new(0.0, 0.0), SalvaVector::new(10.0, 20.0)],
            1.0,
            1.0,
            InteractionGroups::all(),
        );
        let volumes = fluid.volumes.clone();
        let accelerations = fluid.accelerations.clone();
        assert!(edit_particle_vectors(&mut fluid, &[1], &[SalvaVector::new(20.0, 30.0)], true));
        assert!(edit_particle_vectors(&mut fluid, &[0], &[SalvaVector::new(2.0, 3.0)], false));
        let points = fluid.positions.clone();
        let velocities = fluid.velocities.clone();
        for invalid in [vec![0, 9], vec![0, -1], vec![0, 0]] {
            assert!(!edit_particle_vectors(&mut fluid, &invalid, &[SalvaVector::zeros(); 2], true));
        }
        assert!(!edit_particle_vectors(&mut fluid, &[0], &[], true));
        assert!(!edit_particle_vectors(&mut fluid, &[0], &[SalvaVector::new(Real::NAN, 0.0)], false));
        fluid.delete_particle_at_next_timestep(1);
        assert!(!edit_particle_vectors(&mut fluid, &[0], &[SalvaVector::zeros()], true));
        assert_eq!(fluid.num_particles(), 2);
        assert_eq!(fluid.num_deleted_particles(), 1);
        assert_eq!(fluid.positions, points);
        assert_eq!(fluid.velocities, velocities);
        assert_eq!(fluid.volumes, volumes);
        assert_eq!(fluid.accelerations, accelerations);
    }
}
