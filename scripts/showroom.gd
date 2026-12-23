extends SubViewportContainer

const ObjectValues := preload("res://scripts/object_values.gd")

# Mesh references only. Never move or duplicate the physics, occupants' AI,
# the live vehicle's lights or the sound players into the showroom world.
var stage:=SubViewport.new()
var turntable:=Node3D.new()
var dragging:=false
var spin:=0.
var idle:=0.
var source:Node3D
var camera:=Camera3D.new()
var fitting:=false
var vinyl:Node3D
var angle:=0.

func _ready()->void:
	stretch=true
	size=Vector2(644,368)
	stage.size=Vector2i(644,368)
	stage.own_world_3d=true
	stage.msaa_3d=Viewport.MSAA_4X
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	stage.gui_disable_input=true
	add_child(stage)
	stage.add_child(turntable)
	camera.fov=31.
	camera.position=Vector3(0,2.38,-6.62)
	stage.add_child(camera)
	camera.look_at(Vector3.UP*.72)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("101934")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d9e6fa")
	env.ambient_light_energy=.83
	camera.environment=env
	for entry:Array in [[-48.,-146.,1.1,Color("ffe8cc")],[-32.,53.,1.72,Color("6eebff")],[-12.,-52.,.43,Color("ffeafe")]]:
		var key:=DirectionalLight3D.new()
		key.rotation_degrees=Vector3(entry[0],entry[1],0.)
		key.light_energy=entry[2]
		key.light_color=entry[3]
		stage.add_child(key)
	var deck:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*600.
	deck.mesh=plane
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/showroom.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("finish_polished_floor",load("res://assets/detail/polished_floor.res"))
	material.render_priority=-6
	deck.material_override=material
	deck.position.y=.006
	stage.add_child(deck)
	mouse_default_cursor_shape=Control.CURSOR_DRAG
	mouse_exited.connect(func():dragging=false)

func load_car(car:Node3D,show_vinyl:=false)->void:
	source=car
	fitting=show_vinyl
	vinyl=null
	angle=0.
	for part in turntable.get_children():
		turntable.remove_child(part)
		part.queue_free()
	var body:=Node3D.new()
	turntable.add_child(body)
	_copy(car,body,Transform3D.IDENTITY)
	var reflection:Node3D=body.duplicate(0)
	reflection.scale.y=-1.
	reflection.position.y=.012
	turntable.add_child(reflection)
	turntable.rotation.y=PI if fitting else .84
	if fitting:
		vinyl=Node3D.new()
		for key in ["series","length_ratio","wagon"]:
			if source.has_meta(key):vinyl.set_meta(key,source.get_meta(key))
		turntable.add_child(vinyl)
		_inspect()
	else:
		camera.fov=31.
		camera.position=Vector3(0,2.38,-6.62)
		camera.look_at(Vector3.UP*.72)
	spin=0.
	idle=1.7
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _inspect()->void:
	var depth:=2.30*float(source.get_meta("length_ratio",1.))
	if source.get_meta("series",0)==6:depth-=.21
	if source.has_meta("wagon"):depth=2.185
	camera.fov=26.
	var pivot:=Vector3(0,.58,-depth)
	camera.position=pivot+Vector3(sin(angle)*1.84,.35,-cos(angle)*1.84)
	camera.look_at(pivot)

func _copy(from:Node3D,to:Node3D,local:Transform3D)->void:
	for child:Node in from.get_children():
		if not child is Node3D or not child.visible or child is Light3D:continue
		if fitting and child.name==&"BumperSticker":continue
		if child.get_script()==preload("res://scripts/boost_trail.gd"):continue
		if child.name in [&"Headlights",&"BoostTrail",&"DriverLabel",&"PassengerLabel"]:continue
		var original:Transform3D=(child as Node3D).transform
		if from==source and from.has_meta("spring_rest"):
			original=from.get_meta("spring_rest").get(child.get_instance_id(),original)
		var actual:=local*original
		if child is Label3D and from.name in [&"LicensePlate",&"BumperSticker",&"RoofKitchen"]:
			var words:=child.duplicate(0) as Label3D
			words.transform=actual
			to.add_child(words)
		if child is MeshInstance3D and child.mesh and child.visibility_range_begin<1.:
			if source.has_meta("actor_shadow") and child==source.get_meta("actor_shadow"):continue
			var piece:=MeshInstance3D.new()
			piece.mesh=child.mesh
			piece.material_override=child.material_override
			piece.transform=actual
			for i in child.get_surface_override_material_count():
				if child.get_surface_override_material(i):piece.set_surface_override_material(i,child.get_surface_override_material(i))
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			to.add_child(piece)
			if child.has_meta("deformable") or child==source.get_meta("cabin_glass",source):
				for key in ["body_finish","chassis_ratio","sedan_livery","sedan_rear_glass","side_limits","wagon_body","rear_defroster"]:
					var value:Variant=ObjectValues.read(child, key)
					if value!=null:ObjectValues.write(piece, key,value)
		_copy(child,to,actual)

func sleep()->void:
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	dragging=false
	source=null
	vinyl=null
	fitting=false
	for part in turntable.get_children():part.queue_free()

func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		dragging=e.pressed
	if dragging and e is InputEventMouseMotion:
		rotate_car(e.relative.x*.009)

func rotate_car(angle:float)->void:
	if fitting:
		self.angle=clampf(self.angle+angle,-.86,.86)
		_inspect()
		return
	turntable.rotation.y+=angle
	idle=2.7
	spin=0.

func _process(dt:float)->void:
	if not source or fitting:return
	idle=maxf(0.,idle-dt)
	if idle<=0. and not dragging:
		spin=move_toward(spin,.31,dt*.46)
		turntable.rotation.y+=spin*dt
