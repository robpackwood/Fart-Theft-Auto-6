extends SceneTree

# Run against the export or an isolated development project. These
# checks use the actual street, body, cabin, lights and boarding routine.
class Driver extends "res://scripts/gas_city.gd":
	var keys:Array=[]
	func pressed(key:Key,_button:JoyButton=JOY_BUTTON_INVALID)->bool:
		return keys.has(key)
	func axis(_axis_id:JoyAxis)->float:
		return .0

var g:Node3D
var failed:=false
func _initialize()->void:call_deferred("run")

func shot(tag:String,eye:Vector3,aim:Vector3,fov:float,bank:=.0)->void:
	g.camera.position=eye
	g.camera.look_at(aim)
	g.camera.fov=fov
	g.camera.rotate_object_local(Vector3.BACK,bank)
	g.view_lens.set_shader_parameter("aperture",.0)
	g.camera.reset_physics_interpolation()
	g.city.update_weather(g.camera,g.wind)
	for i in 6:
		await process_frame
		RenderingServer.force_draw(false,1./30.)
	var image:=root.get_texture().get_image()
	if image.get_size()!=Vector2i(2560,1440) or image.save_jpg("user://"+tag+".jpg",.976)!=OK:failed=true
	print("VIEW ",tag, " ",image.get_size())

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS camera")
	quit(int(failed))

func setup()->bool:
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version," ",RenderingServer.get_current_rendering_method())
	print("PATH ",OS.get_user_data_dir()," ",ProjectSettings.globalize_path("res://")," test-driver visible ",ResourceLoader.exists("res://tests/test_driver.gd")," release ",OS.has_feature("release"))
	if version!="3.8.31":
		quit(2)
		return false
	if not '/.build-tools/test-runs/' in OS.get_user_data_dir().simplify_path().replace("\\","/") or DisplayServer.get_name()=="headless":
		quit(2)
		return false
	seed(9673)
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=Vector2i(2560,1440)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	print('Creating test controls')
	g=Driver.new()
	root.add_child(g)
	if not g.has_node("RenderReport"):
		push_error("Game startup failed")
		quit(1)
		return false
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.camera.cull_mask=0xfffff
	g.player.hide()
	return true


func run()->void:
	if not setup():return
	for car in g.vehicle_obstacles:car.hide()
	var car:Node3D=g.player_car
	if not car or car.get_node("Coachwork").mesh.resource_name!="BEAN-01":
		push_error("Missing player coachwork")
		quit(1)
		return
	var p:=Vector3(1.83,0.,10.)
	car.position=p
	car.rotation=Vector3.ZERO
	car.show()
	for i in 4:await process_frame
	await shot("front",p+Vector3(3.77,1.18,-4.82),p+Vector3(.0,.704,-.24),28.)
	await shot("rear",p+Vector3(-3.61,1.28,4.76),p+Vector3(.0,.74,.22),29.)
	await shot("side",p+Vector3(-6.53,1.06,-.03),p+Vector3(.0,.725,.0),28.)
	await shot("cabin",p+Vector3(.097,1.174,-.21),p+Vector3(-.24,.821,-.899),71.)
	await shot("rim",p+Vector3(2.12,.54,-1.88),p+Vector3(.83,.4,-1.465),41.)
	await shot("nose",p+Vector3(1.04,.785,-3.97),p+Vector3(.246,.534,-2.19),36.)
	g.boarding.door.open(car,-1.)
	g.boarding.door.move(.98)
	await shot("open",p+Vector3(-3.33,1.42,1.94),p+Vector3(-.581,.773,-.36),42.)
	g.boarding.door.release()
	car.set_meta("occupied",false)
	car.get_node("Cockpit")._process(.1)
	await shot("seats",p+Vector3(.36,1.121,-.796),p+Vector3(-.232,.842,-.231),69.)
	g._start_run(true)
	g.player.show()
	g.player.position=p+Vector3.LEFT*2.11
	g.player.look_at(p)
	var score:int=g.score
	g.interact()
	g.boarding.finish()
	for i in 90:g.update_police(1./60.)
	if g.current_car!=car or g.heat!=0. or g.pursuit.active or g.score!=score or car.has_meta("stolen"):
		failed=true
		push_error("BEAN-01 entry failed")
	print("Entry heat ",g.heat," units ",g.pursuit.count," score change ",g.score-score)
	car.get_node("Cockpit")._process(.1)
	await shot("drive",p+Vector3(-.44,2.257,6.55),p+Vector3(0.,.46,-.75),43.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	g._update_headlights(car)
	g.vehicle_effects.set_running_lenses(car,true)
	g.vehicle_effects.brake_lamps(car,true)
	g._animate_wheels(car,1.2,.4,.25)
	await shot("rain",p+Vector3(-3.1,.85,-5.13),p+Vector3(.0,.715,-.32),28.)
	await shot("night",p+Vector3(2.34,1.41,5.42),p+Vector3(.0,.75,.35),28.)
	await finish()
