extends SceneTree

# Run against the export or an isolated development project. These
# checks use game cameras, vehicles, street surfaces and city lighting.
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
	print("VIEW ",tag, " ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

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
	if version not in ["3.8.31","3.8.32","3.8.33"]:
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
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	g.campaign.live=true
	var dogs:RefCounted=g.carts
	var spot:Dictionary=dogs.places[0]
	var t:Transform3D=spot.cart.global_transform
	g.player.position=spot.step
	g.camera.position=t*Vector3(-1.5,1.5,1.2)
	dogs.update(g,.04)
	for staff:Node3D in dogs.staff:staff.show()
	while dogs.staff.size()<6:
		var next:Node3D=dogs._clerk(g)
		next.show()
	for staff:Node3D in dogs.staff:staff.hide()
	for i in 6:
		var actor:Node3D=dogs.staff[i]
		var service:Node=actor.get_meta("service")
		spot.person=actor
		actor.show()
		actor.position=spot.cart.position-spot.out*.831+spot.out.cross(Vector3.UP)*.18
		actor.position.y=.0
		actor.rotation.y=atan2(-spot.out.x,-spot.out.z)
		g.art.animate(actor,0.)
		service.work(spot.cart,true,.016)
		var attention:=preload("res://scripts/citizen_attention.gd")
		attention.subject=g.player.position+Vector3.UP*1.59
		attention.now=10.
		for action:String in ["prep","serve","rest"]:
			var tag:="vendor%d-"%i+action
			if action=="serve":
				service.reply("Keep the receipt.",2.36,true)
			elif action=="rest":
				service.leave()
				service.work(spot.cart,true,.016)
			service.age=1.16 if action=="prep" else 3.5
			for j in 24:
				attention.now+=1./60.
				service.work(spot.cart,true,1./60.)
			actor.get_meta("animation").advance(.0)
			if action=="prep":
				await shot(tag,t*Vector3(-.498,1.765,.442),t*Vector3(-.188,1.44,-.606),35.)
			if action=="serve":
				await shot(tag,t*Vector3(.178,1.614,1.331),t*Vector3(-.176,1.46,-.68),22.)
			if action=="rest":
				spot.cart.hide()
				await shot(tag,t*Vector3(.79,1.369,.788),t*Vector3(-.179,1.173,-.744),36.)
				spot.cart.show()
			print("WRIST ",tag," ",service.hand_at)
		service.leave()
		actor.hide()
	await finish()
