extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Avenues:=preload("res://scripts/avenues.gd")
const Units:=preload("res://scripts/units.gd")
var failures:=0
func _initialize()->void:
	call_deferred("test")

func check(ok:bool,label:String)->void:
	if ok: print("OK ",label)
	else:
		failures+=1
		push_error(label)

func test()->void:
	# Only exercise the actual title reset on a dedicated empty test profile.
	if not Driver.isolated_profile():
		quit(1)
		return
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()+"/"
	var profile:=ProjectSettings.globalize_path("user://").simplify_path().trim_prefix(base)
	var run_id:=profile.get_slice("/",0)
	var folder:="Library/Application Support" if OS.get_name()=="macOS" else "appdata"
	var prefix:=run_id+"/rush/"+folder+"/Godot/app_userdata/"
	if run_id.length()!=32 or not run_id.is_valid_hex_number() or not profile.begins_with(prefix):
		push_error("Run via Test-GasCity.ps1 in its isolated Rush profile.")
		quit(1)
		return
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game:Node3D=current_scene
	var ui:Control=game.game_interface
	var panel:Control=ui.settings_panel
	var prefs:Button=ui.title_screen.find_child("Preferences",true,false)
	var fresh:Button=ui.title_screen.find_child("NewGame",true,false)
	prefs.pressed.emit()
	check(panel.visible and panel.page=="settings" and panel.buttons[0].has_focus(),"Title settings focus Controls")
	var printed:=true
	for index in panel.buttons.size():
		panel.buttons[index].grab_focus()
		printed=printed and panel.dial_page.caption.text==panel.dial_page.CARDS[index][1] and panel.dial_page.print_tex.region.size==Vector2(768,432)
	check(printed,"Settings highlights every preview with the matching caption")
	panel.buttons[4].grab_focus()
	var preview:AtlasTexture=panel.dial_page.print_tex
	var frame:Image=load("res://assets/slider-crossing.png").get_image()
	check(frame!=null and frame.get_size()==Vector2i(3840,2160),"Performance uses a full-size city capture")
	if frame:
		frame.convert(Image.FORMAT_RGB8)
		frame.resize(768,432,Image.INTERPOLATE_LANCZOS)
		var displayed:=preview.atlas.get_image().get_region(Rect2i(preview.region))
		check(displayed.get_data()==frame.get_data(),"Performance preview matches the current rain-soaked crossing")
	panel.buttons[0].grab_focus()
	panel.buttons[0].pressed.emit()
	check(panel.page=="controls","Controls live in Settings")
	var tabs:bool=panel.guide.index==0
	var next:=InputEventJoypadButton.new()
	next.button_index=JOY_BUTTON_RIGHT_SHOULDER
	next.pressed=true
	for i in 5:
		panel.handle(next)
		tabs=tabs and panel.guide.index==(i+1)%5 and panel.guide.lines[0].text==panel.guide.ROWS[(i+1)%5][0][0]
		for line:Label in panel.guide.lines:
			tabs=tabs and line.position.x+line.size.x<=1072
	panel.guide.tabs[2].pressed.emit()
	tabs=tabs and panel.guide.index==2
	var left:=InputEventKey.new()
	left.keycode=KEY_LEFT
	left.pressed=true
	panel.handle(left)
	check(tabs and panel.guide.index==1,"Five control tabs fit and wrap using shoulder buttons, mouse targets and keys")
	panel.back()
	panel.buttons[1].pressed.emit()
	check(not ui.theme_on,"Settings mute the soundtrack")
	panel.back()
	fresh.pressed.emit()
	check(panel.page=="new" and panel.buttons[0].has_focus(),"New Game defaults to cancel")
	check(panel.message_label.size.x<=431. and panel.message_label.size.y<=140.,"Save backup explanation fits above Cancel")
	panel.buttons[0].pressed.emit()
	check(not game.running and not panel.visible,"Cancel stays at the title")
	check(game.coast_clock.SAVE.get_file() in panel.SAVES and game.lunch.SAVE.get_file() in panel.SAVES and not "toot-booth.cfg" in panel.SAVES,"Career reset covers lap records and orders, keeping the player's sounds")
	for file in panel.SAVES:
		var save:=FileAccess.open("user://"+file,FileAccess.WRITE)
		save.store_string("old progress "+file)
		save.close()
	fresh.pressed.emit()
	panel.buttons[1].pressed.emit()
	check(panel.page=="players" and panel.buttons.size()==2,"Pick a player before committing the reset")
	var posters:Array=panel.panel.find_children("*","TextureRect",false,false)
	var framed:=posters.size()==2
	for i in posters.size():
		var photo:Texture2D=posters[i].texture
		framed=framed and photo!=null and photo.resource_path=="res://assets/portraits/choice_%d.png"%(i+1)
		framed=framed and is_equal_approx(photo.get_size().aspect(),posters[i].size.aspect())
	check(framed,"Each card fits its own in-game portrait independently of the city splash")
	panel.buttons[1].pressed.emit()
	await scene_changed
	await process_frame
	game=current_scene
	ui=game.game_interface
	panel=ui.settings_panel
	var backed:=0
	for sub in DirAccess.get_directories_at("user://"):
		if sub.begins_with("backup-"):
			for file in panel.SAVES:
				if FileAccess.get_file_as_string("user://"+sub+"/"+file)=="old progress "+file:backed+=1
	check(backed==panel.SAVES.size() and not ui.theme_on,"Back up all career saves and keep sound preferences")
	check(game.running and game.campaign.phone.visible and game.campaign.logbook.active=="" and game.mission==10,"New Game opens the mission list in free roam")
	check(game.campaign.logbook.avatar==2 and game.wallet.get_item("shades")==1,"Heartbreaker starts with aviators")
	var saved_story=preload("res://scripts/story_log.gd").new()
	var saved_wallet=preload("res://scripts/wallet.gd").new()
	saved_story.read()
	saved_wallet.load_career(saved_story.avatar!=0)
	check(saved_story.avatar==2 and saved_wallet.get_item("shades")==1,"Continue keeps the player and aviators")
	game.campaign.join("buns")
	game.set_process(false)
	var grid:AStarGrid2D=game.city.island.routes()
	for id in Avenues.ROUTES.size():
		var clear:=true
		for j in 121:
			var u:=j/120.
			var pt:=Avenues.at(id,u)
			var normal:=(Avenues.at(id,u+.001)-Avenues.at(id,u-.001)).normalized().orthogonal()
			for side:float in [-2.48,0.,2.48]:
				var q:Vector2=pt+normal*side
				var p:=Vector3(q.x,0,q.y)
				if not game.city.clear_at(p,1.37) or game.city.foot_surface(p)==1:clear=false
			if grid.is_point_solid(Vector2i((pt/4.6).round())):clear=false
		check(clear,Avenues.NAMES[id]+" lanes, traction and navigation")
	var fleet:Dictionary={}
	for car in game.cars:
		var model:int=car.get_meta("series",0)
		if model:fleet[model]=fleet.get(model,0)+1
	for id in range(1,5):
		check(fleet.get(id,0)>=2,"Downtown and riverside both stock "+game.Fleet.SPECS[id].name)
	for id in range(1,5):
		var model:=preload("res://scripts/driving_dynamics.gd").new()
		model.handling=game.Fleet.SPECS[id]
		model.throttle=1.
		for j in 900:model.advance(1./90.)
		check(is_equal_approx(model.speed,model.handling.top),"%s on level tarmac reaches %.1f mph"%[model.handling.name,Units.mph(model.speed)])
	check(game.cars[3].get_meta("handling").name=="BREEZE GT" and game.cars[3].get_meta("length_ratio")<.9,"The silver Breeze GT shares the short two-door body")
	var coupes:Dictionary={}
	for car:Node3D in game.cars:
		var id:int=car.get_meta("series",0)
		if id not in [1,2] or coupes.has(id):continue
		coupes[id]=true
		var ratio:float=game.Fleet.length_ratio(id)
		var shell:MeshInstance3D=car.get_meta("cabin_glass")
		var length:float=shell.mesh.get_aabb().size.x*shell.scale.x
		var far:MeshInstance3D=car.get_node("StreetBody")
		var distant:float=far.mesh.get_aabb().size.x*far.scale.x
		check(length<4.05 and length>3.7 and absf(length-distant)<.12,"Coupe %d has matching short close and far bodies (%.4f / %.4f)"%[id,length,distant])
		var hubs:=true
		for pivot:Node3D in car.get_meta("axles"):
			if absf(absf(pivot.position.z)-1.318*ratio)>.001:hubs=false
		check(hubs and absf(car.get_node("LicensePlate").position.z-2.30*ratio)<.001,"Short wheelbase and plate placement on coupe %d"%id)
		var only:Array[Node3D]=[car]
		var behind:=car.to_global(Vector3(0,0,2.17))
		var bumper:=car.to_global(Vector3(0,0,1.92))
		check(game.city._vehicle_clear(behind,behind,.05,only,null) and not game.city._vehicle_clear(bumper,bumper,.05,only,null),"Tail obstruction ends at new bumper on coupe %d"%id)
	check(coupes.size()==2,"Both coupe variants checked")
	check(game.cars[2].get_meta("handling").top>4.*game.cars[4].get_meta("handling").top,"Distinct top speeds")
	game.player.position=game.cars[0].position+Vector3.LEFT*2.2
	game.interact()
	var radio:Node=game.radio
	var mix:Node=ui.theme_player
	check(game.current_car!=null,"Enter the starter car")
	if not ui.theme_on:ui._toggle_music()
	check(radio.enabled and radio.station==0,"Radio starts on the local show")
	for i in radio.TRACKS.size():
		var pad:=InputEventJoypadButton.new()
		pad.button_index=JOY_BUTTON_DPAD_RIGHT
		pad.pressed=true
		game._unhandled_input(pad)
		mix.mix_for(game,true,1.)
		var deck:AudioStreamPlayer=radio.discs[i]
		for wait in 100:
			if deck.playing and radio.pool.records.has(radio.following(i)):break
			await process_frame
			mix.mix_for(game,true,1.)
		check(radio.station==i+1 and deck.playing and not deck.stream_paused and absf(deck.stream.get_length()-radio.Crate.seconds(radio.queued(i)))<.3,"D-pad tunes "+radio.station_name())
		var first:=deck.stream
		deck.finished.emit()
		check(deck.playing and deck.stream!=first and absf(deck.stream.get_length()-radio.Crate.seconds(radio.queued(i)))<.3,"Next recording plays on track end")
		mix.mix_for(game,false,1.)
		check(deck.stream_paused,"Mute also pauses the FM deck")
	check(radio.pool.errors.is_empty() and radio.pool.records.size()<=4 and radio.pool.released>0,"Dial evicts old songs from the loading pool")
	radio.tune(game,1)
	check(not radio.enabled,"Next station cycles to off")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(.35).timeout
	if not failures:print("PASS rush")
	quit(failures)
