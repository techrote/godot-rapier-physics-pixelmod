extends Node2D

var legacy := false
var failures := 0
var rows := 0

func expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("GROUP_FAIL ",label)

func stats() -> PackedInt64Array:
	return RapierPhysicsServer2D.space_get_fluid_group_test_stats(get_world_2d().space)

func make_fluid(layer: int, mask: int, p: Vector2, untouched := false) -> Fluid2D:
	var f := Fluid2D.new()
	if not untouched:
		# Force legacy setters to execute even when desired values equal defaults.
		f.collision_layer = (layer + 1) % 4
		f.collision_layer = layer
		f.collision_mask = mask
	f.set_points(PackedVector2Array([p]))
	add_child(f)
	return f

func make_body(layer: int, mask: int) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = mask
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(100,20)
	cs.shape = r
	b.add_child(cs)
	add_child(b)
	return b

func _ready() -> void:
	legacy = "legacy=1" in OS.get_cmdline_user_args()
	await get_tree().physics_frame
	for fl in range(4):
		for fm in range(4):
			for bl in range(4):
				for bm in range(4):
					var b := make_body(bl,bm)
					var f := make_fluid(fl,fm,Vector2(0,-8))
					await get_tree().physics_frame
					var a := stats()
					var intended := ((fm & bl) != 0 or (bm & fl) != 0)
					var old := ((fm & bm) != 0 or (bl & fl) != 0)
					var expected := old if legacy else intended
					expect(a.size()==7 and a[0]==1 and a[1]==1 and a[2]==1,"body population")
					var actual := a.size()==7 and a[3]>0
					expect(actual==expected,"body "+str([fl,fm,bl,bm,a]))
					expect(a.size()==7 and a[5]==(fm if legacy else fl) and a[6]==(fl if legacy else fm),"body backend mapping")
					expect(RapierPhysicsServer2D.fluid_get_collision_layer(f.rid)==fl and RapierPhysicsServer2D.fluid_get_collision_mask(f.rid)==fm,"server getter roundtrip")
					print("GROUP_ROW,body,",fl,",",fm,",",bl,",",bm,",",int(intended),",",int(old),",",int(actual),",",a[3] if a.size()>3 else -1)
					rows += 1
					f.free()
					b.free()
					await get_tree().physics_frame
	for al in range(4):
		for am in range(4):
			for bl in range(4):
				for bm in range(4):
					var f1 := make_fluid(al,am,Vector2(-2.5,0))
					var f2 := make_fluid(bl,bm,Vector2(2.5,0))
					await get_tree().physics_frame
					var a := stats()
					var intended := ((am & bl) != 0 or (bm & al) != 0)
					expect(a.size()==9 and a[0]==2 and a[1]==2 and a[2]==0,"fluid pair population")
					var actual := a.size()==9 and a[4]>2
					expect(actual==intended,"fluid pair "+str([al,am,bl,bm,a]))
					print("GROUP_ROW,fluid,",al,",",am,",",bl,",",bm,",",int(intended),",",int(intended),",",int(actual),",",a[4] if a.size()>4 else -1)
					rows += 1
					f1.free()
					f2.free()
					await get_tree().physics_frame
	# No property setters: default 1/1 must not interact with a 2/2 body.
	var b := make_body(2,2)
	var f := make_fluid(1,1,Vector2(0,-8),true)
	await get_tree().physics_frame
	var a := stats()
	expect(a.size()==7 and (a[3]>0)==legacy,"untouched defaults physical witness "+str(a))
	expect(a.size()==7 and a[5]==(4294967295 if legacy else 1) and a[6]==(4294967295 if legacy else 1),"untouched backend default")
	print("GROUP_DEFAULT ",JSON.stringify({"legacy":legacy,"stats":Array(a)}))
	# Fluid runtime transitions: explicitly exclude, then admit by crossing masks.
	f.collision_layer=0
	f.collision_mask=0
	f.set_points(PackedVector2Array([Vector2(0,-8)]))
	await get_tree().physics_frame
	a=stats()
	expect(a.size()==7 and a[1]==1 and a[3]==0,"runtime exclusion")
	f.collision_layer=2
	f.collision_mask=2
	f.set_points(PackedVector2Array([Vector2(0,-8)]))
	await get_tree().physics_frame
	a=stats()
	expect(a.size()==7 and a[1]==1 and a[3]>0,"runtime reentry")
	f.free()
	b.free()
	print("GROUP_RESULT rows=",rows," failures=",failures," legacy=",legacy)
	get_tree().quit(0 if failures==0 and rows==512 else 1)
