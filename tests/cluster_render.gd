extends SceneTree

# Read back the actual Blender needles and display material, including
# compatibility mode where per-car data lives on material copies.
const Values := preload("res://scripts/object_values.gd")
const Trims := preload("res://assets/detail/traffic_cabins.res")
var errors := 0
var eye: Camera3D
var screen: MeshInstance3D
var view: SubViewport

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors+=1
		push_error("FAIL "+what)

func capture(speed: float, rpm: float, gear: int, on := true) -> Image:
	Values.write(screen,"readings",Vector4(speed,rpm,gear,float(on)))
	for i in 4:await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func sample(frame: Image, x: float, y: float, radius := 1) -> Color:
	var p := Vector2i(eye.unproject_position(Vector3(x,y,-.86)))
	var hue := Color(0,0,0,0)
	for i in range(-radius,radius+1):
		for j in range(-radius,radius+1):
			hue += frame.get_pixel(p.x+i,p.y+j)
	return hue/float((2*radius+1)**2)

func indicator(frame: Image, x: float, t: float, y:=.939) -> float:
	var sum := 0.
	for i in 7:
		var offset := Vector2.from_angle(PI*(1.25-1.5*t))*(.017+.004*i)
		var c := sample(frame,x+offset.x,y+offset.y)
		sum += c.r-c.b
	return sum/7.

func touring()->void:
	var panel:=ShaderMaterial.new()
	panel.shader=preload("res://scripts/instruments.gdshader")
	panel.set_shader_parameter("chart",preload("res://assets/detail/navigator.res"))
	screen.mesh=preload("res://assets/detail/console.res")
	Values.override_material(screen,panel)
	Values.write(screen,"navigator",Vector4(.0,.0,.0,2.))
	Values.write(screen,"turns_ab",Vector4(.0,-23.,46.,-23.))
	var idle:=await capture(.0,.0,0,false)
	var rolling:=await capture(40.,.5,2)
	var fast:=await capture(120.,.8,5)
	var street:=sample(rolling,.036,.831+8./583.)
	Values.write(screen,"navigator",Vector4(.0,.0,-PI*.5,2.))
	var east:=await capture(40.,.5,2)
	var rotated:=sample(east,-23./583.,.831+8./583.)
	var old:=sample(east,.036,.831+8./583.)
	var parked:=sample(idle,.036,.831+8./583.)
	print("Route ",street," turns ",rotated," old ",old," off ",parked)
	check(minf(street.g,rotated.g)>.51 and street.g>old.g+.2 and parked.g<.05,"Map turns with the car and sleeps with the engine")
	for x:float in [-.512,-.346]:
		var a:=.25 if x<-.42 else .5
		var b:=.75 if x<-.42 else .8
		var response:=Vector4(indicator(rolling,x,a,.849),indicator(rolling,x,b,.849),indicator(fast,x,a,.849),indicator(fast,x,b,.849))
		print("Touring hand ",x," ",response)
		check(response.x>.29 and response.y<.13 and response.z<.13 and response.w>.29,"Blender hands pivot around their respective dials")

func run()->void:
	view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(1100,570)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=.44
	eye.position=Vector3(-.192,.854,.1)
	view.add_child(eye)
	screen=MeshInstance3D.new()
	var trim: Resource=Trims.get_meta("design_0")
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scripts/instrument_cluster.gdshader")
	paint.set_shader_parameter("backlight",trim.get_meta("light"))
	screen.mesh=trim.get_meta("Instruments")
	screen.material_override=paint
	view.add_child(screen)
	var off := await capture(.0,.0,0,false)
	var on := await capture(80.,.25,2)
	var next := await capture(112.,.76,4)
	for x: float in [-.5066,-.3446]:
		var a := .5 if x<-.42 else .25
		var b := .7 if x<-.42 else .76
		var response := Vector4(indicator(on,x,a),indicator(on,x,b),indicator(next,x,a),indicator(next,x,b))
		print("Needle ",x," ",response)
		check(response.x>.31 and response.y<.165 and response.z<.165 and response.w>.31,
			"Needle follows the live reading at "+str(x))
	var delta := 0.
	var power := 0.
	for y in 35:
		for x in 65:
			var px := (x-32)*.004
			var py := .9+(y-17)*.004
			var shown := sample(on,px,py).get_luminance()
			power+=shown-sample(off,px,py).get_luminance()
			delta+=absf(shown-sample(next,px,py).get_luminance())
	print("Display power ",power," changed ",delta)
	check(power>49. and delta>26.,"A bright display with changing speed and gear")
	await touring()
	view.queue_free()
	await process_frame
	if not errors:print("PASS cluster_render")
	quit(int(errors>0))
