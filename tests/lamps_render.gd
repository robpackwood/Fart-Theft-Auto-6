extends SceneTree

# Read back the actual coach lamps. Check both ends and LODs with each
# live beam, after a one-sided impact and again after repair.
const Fleet:=preload("res://scripts/fleet.gd")
const Values:=preload("res://scripts/object_values.gd")
var fleet:=Fleet.new()
var body:=preload("res://scripts/bodywork.gd").new()
var failed:=false
var camera:Camera3D
var car:Node3D
var panel:MeshInstance3D
var high:=ShaderMaterial.new()
var rear:=ShaderMaterial.new()

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("test")

func measure()->Vector2:
	for frame in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var flux:=Vector2.ZERO
	# Ignore the high central stop light, lit independently on the deck.
	var mid:=image.get_width()/2
	for x in range(0,mid-64):
		for side in 2:
			var col:=x if side==0 else image.get_width()-1-x
			for y in range(18,image.get_height()-21):
				var pixel:=image.get_pixel(col,y)
				flux[side]+=maxf(.0,pixel.r-.42)
	if camera.position.z<.0:return Vector2(flux.y,flux.x)
	return flux

func assemble(id:int,near:bool)->void:
	var model:=Fleet.workshop(id)
	var series:int={11:0,12:0,13:7,14:1}.get(id,id)
	var ratio:=Fleet.length_ratio(series)
	car.set_meta("length_ratio",ratio)
	panel.mesh=model.get_meta("coach" if near else "street") if model else fleet.coach(id,near)
	var backing:=StandardMaterial3D.new()
	backing.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	backing.albedo_color=Color.BLACK
	for i in 3:panel.set_surface_override_material(i,backing)
	panel.set_surface_override_material(3,high)
	panel.set_surface_override_material(4,rear)
	Values.write(panel,"chassis_ratio",ratio)

func test()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(512,256)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.0,1.,.0,.0))
	camera=Camera3D.new()
	root.add_child(camera)
	camera.set_orthogonal(1.258,.01,12.)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.BLACK
	env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=env
	car=Node3D.new()
	root.add_child(car)
	panel=MeshInstance3D.new()
	panel.name="Coachwork"
	panel.rotation.y=-PI*.5
	panel.scale=Vector3(.94,.94,1.065)
	panel.set_meta("deformable",true)
	car.add_child(panel)
	high.shader=preload("res://scripts/coach_led.gdshader")
	high.set_shader_parameter("lit",true)
	rear=high.duplicate()
	rear.set_shader_parameter("imported_tail",true)
	rear.set_shader_parameter("braking",true)
	car.set_meta("front_lens",high)
	car.set_meta("rear_lens",rear)
	var reads:=0
	var leakage:=.0
	for id in [0,1,2,5,6,7,8,9,11,12,13,14]:
		for close in [true,false]:
			assemble(id,close)
			for end:int in [-1,1]:
				camera.position=Vector3(0.,.746,5.*end)
				camera.look_at(Vector3(0.,.746,0.))
				var on:=await measure()
				var edge:=0 if close else 1
				var sign_x:=-1. if close else 1.
				body.hit(car,Vector3(.68*sign_x,.72,end*3.),24.)
				var hit:=await measure()
				body.restore(car)
				var reset:=await measure()
				reads+=3
				leakage=maxf(leakage,hit[edge]/maxf(on[edge],1.))
				if minf(on.x,on.y)<1. or hit[edge]>on[edge]*.115 or hit[1-edge]<on[1-edge]*.78 or on.distance_to(reset)>.06*on.length():
					failed=true
					push_error("Optics %d near %s at %s. Flux %s -> %s -> %s"%[id,close,end,on,hit,reset])
	print("LAMP ",reads," frames. Worst failed-side light fraction ",leakage)
	car.queue_free()
	await process_frame
	if not failed:print("PASS lamps_render")
	quit(int(failed))
