extends SceneTree
class Driver extends "res://tests/test_driver.gd":
	var orbit := false
	func axis(id: JoyAxis) -> float:
		return 1. if orbit and id in [JOY_AXIS_RIGHT_X,JOY_AXIS_TRIGGER_RIGHT] else 0.

var g := Driver.new()
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if ok:
		print("OK ",detail)
	else:
		failed += 1
		push_error(detail)

func button(index: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = index
	g._input(event)
	g._unhandled_input(event)

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	g._input(event)
	g._unhandled_input(event)

func run() -> void:
	if not Driver.isolated_profile():
		g.free()
		quit(1)
		return
	seed(798)
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	for i in 12:g._process(1./60.)
	var mode := g.photo_mode
	var car := g.cars[0]
	var spot: Vector3 = car.position
	var hero: Node3D = g.player.get_meta("cartoon_hero")
	var face: Node3D = hero.face
	var start := g.game_time
	var from: Vector3 = g.player.position
	press(KEY_P)
	press(KEY_L)
	g._process(.03)
	var view := g.camera.global_transform
	var lens := g.camera.fov
	check(mode.active and mode.lens==2 and not mode.interface.visible,"Normal photo lens works on foot")
	press(KEY_C)
	g._process(.02)
	check(mode.portrait!=null and not g.current_car and g.camera.position.distance_to(face.global_position)<1.3,"Portrait finds the player without entering a car")
	if mode.portrait != null:
		check(g.camera.is_position_in_frustum(face.to_global(Vector3(0,.12,.1))),"Portrait frames the eyes")
		button(JOY_BUTTON_RIGHT_STICK)
		check(not mode.toast.visible and not mode.framing_guide.visible,"R3 hides both framing and buttons")
		press(KEY_H)
		check(mode.toast.visible and mode.framing_guide.visible,"H restores both overlays")
		button(JOY_BUTTON_LEFT_SHOULDER)
		for i in 20:g._process(.05)
		check(g.city.wet and g.art.applied_clothing_wetness>.15,"L1 starts rain and wets clothing in a frozen city")
		button(JOY_BUTTON_LEFT_SHOULDER)
		button(JOY_BUTTON_RIGHT_SHOULDER)
		check(g.city.golden_hour and not g.city.night,"R1 selects sunset")
		button(JOY_BUTTON_RIGHT_SHOULDER)
		check(g.city.night,"R1 selects night")
		button(JOY_BUTTON_RIGHT_SHOULDER)
		check(not g.city.golden_hour and not g.city.night and not g.city.wet,"Return to clear daylight")
		var before := g.camera.global_position
		var range_before: float = mode.portrait.radius
		g.orbit = true
		for i in 21:g._process(1./60.)
		g.orbit = false
		check(before.distance_to(g.camera.global_position)>.25 and mode.portrait.radius<range_before-.1,"Right stick orbits and trigger zooms")
		button(JOY_BUTTON_X)
		check(g.camera.fov==20.,"Square switches portrait lenses")
		press(KEY_E)
		button(JOY_BUTTON_DPAD_RIGHT)
		g._process(.03)
		check(face.finish.get_shader_parameter("effort").w==1. and mode.toast.text.contains("Hold it in"),"Keyboard and controller share expression selection")
		button(JOY_BUTTON_DPAD_LEFT)
		press(KEY_Q)
		press(KEY_Q)
		check(face.expression.x==1. and is_equal_approx(face.finish.get_shader_parameter("pose_time"),.79),"Expressions wrap backwards to a held reaction")
		check(g.player.position==from and car.position==spot and g.game_time==start,"The street remains at the original instant")
		mode.taking = true
		press(KEY_C)
		press(KEY_P)
		button(JOY_BUTTON_DPAD_RIGHT)
		check(mode.portrait!=null and face.expression.x==1.,"A capture in progress ignores pose and mode switches")
		mode.taking = false
		button(JOY_BUTTON_Y)
		g._process(.03)
		check(mode.portrait==null and mode.active and g.camera.fov==lens and g.camera.global_transform.is_equal_approx(view),"Return to the exact city framing")
		check(face.expression.x==0. and face.finish.get_shader_parameter("pose_time")==-1. and face.finish.get_shader_parameter("effort")==hero.mood,"Restore the character's own expression")
		button(JOY_BUTTON_Y)
		button(JOY_BUTTON_DPAD_LEFT)
		button(JOY_BUTTON_B)
		check(not mode.active and not mode.portrait and mode.interface.visible and face.expression.x==0. and g.view_lens.get_shader_parameter("aperture")==0.,"Direct exit clears portrait focus")
		press(KEY_E)
		button(JOY_BUTTON_DPAD_DOWN)
		button(JOY_BUTTON_Y)
		check(mode.active and not mode.portrait and g.current_car==car and mode.toast.text.contains("Step out"),"Triangle stays in the car during a street photo")
		var initial_weather: int = g.city.weather.phase
		button(JOY_BUTTON_DPAD_UP)
		check(mode.active and g.city.weather.phase != initial_weather, "D-pad Up changes the photo forecast without leaving the camera")
		button(JOY_BUTTON_DPAD_DOWN)
		check(not mode.active, "D-pad Down returns to the driver")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.35).timeout
	if not failed:print("PASS photo")
	quit(failed)
