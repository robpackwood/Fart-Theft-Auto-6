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
	if image.get_size()!=Vector2i(2560,1440) or image.save_png("user://"+tag+".png")!=OK:failed=true
	print("VIEW ",tag, " ",image.get_size()," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func finish()->void:
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS preview")
	quit(int(failed))

func setup()->bool:
	var version:String=ProjectSettings.get_setting("application/config/version")
	print("VERSION ",version," ",RenderingServer.get_current_rendering_method())
	print("PATH ",OS.get_user_data_dir()," ",ProjectSettings.globalize_path("res://")," test-driver visible ",ResourceLoader.exists("res://tests/test_driver.gd")," release ",OS.has_feature("release"))
	if version not in ["3.8.38","3.8.39"]:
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
	g.campaign.start_as(2)
	g.campaign.close_phone()
	for i in 20:g._process(.05)
	g.game_interface.hide()
	g.city.weather.select(g.city,g.camera,g.city.weather.CLEAR)
	g.city.set_clock(895.)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",5.0)
	var group:=[[],[],[]]
	for node:MeshInstance3D in g.city.find_children("PalmShadow","MeshInstance3D",true,false):
		var tree:=node.get_parent() as MeshInstance3D
		group[palm_species(tree.global_position)].append(tree)
	for k in 3:
		var plants:Array=group[k]
		plants.sort_custom(func(a,b):return a.global_position.length_squared()<b.global_position.length_squared())
		for i in mini(2,plants.size()):
			var tree:MeshInstance3D=plants[i]
			var p:=tree.global_position
			var name:String=["coconut","sabal","phoenix"][k]+str(i)
			var v:=Vector3(p.x,0,p.z).normalized()
			var dir:=Basis(Vector3.UP.cross(v),Vector3.UP,v).scaled(tree.scale)
			print("TREE ",name," ",tree.mesh.resource_name," ",p," ",tree.scale)
			await shot(name,p+dir*Vector3(.41,1.45,-7.92),p+dir*Vector3(0,3.47,0),54.)
			await shot(name+"-head",p+dir*Vector3(-.45,4.18,-4.25),p+dir*Vector3(.0,5.14,.2),52.)
	await shot("alleys",Vector3(1.65,1.54,2.33),Vector3(7.86,4.32,-18.3),48.)
	await shot("avenue",Vector3(1.47,1.7,21.48),Vector3(-10.33,3.16,7.1),49.)
	await finish()

func palm_species(at: Vector3) -> int:
	# Stable by address, independent of the lot generator's random stream.
	# Keep more coconuts around the fringe of the island.
	var x:=floori(at.x/23.)
	var z:=floori(at.z/23.)
	var plot:=posmod(5*x+11*z+x*z+3*(x^z),17)
	var fringe:=Vector2(at.x,at.z).length_squared()>670.*670.
	if plot<(10 if fringe else 6):return 0
	return 1 if plot<(14 if fringe else 11) else 2
