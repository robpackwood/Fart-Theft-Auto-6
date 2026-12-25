extends SceneTree

# Run the same external script against two release packs in one fresh test
# profile. Never read a player's save or synthesize progress outside a test.
const PRIOR:="3.8.41"
const BETA:="3.8.42"
const MARKER:="user://build64-test.txt"
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,message:String)->void:
	if ok:print("OK ",message)
	else:
		failed=true
		push_error(message)

func seed_previous()->void:
	var book=load("res://scripts/story_log.gd").new()
	var wallet=load("res://scripts/wallet.gd").new()
	if FileAccess.file_exists(book.FILE) or FileAccess.file_exists(wallet.FILE):
		quit(2)
		return
	book.avatar=2
	book.start()
	check(book.begin("forecast") and book.complete("forecast",73600),"Finished Wind Advisory")
	check(book.begin("buns"),"Started Battle of the Buns")
	book.checkpoint("buns",3)
	check(book.issue.is_empty() and book.step_for("buns")==3,"Saved the tour checkpoint")
	check(wallet.award("Prize",1160,"story-forecast",true) and wallet.install(1),"Saved a paid upgrade and inventory")
	if not failed:
		var file:=FileAccess.open(MARKER,FileAccess.WRITE)
		file.store_string(PRIOR)
		file.close()
		print("PASS previous")
	quit(int(failed))

func run()->void:
	var profile:=ProjectSettings.globalize_path("user://").simplify_path().replace("\\","/")
	var version:String=ProjectSettings.get_setting("application/config/version")
	if not "/.build-tools/test-runs/" in profile or ResourceLoader.exists("res://tests/test_driver.gd"):
		quit(2)
		return
	if "--seed-previous" in OS.get_cmdline_user_args():
		if version==PRIOR:seed_previous()
		else:quit(2)
		return
	if version!=BETA or DisplayServer.get_name()=="headless" or not FileAccess.file_exists(MARKER) or FileAccess.get_file_as_string(MARKER)!=PRIOR:
		quit(2)
		return
	root.unfocusable=true
	root.gui_disable_input=true
	seed(127)
	var game:=load("res://main.tscn").instantiate() as Node3D
	root.add_child(game)
	game.set_process(false)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	var book=game.campaign.logbook
	var menu=game.game_interface.title_screen
	for i in 4:await RenderingServer.frame_post_draw
	check(menu.play.has_focus() and menu.captions[0].text=="CONTINUE","Continue selected in the exported menu")
	check(menu.page.get_node("Edition").text.ends_with(BETA+"    BETA"),"Beta build is visible")
	check(book.started and book.issue.is_empty() and not book.loaded_backup and book.avatar==2,"Previous character and primary save")
	check(book.done.get("forecast")==1 and book.best.get("forecast")==73600,"Completed job and best time")
	check(book.active=="buns" and book.step_for("buns")==3,"Mission and step")
	check(game.wallet.balance==935 and game.wallet.levels[1]==1 and game.wallet.packets==1,"Cash, upgrade and inventory")
	menu.play.pressed.emit()
	for i in 8:await RenderingServer.frame_post_draw
	check(game.running and game.campaign.live and game.mission==3 and game.wedding.tour_active and not menu.visible,"Resumed inside the job")
	check(game.stores.wardrobe.hero.lead_id==2 and game.stores.wardrobe.shades.visible,"Heartbreaker resumes with aviators")
	check(root.get_texture().get_image().save_png("user://continued.png")==OK,"Captured the restored scene")
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS continue")
	quit(int(failed))
