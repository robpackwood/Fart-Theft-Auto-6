extends SceneTree

# Test the player-facing controls against an exported PCK with a fresh profile.
var game:Node3D
var failed:=false

func _initialize()->void:call_deferred("run")

func press(key:Key)->void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._unhandled_input(event)

func record(name:String)->void:
	game.camera.reset_physics_interpolation()
	game.city.update_weather(game.camera,game.wind)
	for i in 8:await RenderingServer.frame_post_draw
	var view:=root.get_texture().get_image()
	if view.is_empty() or view.save_png("user://"+name+".png")!=OK:failed=true
	print("Photo ",name," ",view.get_size()," ",game.photo_mode.portrait.look)

func run()->void:
	var profile:=ProjectSettings.globalize_path("user://").simplify_path().replace("\\","/")
	if not "/.build-tools/test-runs/" in profile or DisplayServer.get_name()=="headless" or ResourceLoader.exists("res://tests/test_driver.gd"):
		quit(2)
		return
	if ProjectSettings.get_setting("application/config/version")!="3.8.42" or FileAccess.file_exists(load("res://scripts/story_log.gd").FILE) or FileAccess.file_exists(load("res://scripts/wallet.gd").FILE):
		quit(2)
		return
	seed(9681)
	root.unfocusable=true
	root.gui_disable_input=true
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.campaign.start_as(1)
	game.campaign.close_phone()
	for i in 20:game._process(.05)
	game.city.weather.select(game.city,game.camera,game.city.weather.CLEAR)
	game.city.set_clock(12*60.)
	for i in 5:await RenderingServer.frame_post_draw
	press(KEY_P)
	press(KEY_C)
	var photo=game.photo_mode
	if not photo.active or not photo.portrait or photo.portrait.hero.lead_id!=1:
		push_error("Unable to enter a portrait with The Finger")
		quit(1)
		return
	press(KEY_H)
	press(KEY_L)
	photo.update(game,.016)
	await record("day")
	press(KEY_E)
	if photo.portrait.look!=1:failed=true
	await record("expression")
	press(KEY_Q)
	if photo.portrait.look!=0:failed=true
	press(KEY_K)
	if not game.city.golden_hour:failed=true
	await record("sunset")
	press(KEY_N)
	if not game.city.night:failed=true
	await record("night")
	press(KEY_R)
	if not game.city.wet:failed=true
	await record("rain")
	press(KEY_P)
	if photo.active or photo.portrait or not photo.interface.visible:failed=true
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS photo controls")
	quit(int(failed))
