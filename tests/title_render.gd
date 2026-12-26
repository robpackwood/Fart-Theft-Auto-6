extends SceneTree

# Load from the same entry point as both exports. Keep the game scripts out
# of this script's preload graph so the cold loading path is exercised.
func _initialize()->void:call_deferred("run")

var failures:=0
func check(ok:bool,line:String)->void:
	if ok:print("OK ",line)
	else:
		failures+=1
		push_error(line)

func frame_has_art(picture:TextureRect)->bool:
	var capture:=root.get_texture().get_image()
	if not capture or capture.is_empty():return false
	# Identify the live city shot and its rain treatment, then check for
	# the bright logo, lit skyline and warm brickwork in the rendered frame.
	if not picture.texture or picture.texture.resource_path!="res://assets/east-bank.png":return false
	if picture.material.get_shader_parameter("shot")!=3:return false
	capture.resize(128,72,Image.INTERPOLATE_BILINEAR)
	var logo:=0
	var skyline:=0
	var brick:=0
	for y in 72:
		for x in 128:
			var c:=capture.get_pixel(x,y)
			if x<48 and y<30 and c.r>.62 and c.g>.4:logo+=1
			if x>48 and y<52 and c.b>.42 and c.b>c.r+.1:skyline+=1
			if x>65 and x<110 and y<43 and c.r>.27 and c.r>c.g+.07:brick+=1
	print("Opening logo, skyline and brickwork ",[logo,skyline,brick])
	return logo>110 and skyline>45 and brick>20

# The Settings contact sheet is baked separately. Compare each cell with its
# actual 4K source, allowing one code value of rounding across platforms.
func previews_match(views:Array)->bool:
	var sheet:Image=load("res://assets/type/title-prints.res").get_image()
	if not sheet or sheet.get_size()!=Vector2i(2304,1296):return false
	sheet.convert(Image.FORMAT_RGB8)
	var size:=Vector2i(768,432)
	for i in views.size():
		var frame:=Image.load_from_file(ProjectSettings.globalize_path(views[i]))
		if not frame or frame.get_size()!=size*5:return false
		frame.convert(Image.FORMAT_RGB8)
		frame.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
		var cell:=sheet.get_region(Rect2i(Vector2i(i%3,i/3)*size,size))
		if frame.compute_image_metrics(cell,false).max>1.01/255.:
			print("Stale Settings preview ",views[i])
			return false
	return true

func press_b()->void:
	for down in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_B
		key.pressed=down
		root.push_input(key)

func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	var save:=ProjectSettings.globalize_path("user://").simplify_path()
	var method:="gl_compatibility" if "--expected-renderer=gl_compatibility" in OS.get_cmdline_user_args() else "forward_plus"
	if not save.begins_with(folder+"/") or DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!=method:
		push_error("Run via Test-GasCity.ps1 -CheckGraphics with a real renderer and an isolated test profile.")
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(800,450)
	var code:=change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	if code!=OK:
		push_error("Cannot open the configured startup scene")
		quit(1)
		return
	await scene_changed
	var intro:=current_scene
	await RenderingServer.frame_post_draw
	check(intro.name=="Opening" and frame_has_art(intro.scene),"East Bank skyline, brickwork and logo before city loading")
	var prefetched:={}
	var previous:=.0
	var progressed:=true
	while is_instance_valid(intro) and current_scene==intro:
		var percent:float=intro.meter.strip.scale.x
		progressed=progressed and percent>=previous-.002 and percent<=1.
		previous=percent
		if intro.finishing:
			for resource:Resource in intro.ready_maps:
				if resource.resource_path.get_file() in ["finger.res","lead.res","gl_buildings.res","choice_1.png","choice_2.png"]:
					prefetched[resource.resource_path.get_file()]=resource.get_instance_id()
		await process_frame
	check(progressed and previous>.58,"Texture progress reached the scene handoff")
	while current_scene==null:await process_frame
	var game:=current_scene
	check(not has_meta("opening_maps"),"Startup references released after actor setup")
	check(prefetched.has("gl_buildings.res")==(method=="gl_compatibility") and not prefetched.has("choice_1.png") and not prefetched.has("choice_2.png"),"Load only the active facade atlas and defer menu cards")
	for actor:String in ["finger.res","lead.res"]:
		var path:="res://assets/portraits/"+actor
		check(ResourceLoader.has_cached(path) and prefetched.get(actor)==load(path).get_instance_id(),"Reused the prefetched "+actor)
	for i in 12:await RenderingServer.frame_post_draw
	var menu:Control=game.game_interface.title_screen
	check(has_meta("streets_ready") and not has_meta("opening_shot"),"Street warmup finished and released startup data")
	check(root.disable_3d and game.camera.cull_mask==0,"Street renderer rests behind the menu after warmup")
	check(previews_match(menu.VIEWS),"Every Settings preview matches the current 4K city view")
	check(menu.visible and menu.play.has_focus() and not game.running,"Play Story receives focus")
	menu.time=.03
	menu.advance(.0)
	for i in 3:await RenderingServer.frame_post_draw
	check(frame_has_art(menu.scene) and menu.scene.texture.get_width()==3840,"East Bank skyline, brickwork and logo visible on the live title")
	# Resizing from a 16:10 display to an ultrawide one should fill
	# the screen while keeping both the buttons and captions in view.
	for dim in [Vector2i(800,500),Vector2i(1050,450),Vector2i(800,600),Vector2i(800,450)]:
		root.size=dim
		for i in 4:await RenderingServer.frame_post_draw
		var view:=root.get_visible_rect()
		var art:Rect2=menu.scene.get_global_rect()
		var centered:bool=(menu.global_position+menu.FRAME*.5).distance_to(view.get_center())<1.
		var safe:bool=view.encloses(menu.play.get_global_rect()) and view.encloses(menu.watch.get_global_rect()) and view.encloses(menu.title.get_global_rect())
		check(centered and safe and art.encloses(view) and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND,"Title fills %s without cropping controls"%str(dim))
		var covered:=true
		for shot in menu.VIEWS.size():
			for age:float in [-menu.DISSOLVE,.0,menu.BLEND]:
				menu.expose(menu.scene,shot,age,menu.time,1.)
				covered=covered and view.encloses(menu.play.get_global_rect()) and menu.scene.get_global_rect().encloses(view)
		menu.advance(.0)
		check(covered,"Every pan covers %s at both ends and the cut"%str(dim))
		if dim in [Vector2i(800,500),Vector2i(800,450)]:
			menu.time=.03
			menu.advance(.0)
			for i in 3:await RenderingServer.frame_post_draw
			check(frame_has_art(menu.scene),"Cover framing at "+str(dim))
		if dim==Vector2i(800,500):
			var settings:Control=game.game_interface.settings_panel
			settings.settings()
			for i in 3:await RenderingServer.frame_post_draw
			check(settings.visible and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP and menu.position.length()<1.,"Settings and mouse targets use the game frame")
			press_b()
			check(not menu.beach and settings.visible,"Settings ignores the title art shortcut")
			settings.close()
			for i in 3:await RenderingServer.frame_post_draw
			check(menu.play.has_focus() and menu.position.y>0.,"Returning to the title restores the full image and selection")
	# Send genuine input to the live menu while another shot is loading.
	if "--capture-title" in OS.get_cmdline_user_args():root.size=Vector2i(1600,900)
	menu.time=menu.BLEND+2.
	menu.advance(.0)
	press_b()
	menu.advance(menu.BLEND+1.)
	for i in 8:await RenderingServer.frame_post_draw
	check(menu.beach and menu.scene.texture.resource_path==menu.BEACH_ART and menu.scene.material.get_shader_parameter("shot")==menu.PORTRAIT_LOOK and not menu.next.visible and menu.play.has_focus(),"B holds the alternate cover from another slide without moving focus")
	if "--capture-title" in OS.get_cmdline_user_args():
		check(root.get_texture().get_image().save_png("user://beach.png")==OK,"Saved the alternate title frame")
	press_b()
	for i in 3:await RenderingServer.frame_post_draw
	check(not menu.beach and frame_has_art(menu.scene),"B restores the city and restarts the show")
	if "--capture-title" in OS.get_cmdline_user_args():
		check(root.get_texture().get_image().save_png("user://opening.png")==OK,"Saved the standard title frame")
	press_b()
	menu.hide()
	await RenderingServer.frame_post_draw
	check(not menu.beach and not menu.scene.texture and not menu.next.texture,"Leaving the title releases the alternate art")
	check(not root.disable_3d and game.camera.cull_mask!=0,"Leaving the title restores the 3D viewport and camera")
	menu.show()
	check(root.disable_3d,"Returning to the menu suspends 3D again")
	menu.hide()
	check(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP,"Starting the game restores the HUD frame")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.4).timeout
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0.,"Clean title shutdown")
	if not failures:print("PASS title_render")
	quit(failures)
