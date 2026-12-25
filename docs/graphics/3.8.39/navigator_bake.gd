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
	var panel:=Chart.new()
	var view:=SubViewport.new()
	view.disable_3d=true
	view.size=Vector2i(2048,1536)
	panel.g=g
	panel.size=view.size
	panel.prepare_chart()
	root.add_child(view)
	view.add_child(panel)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	for i in 4:await RenderingServer.frame_post_draw
	var chart:=view.get_texture().get_image()
	if chart.get_size()!=view.size:failed=true
	chart.convert(Image.FORMAT_RGB8)
	chart.save_png("user://navigator.png")
	chart.generate_mipmaps()
	var sheet:=ImageTexture.create_from_image(chart)
	var path:="user://navigator.res"
	var err:=ResourceSaver.save(sheet,path,ResourceSaver.FLAG_COMPRESS)
	var readback:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as ImageTexture
	if err!=OK or not readback or readback.get_image().get_data()!=sheet.get_image().get_data():failed=true
	print("GPS ",view.size," saved ",error_string(err))
	view.queue_free()
	await finish()

# Reuse the phone atlas positions at one pixel per metre, before icons,
# mission routes or current traffic. The in-car display crops and rotates.
class Chart extends "res://scripts/atlas_cartography.gd":
	func _draw()->void:
		var offset:=size*.5
		var move:=Transform2D(.0,offset)
		var land:=move*shoreline
		draw_rect(Rect2(Vector2.ZERO,size),Color("104763"))
		draw_polyline(land,Color("18627b"),35.,true)
		draw_polyline(land,Color("337b89"),18.,true)
		draw_polyline(land,Color("ac8768"),5.,true)
		draw_colored_polygon(land,Color("162338"))
		for tile in g.city.island.parks:
			if Island.inland(Vector2(tile)*46.)<54.:continue
			draw_rect(Rect2(offset+Vector2(tile)*46.-Vector2.ONE*18.,Vector2.ONE*36.),Color("164b42"))
		for b:Rect2 in g.city.island.lots.values():
			draw_rect(Rect2(offset+b.position,b.size),Color("25364d"))
		for i in range(-5,5):
			for k in range(-5,5):
				var tile:=Vector2i(i,k)
				var ink:=Color("205348") if tile in g.city.PLAZAS else Color("263b53")
				draw_rect(Rect2(offset+Vector2(tile)*23.+Vector2.ONE*5.,Vector2.ONE*13.),ink)
		for layer in 2:
			var width:=5.8 if layer==0 else 3.8
			var minor:=Color("10172d") if layer==0 else Color("46617e")
			var main:=Color("111930") if layer==0 else Color("6f95b1")
			draw_multiline(move*streets,minor,width)
			draw_multiline(move*inner,minor,width)
			draw_multiline(move*express,main,width+1.)
			Island.Avenues.draw(self,offset,1.,main,width+1.)
		Shore.draw(self,offset,1.,g.city.island.river.decks)
		draw_polyline(move*highway,Color("0d1e37"),8.,true)
		draw_polyline(move*highway,Color("5998aa"),5.,true)
		draw_polyline(move*highway,Color("9fd0ce"),1.,true)
