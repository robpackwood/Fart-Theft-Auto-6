extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

# Small off-game scene for actual GPU readback, including Forward+. No
# campaign is created. This catches a zero instance colour on some GL
# drivers, which turns boxes with custom data black regardless of tint.
const Fixtures := preload("res://scripts/crossing_fixture.gd")
const Fittings := preload("res://scripts/street_fittings.gd")
var camera: Camera3D
var failures := 0
var cube := BoxMesh.new()

func _initialize() -> void:
	call_deferred("run")

func _batch(parent: Node, pos: Vector3, form: Mesh, finish: Material, size: Vector3, color: Color, data: Color, with_color: bool) -> MultiMesh:
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_3D
	mesh.use_custom_data = true
	mesh.use_colors = with_color
	mesh.mesh = form
	mesh.instance_count = 1
	mesh.set_instance_transform(0, Transform3D(Basis.from_scale(size),pos))
	if with_color:
		mesh.set_instance_color(0,color)
	mesh.set_instance_custom_data(0,data)
	var item := MultiMeshInstance3D.new()
	item.multimesh = mesh
	item.material_override = finish
	parent.add_child(item)
	return mesh

func readback() -> Image:
	var shot := root.get_texture().get_image()
	if shot.get_size()!=Vector2i(432,270):
		check(false,"Street capture size "+str(shot.get_size()))
	return shot

func sample(shot: Image, at: Vector3) -> Color:
	var uv := camera.unproject_position(at)/root.get_visible_rect().size
	var center := Vector2i(uv*Vector2(shot.get_size()))
	var ink := Color(0,0,0,0)
	for x in range(-3,4):
		for y in range(-3,4):
			ink += shot.get_pixel(center.x+x,center.y+y)
	return ink/49.0

func check(ok: bool, message: String) -> void:
	if ok:
		print("OK ",message)
	else:
		failures += 1
		push_error(message)

# Reuse one crowd material. A vendor must have faded completely before
# its stand releases it, while the next pedestrian is still fully visible.
func walkers(scene: Node3D) -> void:
	for part in scene.get_children():
		if part is GeometryInstance3D:
			part.hide()
	camera.size = 2.08
	var distant := preload("res://scripts/far_walker.gd").new()
	var vendor_limit := preload("res://scripts/curb_dogs.gd").CLERK_DRAW
	distant._bake()
	for x: float in [-.62,.62]:
		var person := MeshInstance3D.new()
		person.mesh = distant.mesh
		person.position.x = x
		scene.add_child(person)
		ObjectValues.write(person, "coat",Vector4(1.,.27,.1,0))
		ObjectValues.write(person, "cut",5)
		if x < 0.:
			ObjectValues.write(person, "fade_advance",distant.LIMIT-vendor_limit)
	var samples: Array[Vector2] = []
	for distance: float in [49.,58.,70.,91.,101.]:
		camera.position = Vector3(0,.9,distance)
		for frame in 4:
			await RenderingServer.frame_post_draw
		var shot := readback()
		samples.append(Vector2(sample(shot,Vector3(-.62,1.19,0)).r,sample(shot,Vector3(.62,1.19,0)).r))
	var contrast := samples[0]-samples[4]
	check(contrast.x>.2 and contrast.y>.2,"Both distant shirts fade to background")
	if contrast.x>.2 and contrast.y>.2:
		var vendor := (samples[1]-samples[4])/contrast
		var midway := (samples[2]-samples[4])/contrast
		var walker := (samples[3]-samples[4])/contrast
		print("Vendor and walker coverage at 58, 70 and 91 m ",[vendor,midway,walker])
		check(vendor.x>.23 and vendor.x<.78 and vendor.y>.86,"Vendor soft fade")
		check(midway.x<.12 and midway.y>.86,"Independent falloff on a shared material")
		check(walker.x<.12 and walker.y>.23 and walker.y<.78,"Walker soft fade")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	# The seven-pixel probes must span the same part of each shirt as
	# the host window changes size during a fullscreen transition.
	root.content_scale_size = Vector2i(432,270)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size = root.content_scale_size
	root.msaa_3d = Viewport.MSAA_DISABLED
	var scene := Node3D.new()
	root.add_child(scene)
	camera = Camera3D.new()
	scene.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.94
	camera.position = Vector3(0,2.49,4.0)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25,15,0)
	scene.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("273342")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = 0.6
	world.environment.ambient_light_color = Color.WHITE
	scene.add_child(world)
	var fittings := Fittings.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/street_material.gdshader")
	preload("res://scripts/surface_library.gd").metal(paint)
	paint.set_shader_parameter("pigment_per_instance",true)
	paint.set_shader_parameter("grain_map",preload("res://assets/concrete_tile_facade_Diffuse.jpg"))
	var lamp := ShaderMaterial.new()
	lamp.shader = preload("res://scripts/crossing_fixture.gdshader")
	lamp.set_shader_parameter("grain",preload("res://assets/asphalt_07_Diffuse.jpg"))
	var form := Fixtures.new().build(0)
	var pole := _batch(scene,Vector3.ZERO,form,lamp,Vector3.ONE,Color.WHITE,Color(0,0,0,1),true)
	pole.set_instance_transform(0,Transform3D(Basis(Vector3.UP,-PI*0.5),Vector3.ZERO))
	var metal := Vector3(-0.69,2.77,0)
	var wood := Vector3(-0.69,2.1,0)
	var trim := Vector3(0.69,2.77,0)
	var lit := Vector3(0.69,2.1,0)
	var size := Vector3(.55,.44,.13)
	_batch(scene,metal,cube,fittings.enamel,size,Color(0,0.2,0,1),Color("316bf4"),true)
	_batch(scene,wood,cube,fittings.wood,size,Color("bb6933"),Color.WHITE,true)
	_batch(scene,trim,cube,paint,size,Color.WHITE,Color(0.88,0.08,0.07,0.0),false)
	_batch(scene,lit,cube,paint,size,Color.WHITE,Color(0.04,0.92,0.1,1.0),false)
	var reflected := ShaderMaterial.new()
	reflected.shader = preload("res://scripts/signal_reflection.gdshader")
	_batch(scene,Vector3(0,2,0),PlaneMesh.new(),reflected,Vector3.ONE,Color.WHITE,Color(0,1,0,2.53),false)
	for i in 3:
		pole.set_instance_custom_data(0,Color(float(i),0,0,1))
		for frame in 4:
			await RenderingServer.frame_post_draw
		var shot := readback()
		if i == 0:
			var m := sample(shot,metal)
			var b := sample(shot,wood)
			var plain := sample(shot,trim)
			var glow := sample(shot,lit)
			print("Enamel, wood, paint and glow ",[m,b,plain,glow])
			check(m.b>m.r+0.15 and m.b>m.g,"Blue enamel")
			check(b.r>b.g and b.g>b.b and b.r>0.24,"Wood pigment")
			check(plain.r>plain.g+0.18 and glow.g>glow.r+0.25,"Trim keeps different pigments and emission")
		var bulb := sample(shot,Vector3(0,2.53+i*.24,.119))
		var off := sample(shot,Vector3(0,2.53+((i+1)%3)*.24,.119))
		print("Lamp ",i," ",bulb," unlit ",off)
		check(bulb.v>off.v+0.16 and (bulb.g>bulb.r if i==0 else bulb.r>bulb.b),"Active LED "+str(i))
	await walkers(scene)
	scene.queue_free()
	await process_frame
	if not failures:
		print("PASS street_render")
	quit(failures)
