extends SceneTree

# The actual five-surface body occludes the bulbs. Measure the light
# reaching a viewer, including behind the grille or spoiler, rather
# than checking that invisible shader flags were changed.
const Fleet := preload("res://scripts/fleet.gd")
const Effects := preload("res://scripts/vehicle_effects.gd")
const Values := preload("res://scripts/object_values.gd")
const MODELS := [0,1,2,5,6,7,8,9]
const SIZE := Vector2i(960,800)
var errors := 0
var eye: Camera3D
var view: SubViewport
var car: Node3D
var shell: MeshInstance3D
var fx: Effects

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func check(ok:bool, what:String)->void:
	if not ok:
		errors+=1
		push_error(what)

func shot()->Image:
	for frame in 3:await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

# Count changed pixels over unlit metal, only on the selected side.
# A turn signal must be amber. Accumulate channels in display space.
func delta(on:Image, off:Image, box:Rect2i)->Vector3:
	var gain:=Vector3.ZERO
	for y in range(box.position.y,box.end.y):
		for x in range(box.position.x,box.end.x):
			var d:=on.get_pixel(x,y)-off.get_pixel(x,y)
			gain+=Vector3(d.r,d.g,d.b).max(Vector3.ZERO)
	return gain

func check_model(model:int,street:=false)->void:
	var personal:=model==Fleet.BEAN
	var mesh:ArrayMesh
	if personal:
		mesh=Fleet.workshop(model).get_meta("street" if street else "coach")
	else:mesh=Fleet.Sculpted.get_meta("series_%d"%model)
	var label:="Model %02d "%model+("street " if street else "")
	check(mesh.get_surface_count()==5 and mesh.get_faces().size()<=54000*3,label+"surface and geometry budget")
	shell.mesh=mesh
	var head:=ShaderMaterial.new()
	head.shader=preload("res://scripts/coach_led.gdshader")
	var tail:=head.duplicate() as ShaderMaterial
	tail.set_shader_parameter("imported_tail", true)
	for lens: ShaderMaterial in [head,tail]:
		Values.watch(lens, preload("res://scripts/actor_art.gd").LAMP_UPDATES)
	car.set_meta("front_lens",head)
	car.set_meta("rear_lens",tail)
	var dark:=StandardMaterial3D.new()
	dark.albedo_color=Color.BLACK
	for i in [0,1,2]:shell.set_surface_override_material(i,dark)
	shell.set_surface_override_material(3,head)
	shell.set_surface_override_material(4,tail)
	Values.write(shell,"chassis_ratio",Fleet.length_ratio(0 if personal else model))
	var left:=Rect2i(0,75,408,611)
	var right:=Rect2i(552,75,408,611)
	var center:=Rect2i(408,0,144,490)
	eye.position=Vector3(.0,1.01,-6.)
	eye.rotation.y=PI
	# A first draw can switch from a fallback to a specialized pipeline
	# during the initial frames. Hold the first dry setup unchanged until
	# consecutive readbacks agree before taking any lamp measurements.
	if model==MODELS[0]:
		for frame in 12:await RenderingServer.frame_post_draw
		var initial:=await shot()
		var settled:=await shot()
		check(initial.get_data()==settled.get_data(),label+"stationary unlit reference")
	var dry:=await shot()
	fx.set_running_lenses(car,true)
	var dipped:=await shot()
	fx.turn_signal(car,1.,true)
	var turning:=await shot()
	var lamps:=delta(dipped,dry,left)
	var amber:=delta(turning,dipped,left)
	var spill:=delta(turning,dipped,right)
	check(lamps.z>60. and delta(dipped,dry,right).z>60.,label+"dipped beams on both sides")
	check(amber.x>35. and amber.y>5. and amber.x>amber.z*2. and spill.length()<1.,label+"right front amber only")
	check(delta(dipped,turning,left).length()<1.,label+"no part of the dipped beam goes out when signalling")
	fx.turn_signal(car,1.,false)
	eye.position.z=6.
	eye.rotation.y=.0
	var running:=await shot()
	fx.brake_lamps(car,true)
	var braking:=await shot()
	fx.turn_signal(car,-1.,true)
	var corner:=await shot()
	fx.reverse_lamps(car,true)
	var reversing:=await shot()
	var turn:=delta(corner,braking,left)
	var stop:=delta(braking,running,right)
	var bar:=delta(braking,running,center)
	var reverse:=delta(reversing,corner,right)
	print(label,"head ",lamps," front ",amber," tail ",turn," brake ",stop," centre ",bar," reverse ",reverse)
	check(turn.x>40. and turn.x>turn.z*2. and delta(corner,braking,right).length()<1.,label+"isolated rear turn")
	check(delta(braking,corner,left).length()<1.,label+"indicator leaves stop lamp lit")
	check(stop.x>25. and stop.x>stop.z and delta(braking,running,left).x>25.,label+"visible brake lights")
	check(bar.x>15. and bar.x>bar.y,label+"high stop lamp clears the spoiler")
	check(reverse.z>47. and delta(reversing,corner,left).z>47.,label+"backup remains visible while turning")
	fx.set_running_lenses(car,false)
	fx.brake_lamps(car,false)
	fx.turn_signal(car,0.,false)
	fx.reverse_lamps(car,false)

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(432,270)
	view=SubViewport.new()
	view.own_world_3d=true
	view.size=SIZE
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=2.08
	view.add_child(eye)
	car=Node3D.new()
	view.add_child(car)
	shell=MeshInstance3D.new()
	shell.rotation.y=-PI*.5
	shell.scale=Vector3(.94,.94,1.065)
	car.add_child(shell)
	fx=Effects.new()
	for model:int in MODELS:await check_model(model)
	for street in [false,true]:await check_model(Fleet.BEAN,street)
	fx.free()
	view.queue_free()
	await process_frame
	if not errors:print("PASS optics_render")
	quit(int(errors>0))
