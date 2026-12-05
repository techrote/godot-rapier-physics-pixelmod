extends Node2D

const TILE := 16
const FLOOR_TILES := 128
const WALL_TILES := 64
const LEFT := -1024
const FLOOR_Y := 256
var mode := "large"
var requested := 1000
var warmup := 60
var measured := 200
var smoke := false
var ticks := 0
var fluid: Fluid2D
var samples: Array[float] = []
var escaped_max := 0
var tile_count := 0
var static_count := 0
var initial_count := 0
var failed := false
var smoke_body: RigidBody2D

func fail(reason: String) -> void:
	if failed:
		return
	failed = true
	printerr("BENCH_FAIL " + reason)
	get_tree().quit(1)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", false, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"mode": mode = kv[1]
			"particles": requested = int(kv[1])
			"warmup": warmup = int(kv[1])
			"steps": measured = int(kv[1])
			"smoke": smoke = kv[1] == "1"
	if mode not in ["large", "tiles", "excluded", "many", "many_excluded"] or requested not in [1000, 5000] or measured < 1:
		fail("invalid arguments")
		return
	if not smoke and DisplayServer.get_name() == "headless":
		fail("windowed measurement required")
		return
	print("BENCH_ENV ", JSON.stringify({"godot": Engine.get_version_info()["string"], "display": DisplayServer.get_name(), "addon_class_present": ClassDB.class_exists("RapierPhysicsServer2D"), "physics_engine": ProjectSettings.get_setting("physics/2d/physics_engine"), "threads_requested": OS.get_environment("RAYON_NUM_THREADS")}))
	var camera := Camera2D.new()
	camera.position = Vector2(0, -200)
	camera.zoom = Vector2(0.40, 0.40)
	add_child(camera)
	if mode in ["large", "excluded", "many_excluded"]:
		add_box(Vector2(0, FLOOR_Y + TILE * 0.5), Vector2(FLOOR_TILES*TILE, TILE), 1)
		add_box(Vector2(LEFT - TILE * 0.5, FLOOR_Y - WALL_TILES*TILE*0.5), Vector2(TILE, WALL_TILES*TILE), 1)
		add_box(Vector2(-LEFT + TILE * 0.5, FLOOR_Y - WALL_TILES*TILE*0.5), Vector2(TILE, WALL_TILES*TILE), 1)
	if mode in ["tiles", "excluded"]:
		add_tiles(2 if mode == "excluded" else 1)
	if mode in ["many", "many_excluded"]:
		add_many(2 if mode == "many_excluded" else 1)
	fluid = Fluid2D.new()
	fluid.position = Vector2.ZERO
	fluid.density = 1.0
	# Force the old addon to publish layer/mask 1/1 even when defaults are unchanged.
	fluid.set_collision_layer(2)
	fluid.set_collision_layer(1)
	fluid.set_collision_mask(1)
	var points := PackedVector2Array()
	var cols := 50 if requested == 1000 else 100
	for i in range(requested):
		points.push_back(Vector2(float(i % cols)*10.0 - cols*5.0 + 5.0, FLOOR_Y - 20.0 - floorf(float(i) / float(cols))*10.0))
	fluid.set_points(points)
	add_child(fluid)
	initial_count = fluid.get_points().size()
	if initial_count != requested:
		fail("initial particle count %d != %d" % [initial_count, requested])
		return
	if smoke:
		var body := RigidBody2D.new()
		smoke_body = body
		body.position = Vector2(700, FLOOR_Y-180)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(32,32)
		shape.shape = rect
		body.add_child(shape)
		add_child(body)
	print("BENCH_START ", mode, " particles=", requested, " authored_tiles=", tile_count, " authored_large_shapes=", static_count)

func add_box(center: Vector2, size: Vector2, bits: int) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = bits
	body.collision_mask = bits
	var node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	node.shape = shape
	body.add_child(node)
	add_child(body)
	static_count += 1

func add_many(bits: int) -> void:
	# 800 floor segments, 400 per wall; same total geometry as the large control.
	var fw := float(FLOOR_TILES*TILE)/800.0
	var wh := float(WALL_TILES*TILE)/400.0
	for i in range(800):
		add_box(Vector2(LEFT+(i+0.5)*fw, FLOOR_Y+TILE*0.5), Vector2(fw,TILE),bits)
	for i in range(400):
		var y := FLOOR_Y-(i+0.5)*wh
		add_box(Vector2(LEFT-TILE*0.5,y), Vector2(TILE,wh),bits)
		add_box(Vector2(-LEFT+TILE*0.5,y), Vector2(TILE,wh),bits)

func add_tiles(bits: int) -> void:
	var set := TileSet.new()
	set.tile_size = Vector2i(TILE,TILE)
	set.add_physics_layer()
	set.set_physics_layer_collision_layer(0, bits)
	set.set_physics_layer_collision_mask(0, bits)
	var atlas := TileSetAtlasSource.new()
	var img := Image.create(TILE,TILE,false,Image.FORMAT_RGBA8)
	img.fill(Color(0.24,0.32,0.42))
	atlas.texture = ImageTexture.create_from_image(img)
	atlas.texture_region_size = Vector2i(TILE,TILE)
	set.add_source(atlas,0)
	atlas.create_tile(Vector2i.ZERO)
	var data := atlas.get_tile_data(Vector2i.ZERO,0)
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0,0,PackedVector2Array([Vector2(-8,-8),Vector2(8,-8),Vector2(8,8),Vector2(-8,8)]))
	var layer := TileMapLayer.new()
	layer.tile_set = set
	layer.position = Vector2(LEFT,FLOOR_Y)
	for x in range(FLOOR_TILES):
		layer.set_cell(Vector2i(x,0),0,Vector2i.ZERO)
		tile_count += 1
	for y in range(-WALL_TILES,0):
		layer.set_cell(Vector2i(-1,y),0,Vector2i.ZERO)
		layer.set_cell(Vector2i(FLOOR_TILES,y),0,Vector2i.ZERO)
		tile_count += 2
	add_child(layer)

func _physics_process(_dt: float) -> void:
	if failed or fluid == null:
		return
	ticks += 1
	# Physics process monitor is for the previous completed tick.
	if ticks > warmup:
		samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
	if ticks % 30 == 0 or ticks == warmup + measured:
		var points := fluid.get_points()
		if points.size() != requested:
			fail("particle count changed to %d" % points.size())
			return
		var escaped := 0
		for p in points:
			if not p.is_finite():
				fail("non-finite particle")
				return
			if p.y > FLOOR_Y+TILE or absf(p.x) > -LEFT+TILE:
				escaped += 1
		escaped_max = maxi(escaped_max,escaped)
		queue_redraw()
	if ticks == warmup + measured:
		samples.sort()
		var total := 0.0
		for s in samples:
			total += s
		if samples.size() != measured:
			fail("invalid timing samples")
			return
		if smoke and (not is_instance_valid(smoke_body) or not smoke_body.position.is_finite() or smoke_body.position.y < FLOOR_Y-175):
			fail("mixed rigid body did not move under gravity")
			return
		print("BENCH_RESULT ", JSON.stringify({"mode":mode,"particles":requested,"authored_tiles":tile_count,"authored_large_shapes":static_count,"warmup":warmup,"steps":measured,"mean_ms":total/samples.size(),"p95_ms":samples[ceili(samples.size()*0.95)-1],"max_escapes":escaped_max,"display":DisplayServer.get_name(),"smoke":smoke,"samples_ms":samples}))
		get_tree().quit(0)

func _draw() -> void:
	if mode != "tiles":
		draw_rect(Rect2(LEFT,FLOOR_Y,FLOOR_TILES*TILE,TILE),Color(0.24,0.32,0.42))
		draw_rect(Rect2(LEFT-TILE,FLOOR_Y-WALL_TILES*TILE,TILE,WALL_TILES*TILE),Color(0.24,0.32,0.42))
		draw_rect(Rect2(-LEFT,FLOOR_Y-WALL_TILES*TILE,TILE,WALL_TILES*TILE),Color(0.24,0.32,0.42))
	if fluid != null:
		for p in fluid.get_points():
			draw_circle(p,4.0,Color(0.2,0.62,0.94,0.8))
