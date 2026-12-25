extends SceneTree

# Measure the beam on a black screen and in empty air. Both passes go
# through the same depth read and light volumes as the street scene.
const Volumes:=preload("res://scripts/lamp_projection.gd")
const Mount:=preload("res://scripts/lamp_mounts.gd")
var project:=Volumes.new()
var camera:=Camera3D.new()
var wall:=MeshInstance3D.new()
var failed:=false
var scene:=Node3D.new()

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error(label)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		scene.free()
		camera.free()
		wall.free()
		quit(2)
		return
	call_deferred("test")

func configure(power:Vector2,limits:Vector2,design:int)->void:
	var socket:Vector3=Mount.FRONT[design]
	var width:=Basis.from_scale(Vector3(socket.x,1.+Mount.PROFILE[design],1.))
	project.beams.set_instance_transform(0,Transform3D(width,Vector3.UP*socket.y))
	project.beams.set_instance_custom_data(0,Color(power.x,power.y,limits.x,limits.y))
	project.beams.visible_instance_count=1

func capture()->Image:
	for i in 5:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func region(img:Image,point:Vector3,span:=4)->float:
	var centre:=Vector2i(camera.unproject_position(point))
	var sum:=.0
	for i in range(-span,span+1):
		for j in range(-span,span+1):
			var p:=centre+Vector2i(i,j)
			if Rect2i(Vector2i.ZERO,img.get_size()).has_point(p):
				sum+=img.get_pixelv(p).get_luminance()
	return sum/float((span*2+1)*(span*2+1))

func test()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(576,324)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.add_child(scene)
	scene.add_child(camera)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	camera.environment=env
	camera.position=Vector3(0.,.96,1.6)
	camera.look_at(Vector3(0.,.69,-7.))
	camera.fov=26.
	var square:=BoxMesh.new()
	square.size=Vector3(15.,9.,.08)
	wall.mesh=square
	var paint:=StandardMaterial3D.new()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color=Color.BLACK
	wall.material_override=paint
	wall.position=Vector3(0.,.6,-6.)
	scene.add_child(wall)
	project.mount(scene)
	var reach:=Vector2.ONE*24.
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)
	for design:int in [0,4,6,11,13]:
		var socket:Vector3=Mount.FRONT[design]
		var at:=Vector3(-socket.x,socket.y-.392,-5.958)
		configure(Vector2(1.,.0),reach,design)
		var on:=await capture()
		var peak:=region(on,at)
		var above:=region(on,at+Vector3.UP*.967)
		var opposite:=region(on,at+Vector3.RIGHT*1.41)
		configure(Vector2(1.,.0),Vector2(2.,24.),design)
		var shade:=region(await capture(),at)
		print("SCREEN ",design," focus ",peak," top ",above," other ",opposite," blocked ",shade)
		check(peak>.067 and above<peak*.26 and opposite<peak*.94,"Beam profile or optical centre on "+str(design))
		check(shade<peak*.32,"Light extends through a blocker")
	# A car between the headlights and a low chase camera must not light
	# up on the side that faces away from the source.
	var lamp:Vector3=Mount.FRONT[11]
	configure(Vector2(1.,.0),reach,11)
	var front:=region(await capture(),Vector3(-lamp.x,lamp.y-.392,-5.96))
	var other_side:=Vector3(-lamp.x,lamp.y-.392,-6.04)
	camera.position=other_side+Vector3(.12,.11,-1.1)
	camera.look_at(other_side)
	var back:=region(await capture(),other_side)
	print("OPAQUE front ",front," back ",back)
	check(back<front*.12,"Low beams do not shine through the far side of a solid panel")
	configure(Vector2.ONE,reach,11)
	wall.hide()
	camera.position=Vector3(-5.6,.69,-4.84)
	var focus:=Vector3(.0,.38,-2.915)
	camera.look_at(focus)
	var clear:=region(await capture(),focus,9)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4(.64,.0,.989,.0))
	var mist:=region(await capture(),focus,9)
	wall.position=Vector3(-5.07,.5,-3.)
	wall.rotation.y=-PI*.5
	wall.show()
	var occluded:=region(await capture(),focus,9)
	wall.hide()
	configure(Vector2.ZERO,reach,11)
	var off:=region(await capture(),focus,9)
	print("MIST clear ",clear," fog ",mist," wall ",occluded," off ",off)
	check(mist>.021 and mist>clear*1.47 and off<.01 and occluded<mist*.35,"Air must scatter light only between lamp and obstruction")
	scene.queue_free()
	await process_frame
	if not failed:print("PASS headlamp_render")
	quit(int(failed))
