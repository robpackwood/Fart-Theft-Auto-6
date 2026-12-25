extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Lesson:=preload("res://scripts/tootorial.gd")
var game:Node3D
var lesson:Control
var failed:=0
var detached:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failed+=1
		push_error("FAIL "+label+" at "+str(game.player.position)+" step "+str(lesson.step if lesson else -1))

func tap(key:Key=KEY_NONE,btn:JoyButton=JOY_BUTTON_INVALID)->void:
	for down in [true,false]:
		if key!=KEY_NONE:
			var k:=InputEventKey.new()
			k.keycode=key
			k.pressed=down
			root.push_input(k)
		else:
			var pad:=InputEventJoypadButton.new()
			pad.button_index=btn
			pad.pressed=down
			root.push_input(pad)

func sim(keys:Array,frames:int)->void:
	game.keys=keys
	for frame in frames:game._process(1./30.)
	game.keys=[]

func saves()->Dictionary:
	var result:={}
	for name in game.game_interface.settings_panel.SAVES:
		if FileAccess.file_exists("user://"+name):
			result[name]=FileAccess.get_file_as_bytes("user://"+name)
	return result

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(462)
	game=Driver.new()
	root.add_child(game)
	game.set_process(false)
	var ui:Control=game.game_interface
	var book:RefCounted=game.campaign.logbook
	book.start()
	book.begin("buns")
	book.checkpoint("buns",3)
	ui.title_screen.present()
	await process_frame
	var before:=saves()
	tap(KEY_NONE,JOY_BUTTON_DPAD_DOWN)
	check(ui.title_screen.title.text=="HOT DROP","Toot-orial is reachable below Continue")
	tap(KEY_NONE,JOY_BUTTON_A)
	lesson=game.tootorial
	check(lesson!=null and game.running and not game.campaign.live and not ui.title_screen.visible,"Controller launches practice separately from story")
	if not lesson:
		quit(1)
		return
	sim([],2)
	check(lesson.bag.get_child_count()==4 and is_equal_approx(lesson.bag.position.y,game.city.street_floor(lesson.ORDER)) and lesson.lid.rotation.x< -1.5 and
		lesson.bag.get_node("Pepperoni").mesh.get_meta("indices").size()==3,"Open the hinged Hot Drop box with three detail levels")
	check(lesson.keycap.text=="Left stick","Controller movement prompt")
	tap(KEY_G)
	check(lesson.step==Lesson.PICKUP,"No remote pickup")
	tap(KEY_ESCAPE)
	check(game.paused and lesson.panel.visible,"Practice pause")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(ui.settings_panel.visible and ui.settings_panel.page=="controls","All controls are available while paused")
	if ui.settings_panel.visible:
		for i in 5:
			check(ui.settings_panel.guide.index==i,"Guide topic "+str(i+1))
			tap(KEY_ENTER)
		check(not ui.settings_panel.visible and game.paused,"Guide returns to practice pause after five topics")
	if game.paused:tap(KEY_ESCAPE)
	check(not game.paused and lesson.step==Lesson.PICKUP,"Back resumes at same step")
	sim([KEY_W],28)
	sim([],9)
	check(lesson.lid.rotation.x> -1.5,"The lid folds as the player approaches")
	check(lesson.keycap.text=="G","Keyboard step changes after walking up")
	tap(KEY_G)
	check(lesson.step==Lesson.JUMP and not lesson.bag.visible,"Collect both pizzas")
	tap(KEY_SPACE)
	check(lesson.step==Lesson.BOARD and game.jump_time>0.,"Successful jump-fart")
	sim([],35)
	sim([KEY_W],22)
	sim([],7)
	tap(KEY_NONE,JOY_BUTTON_Y)
	check(lesson.step==Lesson.VENT and game.current_car==game.cars[0],"Take the marked car")
	sim([],96)
	tap(KEY_NONE,JOY_BUTTON_B)
	check(game.windows_open and lesson.step==Lesson.PHONE,"Controller opens windows")
	tap(KEY_TAB)
	check(lesson.waiting and game.paused,"Practice phone opens")
	tap(KEY_ENTER)
	check(lesson.chart.visible and lesson.chart.route.size()>1,"Map previews the real road")
	tap(KEY_ESCAPE)
	check(not game.paused and lesson.step==Lesson.ROUTE,"Back keeps the destination")
	tap(KEY_NONE,JOY_BUTTON_DPAD_UP)
	tap(KEY_NONE,JOY_BUTTON_A)
	check(not game.paused and lesson.step==Lesson.DRIVE and game.destination_map.destination==Lesson.BAY,"Accept route on controller")
	if not game.current_car or game.paused:
		quit(1)
		return
	for i in 210:
		sim([KEY_W],1)
		if lesson.step==Lesson.BRAKE:break
	check(lesson.step==Lesson.BRAKE,"Driving prompts the player to slow down")
	for i in 160:
		var keys:=[KEY_SPACE]
		if game.current_car.position.z>Lesson.BAY.z+4. and float(game.current_car.get_meta("speed"))<1.:keys=[KEY_W]
		if game.current_car.position.z<Lesson.BAY.z-4.:keys=[KEY_S]
		sim(keys,1)
		if lesson.step==Lesson.EXIT:break
	check(lesson.step==Lesson.EXIT,"Brake and stop in the delivery bay")
	tap(KEY_E)
	sim([],96)
	check(lesson.step==Lesson.DELIVER and not game.current_car,"Leave the car on foot")
	for i in 90:
		if lesson._near(Lesson.DOOR,1.65):break
		sim([KEY_W],1)
	sim([],6)
	tap(KEY_G)
	check(lesson.bag.visible and is_equal_approx(lesson.bag.position.y,game.city.street_floor(lesson.DOOR)) and is_zero_approx(lesson.lid.rotation.x),"Deliver the order closed")
	check(lesson.step==Lesson.BELL,"Reach the doorstep and hand off the order")
	tap(KEY_F)
	check(lesson.step==Lesson.DONE and game.paused and lesson.panel.visible,"Ring the bell and finish")
	check(lesson.primary.accessibility_name=="CONTINUE","Offer the saved checkpoint after a delivery")
	tap(KEY_DOWN)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(lesson.step==Lesson.PICKUP and not game.paused and lesson.bag.visible and lesson.lid.rotation.x< -1.5,"Replay resets the mission")
	game.score=100001
	game._save_record()
	game._save_side_progress()
	game._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(not before.is_empty() and before==saves() and book.active=="buns" and book.step_for("buns")==3,"Existing story, wallet, side progress and records untouched")
	# Exercise the same scene reload as the release. The driver was created
	# without a PackedScene, so give it the normal play scene for the reload.
	var shadow:=game.people[0].get_meta("actor_shadow") as MeshInstance3D
	shadow.tree_exited.connect(func():
		shadow.capture()
		detached=true,CONNECT_ONE_SHOT)
	game.scene_file_path="res://main.tscn"
	current_scene=game
	lesson._set_step(Lesson.DONE)
	tap(KEY_ENTER)
	for i in 40:
		await process_frame
		if is_instance_valid(current_scene) and current_scene!=game:break
	game=current_scene
	await process_frame
	lesson=game.tootorial
	check(detached,"The last skeleton update is safe after the old street detaches")
	check(lesson==null and game.campaign.live and not game.wallet.read_only and game.wedding.tour_active and game.mission==3,"Continue restores the real checkpoint and normal wallet")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failed==0:print("PASS tootorial")
	quit(failed)
