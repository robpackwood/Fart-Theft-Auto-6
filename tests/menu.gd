extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var failed:=0
var g:Node3D
var ui:Control

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failed+=1
		push_error(what)

func pad(button:JoyButton)->void:
	var press:=InputEventJoypadButton.new()
	press.button_index=button
	press.pressed=true
	root.push_input(press)
	var release:=InputEventJoypadButton.new()
	release.button_index=button
	root.push_input(release)
	ui.advance(.5)

func walk(label:String)->void:
	var visited:=[]
	var fit:=true
	for j in ui.options.size():
		var here:Button=root.gui_get_focus_owner()
		if not here:
			fit=false
			break
		visited.append(String(here.name))
		fit=fit and here.position.y>=292. and here.position.y+here.size.y<=640.
		fit=fit and ui.title.get_global_rect().end.x<=1240. and ui.title.size.x<=745.
		pad(JOY_BUTTON_DPAD_DOWN)
	check(visited==["Play","Tootorial","NewGame","Preferences","Trailer","Quit"] and ui.play.has_focus(),label+" has one story button, practice and wraparound navigation")
	check(fit,label+" entries and description fit")
	pad(JOY_BUTTON_DPAD_LEFT)
	check(ui.options[-1].has_focus(),label+" left returns to Quit")
	pad(JOY_BUTTON_DPAD_RIGHT)
	check(ui.play.has_focus(),label+" right wraps to Play")

func progress_text()->void:
	var book=g.campaign.logbook
	var before=book.steps.duplicate()
	var count:=0
	var overflow:=[]
	for id:String in ui.Episodes.ORDER:
		ui.active_id=id
		var job:Dictionary=ui.Episodes.INFO[id]
		for step in job.steps.size():
			book.steps[id]=step
			ui._select(0)
			count+=1
			var fits:bool=ui.title.get_combined_minimum_size().x<=743. and ui.line.get_combined_minimum_size().x<=732.
			if not fits or not ui.line.text.begins_with(job.steps[step]):overflow.append(id+" "+str(step))
	book.steps=before
	ui.present()
	check(overflow.is_empty(),str(count)+" Continue captions fit the menu and match their checkpoints "+str(overflow))

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	ui=g.game_interface.title_screen
	g.game_interface.set_process(false)
	await process_frame
	check(ui.captions[0].text=="PLAY STORY" and ui.title.text=="DEAD AIR","Fresh story has a single opening")
	check(ui.scene.size.x==1352 and ui.get_child(4).size.y<=272,"City and logo scale to their intended rectangles")
	var edition:Label=ui.page.get_node("Edition")
	var version:String=ProjectSettings.get_setting("application/config/version")
	var channel:String=ProjectSettings.get_setting("application/config/release_channel","")
	check(version in edition.text and (channel.is_empty() or edition.text.ends_with(channel.to_upper()))
		and edition.get_combined_minimum_size().x<=edition.size.x and edition.get_rect().end.x<=1056.,
		"Title identifies the build without covering the studio credit")
	var scenes:Dictionary={}
	for j in ui.VIEWS.size():
		ui.time=ui.BLEND*j+1.3
		ui.advance(.0)
		scenes[ui.scene.texture.resource_path]=ui.scene.texture.get_size()==Vector2(3840,2160) and ui.scene.visible and not ui.next.visible
		ui.advance(ui.BLEND-1.4)
		check(ui.time<=ui.BLEND*(j+1)-ui.DISSOLVE and not ui.next.visible,"Pending texture holds the current frame")
		for frame in 300:
			if ui.next.texture:break
			await process_frame
		ui.advance(ui.DISSOLVE-.1)
		check(ui.next.visible and ui.next.texture and ui.next.texture.resource_path==ui.VIEWS[(j+1)%ui.VIEWS.size()],"Transition to scene %s including wrap"%j)
	var previews:=load("res://assets/type/title-prints.res") as Texture2D
	check(previews.get_size()==Vector2(2304,1296),"Settings has a 3 by 3 sheet for the city captures")
	check(scenes.size()==8 and ui.LOOKS.size()==8 and not "res://assets/who-dealt-it.png" in scenes and not false in scenes.values(),"Eight city and car 4K backgrounds with only the active shot visible between transitions")
	check(ProjectSettings.get_setting("application/boot_splash/image")==ui.VIEWS[0] and ui.VIEWS[0]=="res://assets/east-bank.png","Launch and title both open over East Bank")
	walk("Fresh")
	for key in [KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6]:
		var event:=InputEventKey.new()
		event.keycode=key
		event.pressed=true
		root.push_input(event)
		event.pressed=false
		root.push_input(event)
	pad(JOY_BUTTON_Y)
	check(not g.running and ui.visible,"The old mode shortcuts cannot split the story")
	var picker=g.game_interface.settings_panel
	picker.choose_player(false)
	var photos:=[]
	for item in picker.panel.get_children():
		if item is TextureRect and item.texture:
			photos.append(item.texture.resource_path)
			check(item.texture.get_size()==item.size*3.,"Full resolution player card matches the picker aspect ratio")
	check(photos==picker.PLAYER_PORTRAITS,"The Finger and Heartbreaker appear in selection order")
	picker.close()
	await process_frame
	var book=g.campaign.logbook
	book.start()
	book.begin("buns")
	book.checkpoint("buns",3)
	ui.present()
	check(ui.captions[0].text=="CONTINUE" and ui.line.text.begins_with("Park at the stage"),"Next objective on Continue")
	progress_text()
	walk("Continue")
	ui.present()
	ui.advance(1.33)
	pad(JOY_BUTTON_A)
	await process_frame
	check(g.running and g.campaign.live and g.wedding.tour_active and g.mission==3,"Controller resumes the exact displayed objective")
	check(not ui.visible and g.camera.cull_mask!=0,"City visible after Continue")
	for j in 300:
		if ui.pending.is_empty():break
		await process_frame
	check(ui.pending.is_empty() and not ui.next.texture and not ui.scene.texture,"Menu releases completed and in-flight pictures after Continue")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failed:print("PASS menu")
	quit(failed)
