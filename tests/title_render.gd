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

func frame_has_art()->bool:
	var capture:=root.get_texture().get_image()
	if not capture or capture.is_empty():return false
	# The rainy two-shot is darker than the previous daytime portrait.
	# Check for the logo, each plume and each signature shirt separately
	# so a missing player or an old background cannot pass on sky colour.
	capture.resize(128,72,Image.INTERPOLATE_BILINEAR)
	var logo:=0
	var skyline:=0
	var left:=0
	var right:=0
	var white:=0
	var red:=0
	for y in 72:
		for x in 128:
			var c:=capture.get_pixel(x,y)
			if x<48 and y<30 and c.r>.62 and c.g>.4:logo+=1
			if x>48 and c.b>.46 and c.r+.19<c.b:skyline+=1
			if y>32 and y<57 and c.g>.46 and c.g>c.b+.20 and c.g>c.r+.03:
				if x>38 and x<57:left+=1
				if x>105:right+=1
			if y>27 and y<46:
				if x>52 and x<74 and minf(c.r,c.g)>.60:white+=1
				if x>87 and c.r>.55 and c.r>c.g+.26:red+=1
	print("Opening logo, city, plumes, shirts ",[logo,skyline,left,right,white,red])
	return logo>150 and skyline>92 and left>22 and right>21 and white>15 and red>5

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
	check(intro.name=="Opening" and frame_has_art(),"Both players, clouds and logo before city loading")
	var previous:=.0
	var progressed:=true
	while is_instance_valid(intro) and current_scene==intro:
		var percent:float=intro.meter.strip.scale.x
		progressed=progressed and percent>=previous-.002 and percent<=1.
		previous=percent
		await process_frame
	check(progressed and previous>.58,"Texture progress reached the scene handoff")
	while current_scene==null:await process_frame
	var game:=current_scene
	for i in 12:await RenderingServer.frame_post_draw
	var menu:Control=game.game_interface.title_screen
	check(has_meta("streets_ready") and not has_meta("opening_shot"),"Street warmup finished and released startup data")
	check(menu.visible and menu.play.has_focus() and not game.running,"Play Story receives focus")
	menu.time=.03
	menu.advance(.0)
	for i in 3:await RenderingServer.frame_post_draw
	check(frame_has_art() and menu.scene.texture.get_width()==3840,"Both players, clouds and logo visible on the live title")
	# Resizing from a 16:10 display to an ultrawide one should fill
	# the screen while keeping both the buttons and captions in view.
	for dim in [Vector2i(800,500),Vector2i(1050,450),Vector2i(800,600),Vector2i(800,450)]:
		root.size=dim
		for i in 4:await RenderingServer.frame_post_draw
		var view:=root.get_visible_rect()
		var art:Rect2=menu.scene.get_global_rect()
		var centered:bool=(menu.global_position+menu.FRAME*.5).distance_to(view.get_center())<1.
		var safe:bool=view.encloses(menu.play.get_global_rect()) and view.encloses(menu.title.get_global_rect())
		check(centered and safe and art.encloses(view) and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_EXPAND,"Title fills %s without cropping controls"%str(dim))
		var covered:=true
		for shot in menu.VIEWS.size():
			for age:float in [-menu.DISSOLVE,.0,menu.BLEND]:
				menu.expose(menu.scene,shot,age,menu.time,1.)
				covered=covered and view.encloses(menu.play.get_global_rect()) and menu.scene.get_global_rect().encloses(view)
		menu.advance(.0)
		check(covered,"Every pan covers %s at both ends and the cut"%str(dim))
		if dim==Vector2i(800,500):
			var settings:Control=game.game_interface.settings_panel
			settings.settings()
			for i in 3:await RenderingServer.frame_post_draw
			check(settings.visible and root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP and menu.position.length()<1.,"Settings and mouse targets use the game frame")
			settings.close()
			for i in 3:await RenderingServer.frame_post_draw
			check(menu.play.has_focus() and menu.position.y>0.,"Returning to the title restores the full image and selection")
	menu.hide()
	await RenderingServer.frame_post_draw
	check(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP,"Starting the game restores the HUD frame")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.4).timeout
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0.,"Clean title shutdown")
	if not failures:print("PASS title_render")
	quit(failures)
