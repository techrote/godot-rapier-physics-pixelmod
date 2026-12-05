extends Node2D

var fluid: Fluid2D
var body: RigidBody2D
var expected := 4
var limit := 1200
var ticks := 0
var observed := {}
var failures := 0
var samples: Array[float] = []
var initial_body_y := -100.0
var windowed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("BUDGET_FAIL ", label)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", false, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"expected": expected = int(kv[1])
			"steps": limit = int(kv[1])
			"windowed": windowed = kv[1] == "1"
	check(Performance.has_custom_monitor("rapier/fluid_workers"), "worker gauge missing")
	check(not windowed or DisplayServer.get_name() != "headless", "not windowed")
	var camera := Camera2D.new()
	camera.position = Vector2(0,0)
	camera.zoom = Vector2(0.38,0.38)
	add_child(camera)
	add_box(Vector2(0,264),Vector2(2048,16))
	add_box(Vector2(-1032,-256),Vector2(16,1024))
	add_box(Vector2(1032,-256),Vector2(16,1024))
	fluid = Fluid2D.new()
	var points := PackedVector2Array()
	for i in range(1000):
		points.push_back(Vector2(float(i%50)*10.0-245.0,236.0-floorf(float(i)/50.0)*10.0))
	fluid.set_points(points)
	add_child(fluid)
	body = RigidBody2D.new()
	body.position = Vector2(700,initial_body_y)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(32,32)
	shape.shape = rect
	body.add_child(shape)
	add_child(body)

func add_box(center: Vector2, size: Vector2) -> void:
	var b := StaticBody2D.new()
	b.position = center
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	c.shape = r
	b.add_child(c)
	add_child(b)

func _physics_process(_dt: float) -> void:
	if fluid == null or body == null:
		return
	ticks += 1
	if ticks > 60:
		var actual := int(Performance.get_custom_monitor("rapier/fluid_workers"))
		observed[actual] = int(observed.get(actual,0))+1
		var want := int(Performance.get_custom_monitor("rapier/rigid_workers")) if expected == 0 else expected
		check(want >= 1 and actual == want, "actual worker count "+str(actual)+" expected "+str(want))
		if windowed:
			var ms := float(Performance.get_custom_monitor("rapier/fluids_ms"))
			if ms > 0.0:
				samples.append(ms)
	if ticks % 60 == 0 or ticks == limit:
		var points := fluid.get_points()
		check(points.size() == 1000, "particle population")
		for p in points:
			if not p.is_finite():
				check(false,"nonfinite position")
				break
		check(body.position.is_finite(),"nonfinite body")
		if windowed:
			queue_redraw()
	if ticks == limit:
		check(body.position.y > initial_body_y+5.0, "rigid motion missing")
		check(not windowed or samples.size() >= limit-80, "insufficient profiler readings")
		var mean := 0.0
		for ms in samples:
			mean += ms
		if not samples.is_empty():
			mean /= samples.size()
		print("BUDGET_RESULT ",JSON.stringify({"expected":expected,"observed":observed,"ticks":ticks,"failures":failures,"display":DisplayServer.get_name(),"profile_readings":samples.size(),"mean_profile_ms":mean,"rigid_y":body.position.y}))
		get_tree().quit(0 if failures == 0 else 1)

func _draw() -> void:
	if fluid == null:
		return
	for p in fluid.get_points():
		draw_circle(p,4.0,Color(0.2,0.6,0.9))
