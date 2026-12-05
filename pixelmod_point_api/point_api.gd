extends Node2D

var failures := 0
var assertions := 0

func check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("POINT_FAIL ", label)

func settle() -> void:
	for i in range(3):
		await get_tree().physics_frame

func _ready() -> void:
	var f := Fluid2D.new()
	f.position = Vector2(70,90)
	check(f.get_pending_deletions() == -1, "inactive")
	check(not f.set_particle_positions(PackedInt32Array([0]), PackedVector2Array([Vector2.ZERO])), "inactive edit")
	f.set_points(PackedVector2Array([Vector2(0,0),Vector2(100,0)]))
	add_child(f)
	await settle()
	check(f.get_points().size() == 2, "initial")
	check(f.get_pending_deletions() == 0, "no pending deletion")
	f.set_points_and_velocities(PackedVector2Array([Vector2(10,0),Vector2(110,0)]), PackedVector2Array([Vector2.ZERO,Vector2.ZERO]))
	check(f.get_points().size() == 4, "replacement immediately exposes old plus new")
	check(f.get_pending_deletions() == 2, "replacement pending old")
	check(not f.set_particle_positions(PackedInt32Array([2]), PackedVector2Array([Vector2(5,0)])), "reject during replacement")
	await settle()
	check(f.get_points().size() == 2, "replacement completes")
	check(f.get_pending_deletions() == 0, "pending clears")
	f.add_points_and_velocities(PackedVector2Array([Vector2(210,0)]), PackedVector2Array([Vector2.ZERO]))
	check(f.get_points().size() == 3, "append")
	await settle()
	check(f.get_points().size() == 3, "append persists")
	var old := f.get_points()
	var ages := f.get_remaining_times().size()
	var velocities := f.get_velocities()
	check(f.set_particle_positions(PackedInt32Array([1]), PackedVector2Array([Vector2(140,25)])), "move")
	var moved := f.get_points()
	check(moved.size() == 3 and moved[1].is_equal_approx(Vector2(140,25)), "local transform round trip")
	check(moved[0] == old[0] and moved[2] == old[2], "unselected points retained")
	check(f.get_velocities() == velocities, "position edit preserves velocities")
	check(f.get_remaining_times().size() == ages, "age population retained")
	check(f.set_particle_velocities(PackedInt32Array([1]), PackedVector2Array([Vector2(3,-4)])), "velocity edit")
	check(f.get_velocities()[1].is_equal_approx(Vector2(3,-4)), "world velocity round trip")
	var before := f.get_points()
	check(not f.set_particle_positions(PackedInt32Array([0,99]), PackedVector2Array([Vector2.ZERO,Vector2.ZERO])), "out of range")
	check(not f.set_particle_positions(PackedInt32Array([0,0]), PackedVector2Array([Vector2.ZERO,Vector2.ZERO])), "duplicate")
	check(not f.set_particle_positions(PackedInt32Array([-1]), PackedVector2Array([Vector2.ZERO])), "negative")
	check(not f.set_particle_positions(PackedInt32Array([0]), PackedVector2Array()), "length mismatch")
	check(not f.set_particle_positions(PackedInt32Array([0]), PackedVector2Array([Vector2(NAN,0)])), "nonfinite")
	check(f.get_points() == before, "invalid edits atomic")
	f.delete_points(PackedInt32Array([1]))
	check(f.get_points().size() == 3, "delete deferred")
	check(f.get_pending_deletions() == 1, "one pending")
	check(not f.set_particle_velocities(PackedInt32Array([0]), PackedVector2Array([Vector2.ZERO])), "reject edit with pending deletion")
	await settle()
	check(f.get_points().size() == 2 and f.get_pending_deletions() == 0, "delete commits")
	check(f.set_particle_positions(PackedInt32Array([0]), PackedVector2Array([Vector2(30,5)])), "post-delete edit")
	print("POINT_RESULT assertions=", assertions, " failures=", failures)
	get_tree().quit(0 if failures == 0 else 1)
