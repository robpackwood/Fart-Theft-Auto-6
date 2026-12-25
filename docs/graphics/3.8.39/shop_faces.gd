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
	g._start_run(true)
	g.game_interface.hide()
	g.player.hide()
	var city:Node3D=g.city
	city.weather.select(city,g.camera,city.weather.CLEAR)
	for person in g.people:person.hide()
	for car in g.vehicle_obstacles:car.hide()
	g.camera.attributes=null
	g.view_lens.set_shader_parameter("aperture",.0)
	g.camera.set_orthogonal(9.6,.15,13.8)
	root.size=Vector2i(768,768)
	root.content_scale_size=root.size
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_taa=false
	g.pacing.automatic=false
	var sites:Array=city.shops_open+city.other_shops
	sites.sort_custom(func(a,b):return a.lot.position<b.lot.position)
	for site in sites:
		if site.get("kind")=="deli":
			sites.erase(site)
			sites.append(site)
			break
	var deli:=Vector4.ZERO
	var layers:Array[Image]=[]
	var index:=PackedVector2Array()
	var proof:bool="--proof" in OS.get_cmdline_user_args()
	print("Address book ",sites.size()," ",city.shops_open.size())
	for i in sites.size():
		var shop:Dictionary=sites[i]
		var lot:Vector3=shop.lot.position
		var tile:=(Vector2(lot.x,lot.z)/23.).floor()
		var slot:=Vector2i(tile)+Vector2i(48,48)
		var box:Color=city.island.grid.get_pixelv(slot)
		var roof:Color=city.island.grid.get_pixelv(slot+Vector2i(0,96))
		var levels:Color=city.island.grid.get_pixelv(slot+Vector2i(0,384))
		print("BAKE ",i," ",shop.get("title","independent")," ",lot," ",box," ",roof.r," ",levels)
		if proof and i not in [0,2,8,12,17,24,35,41,51,94]:continue
		if shop.get("kind")=="deli":
			var out:Vector3=shop.normal
			deli=Vector4(lot.x,lot.z,out.x,out.z)
			print("Deli ",deli)
		elif not lot.is_equal_approx(Vector3(tile.x+.5,0.,tile.y+.5)*23.) or index.has(tile) or levels.g>.0 or box.b<=box.r:
			push_error("Bad site at "+str(lot))
			failed=true
			break
		index.append(tile)
		g.stores.windows.update(lot,{})
		for hour in [13,22]:
			var layer:=Image.create(384,512,false,Image.FORMAT_RGB8)
			city.set_clock(hour*60.)
			for side in 4:
				var normal:Vector3=shop.lot.basis.z.rotated(Vector3.UP,float(side)*PI*.5)
				var target:=lot+Vector3.UP*4.8
				g.camera.position=target+normal*6.39
				g.camera.look_at(target)
				g.camera.reset_physics_interpolation()
				city.update_weather(g.camera,g.wind)
				city.shopfronts.collect(true)
				city.update_weather(g.camera,g.wind)
				for frame in (6 if side==0 else 3):
					await process_frame
				var image:=root.get_texture().get_image()
				if image.get_size()!=root.size:failed=true
				image.convert(Image.FORMAT_RGB8)
				var n:=384 if side==0 else 128
				image.resize(n,n,Image.INTERPOLATE_LANCZOS)
				var corner:=Vector2i.ZERO if side==0 else Vector2i(n*(side-1),384)
				layer.blit_rect(image,Rect2i(0,0,n,n),corner)
			if proof or i in [0,1,3,12,35,41,94]:layer.save_png("user://block-%d-%d.png"%[i,hour])
			layer.generate_mipmaps()
			if layer.compress(Image.COMPRESS_S3TC)!=OK:
				push_error("BC1 compression unavailable")
				failed=true
				break
			layers.append(layer)
		if failed:break
	if not failed:
		var album:=Texture2DArray.new()
		if album.create_from_images(layers)!=OK:failed=true
		album.set_meta("places",index)
		album.set_meta("deli",deli)
		if ResourceSaver.save(album,"user://shop_faces.res",ResourceSaver.FLAG_COMPRESS)!=OK:failed=true
		var reload:=ResourceLoader.load("user://shop_faces.res","",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
		if not reload or reload.get_layers()!=2*index.size() or reload.get_meta("places")!=index:failed=true
		if not failed:
			for i in layers.size():
				if reload.get_layer_data(i).get_data()!=layers[i].get_data():failed=true
		print("Layers ",layers.size()," size ",layers[0].get_data_size())
	await finish()
