extends SceneTree

# A black sky isolates rain energy. Compare the same world, including
# drops near the edge of the frustum, after a roll and a wind reversal.
const Rain:=preload("res://scripts/rainfall.gd")
const VIEW:=Vector2i(1024,640)
var view:=SubViewport.new()
var camera:=Camera3D.new()
var rain:=Rain.new()
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,message:String)->void:
	if not ok:
		failed=true
		push_error(message)

func sample(air:Vector2,amount:=1.,dt:=.0)->Image:
	rain.material.set_shader_parameter("strength",.107+amount*.193)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4(amount,amount,.0,.0))
	rain.global_position=camera.position
	rain.advance(camera.position,air,amount,dt)
	camera.reset_physics_interpolation()
	for i in 4:await RenderingServer.frame_post_draw
	var shot:=view.get_texture().get_image()
	check(shot and shot.get_size()==VIEW,"Rain readback size")
	return shot

# The gradients across a long drop encode the fall direction without
# needing particle IDs or a second implementation of the GPU simulation.
func profile(label:String,shot:Image)->Vector3:
	var sum:=.0
	var xy:=.0
	var xx:=.0
	var bright:=0
	for y in range(1,VIEW.y-1):
		for x in range(1,VIEW.x-1):
			var p:=shot.get_pixel(x,y).b
			if p<=.0:continue
			sum+=p
			if p>.044:bright+=1
			var dx:=shot.get_pixel(x+1,y).b-shot.get_pixel(x-1,y).b
			var dy:=shot.get_pixel(x,y+1).b-shot.get_pixel(x,y-1).b
			xy+=dx*dy
			xx+=dx*dx
	var slope:=-xy/maxf(.001,xx)
	print(label," light ",sum," pixels ",bright," lean ",slope)
	return Vector3(sum,bright,slope)

func difference(a:Image,b:Image)->float:
	var total:=.0
	var error:=.0
	for y in VIEW.y:
		for x in VIEW.x:
			var power:=a.get_pixel(x,y).b
			total+=power
			error+=absf(power-b.get_pixel(x,y).b)
	return error/maxf(.001,total)

func covered(shot:Image)->Vector2:
	var rain_light:=Vector2.ZERO
	for y in range(322,620):
		for x in range(20,510):
			rain_light.x+=shot.get_pixel(x,y).b
			rain_light.y+=shot.get_pixel(VIEW.x-1-x,y).b
	return rain_light

func roof_test()->void:
	camera.rotation=Vector3.ZERO
	rain.drift=Vector3.ZERO
	var open:=covered(await sample(Vector2.ZERO))
	var covers:=preload("res://scripts/shelters.gd").new()
	covers.add(&"Test",AABB(Vector3(camera.position.x-60.,7.,0.),Vector3(60.,.3,83.)))
	# This second, lower plate must not stop the rain above it.
	covers.add(&"Floor",AABB(Vector3(.0,-64.,.0),Vector3(94.,1.,83.)))
	covers.bind(rain.material)
	var still:=covered(await sample(Vector2.ZERO))
	var east:=covered(await sample(Vector2.RIGHT))
	var west:=covered(await sample(Vector2.LEFT))
	print("Left / right rain, open ",open," roof ",still," east ",east," west ",west)
	check(open.x>20. and open.y>20. and still.x<open.x*.025 and still.y>open.y*.95,"Roof shadows stop at the opening")
	check(west.x>open.x*.025 and east.x<open.x*.01 and east.y<west.y*.93,"Only wind entering from the open edge wets the covered side")
	camera.position.y=9.
	var above:=covered(await sample(Vector2.ZERO))
	check(above.x>open.x*.5,"Rain resumes above the roof")

func run()->void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		rain.free()
		view.free()
		quit(2)
		return
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--expected-renderer="):
			check(opt.get_slice("=",1)==RenderingServer.get_current_rendering_method(),"Unexpected renderer")
	view.size=VIEW
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.world_3d=World3D.new()
	root.add_child(view)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	view.world_3d.environment=env
	view.add_child(camera)
	view.add_child(rain)
	camera.position=Vector3(35.51,3.73,57.34)
	camera.fov=61.
	rain.build(ShaderMaterial.new())
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.0,.8,.6,.1))
	var right:=Vector2(1.2,.0)
	var a:=await sample(right,1.,.19)
	var b:=await sample(-right)
	var east:=profile("east",a)
	var west:=profile("west",b)
	check(east.z>.07 and west.z<-.07,"Drop trails follow wind in both directions")
	check(east.x>32. and east.y>120. and east.y<VIEW.x*VIEW.y*.06,"Sparse but visible rainfall")
	camera.rotation.z=PI
	var rolled:=await sample(right)
	rolled.flip_x()
	rolled.flip_y()
	var shift:=difference(a,rolled)
	print("World roll error ",shift)
	check(shift<.1,"Rotating the camera moves the entire field with the city")
	camera.rotation=Vector3.ZERO
	var held:=await sample(right)
	check(difference(held,a)<.02,"Frozen photo preserves the drops")
	# Returning to the same place in the common wind / fall cycle gives
	# the same streaks, without changing the age of any particle.
	var before:=rain.drift
	rain.drift=(before+Vector3.ONE*Rain.PERIOD)
	var wrapped:=await sample(right)
	check(difference(held,wrapped)<.02,"Wind and fall integrals wrap without a jump")
	rain.drift=before
	var fine:=profile("drizzle",await sample(right,.234))
	check(fine.x<east.x*.38 and fine.x>east.x*.025,"Drizzle thins the field")
	var lamp:=OmniLight3D.new()
	lamp.omni_range=21.
	lamp.light_energy=8.
	lamp.omni_attenuation=.7
	lamp.position=camera.position+Vector3.FORWARD*11.
	view.add_child(lamp)
	var warm:=profile("lamp",await sample(right))
	check(warm.x>east.x*1.08,"Actual local lights brighten the nearby drops")
	lamp.hide()
	var c:=await sample(right,1.,1./60.)
	check(difference(a,c)>.35,"Drops travel through the scene")
	camera.position.x+=.2
	var moving:=profile("moving",await sample(right,1.,1./60.))
	check(moving.z<east.z,"Camera motion changes streak angle")
	camera.rotation.x=-PI*.5
	var overhead:=profile("down",await sample(Vector2.ZERO))
	check(overhead.y>=10 and overhead.x<east.x,"Downward view resolves beads")
	await roof_test()
	view.queue_free()
	await process_frame
	if not failed:print("PASS rain_render")
	quit(int(failed))
