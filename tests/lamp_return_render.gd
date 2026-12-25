extends SceneTree

# Sample a rendered road under controlled light. The black mesh makes it
# possible to measure one reflection independently of the rest of the city.
const Mount:=preload("res://scripts/lamp_mounts.gd")
const Volumes:=preload("res://scripts/lamp_projection.gd")
var project:=Volumes.new()
var camera:=Camera3D.new()
var scene:=Node3D.new()
var pavement:=MeshInstance3D.new()
var car:=Node3D.new()
var failed:=false

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error(label)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		scene.free()
		pavement.free()
		car.free()
		quit(2)
		return
	call_deferred("test")

func sample(image:Image,point:Vector3,span:=4)->Vector3:
	var at:=Vector2i(camera.unproject_position(point))
	var mean:=Vector3.ZERO
	for i in range(-span,span+1):
		for j in range(-span,span+1):
			var pixel:=at+Vector2i(i,j)
			if not Rect2i(Vector2i.ZERO,image.get_size()).has_point(pixel):continue
			var c:=image.get_pixelv(pixel)
			mean+=Vector3(c.r,c.g,c.b)
	return mean/float((2*span+1)*(2*span+1))

func reflection(local:Vector3,side:float)->Vector3:
	var eye:=car.to_local(camera.position)
	local.x*=side
	var hit:=local.lerp(eye,local.y/(local.y+eye.y))
	hit.y=.0
	return car.to_global(hit)

func readback(power:Vector4,film:float,night:=true)->Image:
	project.sources=0
	project.reflections(car,car.global_transform,11,power,night,film,1.)
	project.returns.visible_instance_count=project.sources
	for frame in 5:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func emit(watts:Color,limit:=2.68)->Image:
	project.lit_pairs=0
	project.pair(Transform3D(Basis.IDENTITY,Vector3.UP*.78),.7,Vector2.ONE*limit,watts)
	project.signals.visible_instance_count=project.lit_pairs
	for i in 5:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func signals()->void:
	project.returns.visible_instance_count=0
	car.hide()
	var panel:=MeshInstance3D.new()
	var screen:=BoxMesh.new()
	screen.size=Vector3(4.,2.,.04)
	panel.mesh=screen
	panel.position=Vector3(.0,.78,1.01)
	panel.material_override=pavement.material_override
	scene.add_child(panel)
	var target:=Vector3(-.7,.78,.99)
	camera.position=Vector3(-.21,.89,-.77)
	camera.look_at(Vector3(.0,.78,.99))
	camera.fov=50.
	var red:=sample(await emit(Color(1,0,0,0)),target)
	var dim:=sample(await emit(Color(.109,0,0,0)),target)
	var failed_side:=sample(await emit(Color(0,1,0,0)),target)
	var amber:=sample(await emit(Color(0,0,1,0)),target)
	var blocked:=sample(await emit(Color(1,0,0,0),.21),target)
	print("SPILL red ",red," idle ",dim," right ",failed_side," amber ",amber," blocked ",blocked)
	check(red.x>.053 and red.x>red.y*2.55 and red.x>dim.x*1.7,"Brake light strikes a vertical surface")
	check(failed_side.x<red.x*.25 and blocked.length()<.01,"Separate circuits and range clipping")
	check(amber.y>red.y*2. and amber.y>amber.z*2. and amber.x>amber.y,"Amber indicator")
	panel.hide()
	camera.position=Vector3(-.7,.78,2.45)
	camera.look_at(Vector3(-.7,.78,.0))
	var clear:=sample(await emit(Color(1,0,0,0)),target)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4(.7,.04,.95,.0))
	var mist:=sample(await emit(Color(1,0,0,0)),target)
	panel.show()
	var hidden:=sample(await emit(Color(1,0,0,0)),target)
	print("SIGNAL clear ",clear," mist ",mist," occluded ",hidden)
	check(mist.x>clear.x*1.78 and mist.x>.082 and hidden.length()<.01,"Fog glow stops at an opaque blocker")

func test()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(576,324)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.add_child(scene)
	scene.add_child(car)
	scene.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	camera.environment=env
	camera.fov=37.
	pavement.mesh=PlaneMesh.new()
	pavement.mesh.size=Vector2(41.,41.)
	var surface:=StandardMaterial3D.new()
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color=Color.BLACK
	pavement.material_override=surface
	car.add_child(pavement)
	project.mount(scene)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)
	for index in 3:
		var angle:=float(index-1)
		car.transform=Transform3D(Basis.from_euler(Vector3(.178*angle,1.82*angle,-.068*angle)),Vector3(28.,7.,-4.)*angle)
		var road:=car.global_transform
		camera.position=road*Vector3(3.51*angle,1.48,7.661)
		camera.look_at(road*Vector3(.876*angle,.0,3.89),road.basis.y)
		var lhs:=reflection(Mount.REAR[11],-1.)
		var rhs:=reflection(Mount.REAR[11],1.)
		car.set_meta("braking_lens",true)
		var on:=await readback(Vector4.ONE,1.)
		check(project.sources==4,"Both lamp pairs")
		var left:=sample(on,lhs)
		var right:=sample(on,rhs)
		var single:=await readback(Vector4(.0,.0,.0,1.),1.)
		var broken:=sample(single,lhs)
		check(project.sources==1 and broken.x<left.x*.16 and sample(single,rhs).x>right.x*.88,"One failed rear corner")
		var dry:=sample(await readback(Vector4.ONE,.0),rhs)
		var damp:=sample(await readback(Vector4.ONE,.55),rhs)
		car.set_meta("braking_lens",false)
		var idle:=sample(await readback(Vector4.ONE,1.),rhs)
		print("RETURN ",index," brake ",right," idle ",idle," dry ",dry," damp ",damp," broken ",broken)
		check(minf(right.x,left.x)>.091 and right.x>right.z*2.8 and right.x>idle.x*1.38,"Red brake response at projected position")
		check(right.x>damp.x*1.17 and damp.x>dry.x*1.29,"Reflections fade with standing water")
		car.set_meta("reversing_lens",true)
		var reverse:=sample(await readback(Vector4.ONE,1.),reflection(Mount.REVERSE[11],-1.))
		check(project.sources==6 and reverse.z>.064 and reverse.y>.054,"White reversing pair")
		car.set_meta("reversing_lens",false)
		car.set_meta("indicator_side",-1.)
		var turn:=sample(await readback(Vector4.ONE,1.,false),lhs)
		check(project.sources==2 and turn.x>turn.z*2.1 and turn.y>.011,"Amber signal during daylight")
		car.set_meta("indicator_side",.0)
		# A shallow obstruction such as the bottom of another tyre or
		# kerb also needs to mask the road's reflection.
		pavement.position.y=.095
		var raised:=sample(await readback(Vector4.ONE,1.),rhs)
		print("LEDGE ",index," ",raised)
		check(raised.length()<.01,"Wet road light stays below a raised ledge")
		pavement.position.y=.6
		check(sample(await readback(Vector4.ONE,1.),rhs).length()<.001,"Raised obstruction hides reflection")
		pavement.position.y=.0
		camera.position=road*Vector3(3.51*angle,1.48,-7.661)
		camera.look_at(road*Vector3(.876*angle,.0,-3.89),road.basis.y)
		var front:=sample(await readback(Vector4.ONE,1.),reflection(Mount.FRONT[11],1.))
		check(front.z>.081 and front.z>=front.x,"Cold projector glint")
	await signals()
	scene.queue_free()
	await process_frame
	if not failed:print("PASS lamp_return_render")
	quit(int(failed))
