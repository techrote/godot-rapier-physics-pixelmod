extends Node2D

var fluid: Fluid2D
var radius := 5.0
var label: Label
var frames := 0

func _ready() -> void:
	radius=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_particle_radius_2d"))
	var smoothing:=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_smoothing_factor"))
	var coefficient:=float(ProjectSettings.get_setting_with_override("physics/rapier/fluid/fluid_boundary_coefficient"))
	var camera:=Camera2D.new()
	camera.position=Vector2(0,-130)
	camera.zoom=Vector2(0.40,0.40)
	add_child(camera)
	add_box(Vector2(0,264),Vector2(2048,16))
	add_box(Vector2(-1032,-256),Vector2(16,1024))
	add_box(Vector2(1032,-256),Vector2(16,1024))
	fluid=Fluid2D.new()
	var points:=PackedVector2Array()
	# Same initial particle count; geometry changes with the radius.
	for i in range(1000):
		points.push_back(Vector2(float(i%50)*radius*2.0-49.0*radius,236.0-floorf(float(i)/50.0)*radius*2.0))
	fluid.set_points(points)
	add_child(fluid)
	var overlay:=CanvasLayer.new()
	add_child(overlay)
	label=Label.new()
	label.position=Vector2(16,16)
	label.text="Radius %.3f px | Smoothing %.3f | Kernel reach %.3f px | Force coefficient %.5f\n1000 particles; 120 Hz. Restart to apply world settings." % [radius,smoothing,2.0*radius*smoothing,coefficient]
	overlay.add_child(label)

func add_box(center:Vector2,size:Vector2)->void:
	var b:=StaticBody2D.new()
	b.position=center
	var c:=CollisionShape2D.new()
	var rect:=RectangleShape2D.new()
	rect.size=size
	c.shape=rect
	b.add_child(c)
	add_child(b)

func _physics_process(_delta:float)->void:
	frames+=1
	if frames%4==0:
		queue_redraw()

func _draw()->void:
	draw_rect(Rect2(-1024,256,2048,16),Color(0.25,0.31,0.39))
	draw_rect(Rect2(-1040,-768,16,1024),Color(0.25,0.31,0.39))
	draw_rect(Rect2(1024,-768,16,1024),Color(0.25,0.31,0.39))
	if fluid!=null:
		for p in fluid.get_points():
			draw_circle(p,radius*0.8,Color(0.18,0.67,0.93))
