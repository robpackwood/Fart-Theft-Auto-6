extends SceneTree

# Also runs as an external test against an exported pack.
var failed:=false
var full:="--complete-film" in OS.get_cmdline_user_args()
var capture:="--film-stills" in OS.get_cmdline_user_args()

func _initialize()->void:call_deferred("run")

func check(value:bool,message:String)->void:
	if value:print("OK ",message)
	else:
		failed=true
		push_error(message)

func key(code:Key,shift:=false)->void:
	for down in [true,false]:
		var k:=InputEventKey.new()
		k.keycode=code
		k.pressed=down
		k.shift_pressed=shift
		root.push_input(k,true)

func button(code:JoyButton)->void:
	for down in [true,false]:
		var b:=InputEventJoypadButton.new()
		b.button_index=code
		b.pressed=down
		root.push_input(b,true)

func snap(tag:String)->void:
	if capture:root.get_texture().get_image().save_png("user://"+tag+".png")

func run()->void:
	if not "/.build-tools/test-runs/" in OS.get_user_data_dir().replace("\\","/") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.unfocusable=true
	var result:=change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	if result!=OK:
		quit(1)
		return
	await scene_changed
	var intro:=current_scene
	while current_scene==intro or current_scene==null:await process_frame
	var game:=current_scene
	var ui=game.game_interface
	var menu=ui.title_screen
	for i in 400:
		if menu.play.has_focus() and menu.page.visible:break
		await process_frame
	RenderingServer.force_draw(false)
	snap("opening")
	var book=game.campaign.logbook
	var state:=[book.started,book.active,book.steps.duplicate(),book.done.duplicate()]
	var audio=ui.theme_player.decks[ui.theme_player.TITLE]
	var paused:bool=audio.stream_paused
	button(JOY_BUTTON_DPAD_UP)
	button(JOY_BUTTON_DPAD_UP)
	check(menu.watch.has_focus(),"Trailer is immediately above Quit")
	await create_timer(.24).timeout
	RenderingServer.force_draw(false)
	snap("watch")
	button(JOY_BUTTON_A)
	await process_frame
	var film=menu.projection
	if not film:
		push_error("No trailer opened")
		quit(1)
		return
	check(not menu.page.visible and audio.stream_paused,"Film owns the mix")
	check(film.cues.size()>40 and film.cues[0].begin==.58,"English cue sheet")
	key(KEY_B,true)
	check(not game.has_meta("render_benchmark"),"No title shortcuts behind the movie")
	key(KEY_C)
	for i in 450:
		if film.movie.stream_position>1.4:break
		await process_frame
	key(KEY_SPACE)
	var position:float=film.movie.stream_position
	print("Playback position ",position)
	await create_timer(.15).timeout
	RenderingServer.force_draw(false)
	snap("paused")
	check(film.movie.paused and is_equal_approx(position,film.movie.stream_position) and position>1.,"Decoded and paused a real movie frame")
	check(film.subtitle.text.begins_with("In a city"),"Caption matches the opening line")
	var area:=root.get_visible_rect()
	var bounds:Rect2=film.frame.get_global_rect()
	check(bounds.get_center().distance_to(area.get_center())<1. and absf(bounds.size.aspect()-16./9.)<.001 and area.grow(1.).encloses(bounds),"Movie fits without stretching")
	for down in [true,false]:
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		click.position=film.cc_hint.get_global_rect().get_center()
		root.push_input(click,true)
	check(not film.captions and film.movie.paused,"Mouse toggles CC independently")
	button(JOY_BUTTON_Y)
	check(film.captions,"Controller restores CC")
	button(JOY_BUTTON_A)
	check(not film.movie.paused,"Controller resumes playback")
	button(JOY_BUTTON_B)
	await process_frame
	check(not menu.projection and menu.watch.has_focus() and menu.page.visible and audio.stream_paused==paused,"Back restores focus and music")
	key(KEY_ENTER)
	await process_frame
	check(menu.projection!=null,"Replay by keyboard")
	key(KEY_ESCAPE)
	await process_frame
	check(not menu.projection and menu.watch.has_focus(),"Escape restores title")
	if full:
		key(KEY_ENTER)
		await process_frame
		var last:=0.
		var tag:=0
		var deadline:=Time.get_ticks_msec()+160000
		while menu.projection and Time.get_ticks_msec()<deadline:
			var now:float=menu.projection.movie.stream_position
			last=maxf(now,last)
			if tag<4 and now>=[17.,57.,77.,117.][tag]:
				snap("scene"+str(tag))
				print("PLAY ",now)
				tag+=1
			await process_frame
		check(not menu.projection and last>119. and last<120.1,"Full playback finished at %.2f seconds"%last)
		check(menu.watch.has_focus() and menu.page.visible and audio.stream_paused==paused,"Natural ending restores the menu and music")
	check(not game.running and state==[book.started,book.active,book.steps,book.done],"No story changes")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS trailer_render")
	quit(int(failed))
