extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

# Read back the actual street and horizon shaders. The mock StreetBody
# presents all five material roles to the camera in separate swatches.
const Fleet := preload("res://scripts/far_vehicle.gd")
const Traffic := preload("res://scripts/island_traffic.gd")
var mistakes := 0
var camera: Camera3D
var car := Node3D.new()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if ok:
		print("OK ",detail)
	else:
		mistakes += 1
		push_error(detail)

func sample(shot: Image, x: float, y: float, radius := 2) -> Color:
	var uv := camera.unproject_position(Vector3(x,y,0))/root.get_visible_rect().size
	var center := Vector2i(uv*Vector2(shot.get_size()))
	var ink := Color(0,0,0,0)
	for i in range(-radius,radius+1):
		for j in range(-radius,radius+1):
			ink += shot.get_pixel(center.x+i,center.y+j)
	return ink / float((radius*2+1)**2)

func picture() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func build() -> MeshInstance3D:
	var base := ArrayMesh.new()
	for i in 5:
		var box := BoxMesh.new()
		box.size = Vector3(.27,.56,.55)
		var arrays := box.surface_get_arrays(0)
		arrays[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY,Vector3(0,1.16,(2-i)*.68)) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var body := MeshInstance3D.new()
	body.name = "StreetBody"
	body.mesh = base
	car.add_child(body)
	var axle := Node3D.new()
	axle.position = Vector3(0,.33,.84)
	car.add_child(axle)
	# Green markers on opposite sides make an early gap and a late
	# overlap visible even when the distant wheel has the same finish.
	var marker := BoxMesh.new()
	marker.size = Vector3.ONE * .16
	var green := StandardMaterial3D.new()
	green.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	green.albedo_color = Color.GREEN
	marker.material = green
	for side: float in [-1., 1.]:
		var hub := MeshInstance3D.new()
		hub.mesh = marker
		hub.position = Vector3(side*.92,.33,side*1.4)
		car.add_child(hub)
	var plate := Node3D.new()
	plate.name = "LicensePlate"
	plate.position = Vector3(0,.33,0)
	car.add_child(plate)
	car.set_meta("axles",[axle])
	car.set_meta("series",0)
	car.set_meta("body_color",Color("0f8dff"))
	car.set_meta("cabin_glass",body)
	car.set_meta("actor_shadow",plate)
	ObjectValues.write(body, "sedan_livery",0)
	body.hide()
	var fleet := Fleet.new()
	fleet.install(car)
	var drum := CylinderMesh.new()
	drum.radial_segments = 12
	drum.rings = 0
	drum.height = .25
	drum.top_radius = .33
	drum.bottom_radius = .33
	var tire := ShaderMaterial.new()
	tire.shader = preload("res://scripts/wheel_distance.gdshader")
	tire.set_shader_parameter("wheel_faces",preload("res://assets/detail/street_wheels.res"))
	drum.material = tire
	var wheel := MeshInstance3D.new()
	wheel.mesh = drum
	wheel.rotation.z = PI*.5
	wheel.position = Vector3(0,.33,-.84)
	car.add_child(wheel)
	return car.get_node("Horizon")

# Read each of the seven letter cells on the real plate. The same dies
# must stay legible when the two lamp pools come on after sunset.
func registration(scene:Node3D)->void:
	var part:=preload("res://scripts/registration.gd").press("BEAN-01",.16)
	scene.add_child(part)
	camera.size=.356
	camera.position=Vector3(0,0,1.)
	var surface:=.0
	for night in [false,true]:
		RenderingServer.global_shader_parameter_set("gas_sun",Vector4(0.,1.,0.,0. if night else 1.))
		var shot:=await picture()
		var contrast:=1.
		for i in 7:
			var low:=1.
			var high:=.0
			for j in range(-7,8):
				for k in range(-10,11):
					var ink:=sample(shot,(i-3)*.373/7.+j*.0026,-.005+k*.0029,0).get_luminance()
					low=minf(low,ink)
					high=maxf(high,ink)
			contrast=minf(contrast,high-low)
		var enamel:=sample(shot,.203,.002).get_luminance()
		print("Plate night ",night," contrast ",contrast," sheet ",enamel)
		check(contrast>.27,"All plate cells retain dark type on reflective stock")
		if night:check(enamel>surface+.025,"Plate lamps illuminate the sheet at night")
		else:surface=enamel
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(0.,1.,0.,1.))

func run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(432,270)
	root.msaa_3d = Viewport.MSAA_DISABLED
	var scene := Node3D.new()
	root.add_child(scene)
	camera = Camera3D.new()
	scene.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.22
	camera.position = Vector3(0,.79,Fleet.SHIFT+Fleet.BLEND+2.)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25,12,0)
	light.light_energy = .78
	scene.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("1e2137")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = .6
	world.environment.ambient_light_color = Color.WHITE
	scene.add_child(world)
	scene.add_child(car)
	car.rotation.y = -PI*.5
	var far := build()
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		check(far.visibility_range_begin_margin==Fleet.BLEND and far.visibility_range_fade_mode==GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES,"One blended transition for every wheel and panel")
	else:
		check(far.visibility_range_begin_margin==0.,"Compatibility switches the entire vehicle together")
	var shot := await picture()
	var paint := sample(shot,-1.36,1.16)
	var rear := sample(shot,1.36,1.16)
	var head := sample(shot,.68,1.16)
	var glass := sample(shot,-.68,1.16)
	print("Day ",[paint,glass,head,rear])
	check(paint.b>paint.r+.19 and paint.g>paint.r,"Blue finish")
	check(head.b>rear.b+.2 and rear.r>rear.g+.14,"Front and rear lamps")
	check(glass.b>=glass.r and glass.v<head.v,"Tinted glazing")
	for x in [-.84,.84]:
		var hub := sample(shot,x,.33,1)
		var rubber := sample(shot,x,.60,1)
		print("Wheel ",[hub,rubber])
		check(hub.v>rubber.v+.085,"Different metal and rubber on wheel "+str(x))
	for offset: float in [-Fleet.BLEND-.4,Fleet.BLEND+.4]:
		camera.position.z = Fleet.SHIFT + offset
		shot = await picture()
		var left := sample(shot,-1.4,.33)
		var right := sample(shot,1.4,.33)
		check((left.g>.6)==(offset<0.) and (right.g>.6)==(offset<0.),
			"Wheel markers switch together at "+str(camera.position.z)+" m")
	camera.position.z = Fleet.SHIFT+Fleet.BLEND+2.
	ObjectValues.write(far, "braking",true)
	car.set_meta("body_color",Color("fb2814"))
	Fleet.decorate(car,0)
	shot = await picture()
	var brake := sample(shot,1.36,1.16)
	var red := sample(shot,-1.36,1.16)
	print("Braking ", brake, "  repaint ", red)
	check(brake.r>rear.r+.08 and red.r>red.b+.19,"Live brakes and new colour share the same mesh")
	# Check the old cutoff as well as the gap between the last visible
	# car and the first point at which traffic can recycle it in view.
	check(Fleet.LIMIT < Traffic.OUT_OF_SIGHT, "A visible car cannot reach the recycling distance")
	camera.position.z = 130.
	shot = await picture()
	check(sample(shot,1.36,1.16).r > rear.r+.08, "Brakes still visible at 130 m")
	ObjectValues.write(far,"lamp_power",Vector4(1.,1.,.0,.0))
	shot=await picture()
	var dead:=sample(shot,1.36,1.16)
	check(dead.r<brake.r*.53 and sample(shot,.68,1.16).b>head.b*.69,"A failed rear circuit stays dark at 130 m while front lamps work")
	ObjectValues.write(far,"lamp_power",Vector4.ONE)
	# The shader dithers away between 142 and 177 m. Average enough
	# pixels to measure the change in coverage across the fade.
	var clear := sample(shot,0,1.76)
	var intensity := PackedFloat32Array()
	for distance in [146.,160.,172.]:
		camera.position.z = distance
		shot = await picture()
		intensity.append((sample(shot,1.36,1.16,8).r-clear.r)/(brake.r-clear.r))
	print("Horizon coverage at 146, 160 and 172 m ",intensity)
	check(intensity[0]>.8 and intensity[1]>.23 and intensity[1]<.72 and intensity[2]<.2,
		"The distant car fades gradually before retirement")
	camera.position.z = (Fleet.LIMIT + Traffic.OUT_OF_SIGHT) * .5
	shot = await picture()
	var retired := sample(shot,1.36,1.16)
	check(retired.is_equal_approx(sample(shot,0,1.76)),"The horizon disappears before a pooled car moves")
	car.hide()
	camera.position.z = 3.
	shot = await picture()
	var background := sample(shot,0,.79)
	var rain := preload("res://scripts/wet_footsteps.gd").new()
	var fx := preload("res://scripts/vehicle_effects.gd").new()
	scene.add_child(rain)
	scene.add_child(fx)
	var at := Vector3(-.84,.79,0)
	var track := Vector3(.84,.79,0)
	var ash := Vector3(0,.79,0)
	rain.prints.emit(Transform3D(Basis(Vector3.RIGHT,PI*.5),at),Vector3.LEFT)
	fx.marks.emit(Transform3D(Basis.from_scale(Vector3(.62,.39,1)),track))
	fx.spark_shower(ash,Vector3.RIGHT,Quaternion.IDENTITY)
	shot = await picture()
	var wet := sample(shot,at.x,at.y,1)
	var stripe := sample(shot,track.x,track.y)
	var spark := sample(shot,ash.x,ash.y,1)
	print("Splash, track, sparks ",[wet,stripe,spark]," background ",background)
	check(wet.r>background.r+.04 and stripe.b<background.b-.01 and spark.r>background.r+.18,"New wet prints, tire tracks and sparks are visible")
	rain.advance(1.,true)
	fx.advance(8.17)
	shot = await picture()
	check(sample(shot,at.x,at.y).is_equal_approx(background) and sample(shot,ash.x,ash.y).is_equal_approx(background)
		and sample(shot,track.x,track.y).b<background.b-.01,"Tracks last past a clock wrap while splashes and sparks expire")
	fx.advance(5.)
	shot = await picture()
	check(sample(shot,track.x,track.y).is_equal_approx(background),"No stale tracks after the final fade")
	# Use the same dim illumination for both readbacks so that paper
	# white does not clip before the plate lamps turn on.
	light.light_energy=.22
	world.environment.ambient_light_energy=.26
	await registration(scene)
	scene.queue_free()
	await process_frame
	if not mistakes:
		print("PASS motor_render")
	quit(mistakes)
