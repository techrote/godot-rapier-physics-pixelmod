extends "res://tuning.gd"

func _ready() -> void:
	super._ready()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space:=get_world_2d().space
	var expected_radius:=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_particle_radius_2d"))
	var expected_smoothing:=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_smoothing_factor"))
	var expected_coefficient:=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_boundary_coefficient"))
	var a:=RapierPhysicsServer2D.space_get_fluid_tuning_test_stats(space)
	var ok:=a.size()==3 and is_equal_approx(a[0],expected_radius) and is_equal_approx(a[1],2.0*expected_radius*expected_smoothing) and is_equal_approx(a[2],expected_coefficient) and is_equal_approx(fluid.radius,expected_radius) and fluid.get_points().size()==1000
	# Existing native space does not rebuild simply because the project setting changes.
	var prev=ProjectSettings.get_setting("physics/rapier/fluid/fluid_smoothing_factor")
	ProjectSettings.set_setting("physics/rapier/fluid/fluid_smoothing_factor",9.0)
	await get_tree().physics_frame
	var b:=RapierPhysicsServer2D.space_get_fluid_tuning_test_stats(space)
	ok=ok and a==b
	ProjectSettings.set_setting("physics/rapier/fluid/fluid_smoothing_factor",prev)
	print("TUNING_RESULT ",JSON.stringify({"radius":expected_radius,"smoothing":expected_smoothing,"coefficient":expected_coefficient,"native":Array(a),"live_unchanged":a==b,"ok":ok}))
	get_tree().quit(0 if ok else 1)
