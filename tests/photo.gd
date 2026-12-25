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
	var fan_start: float = g.city.boulevard.motor_angle
	check(fan_start > 0., "Wall fans turn during gameplay")
	var start := g.game_time
	var from: Vector3 = g.player.position
	press(KEY_P)
	press(KEY_L)
	g._process(.03)
	check(g.city.boulevard.motor_angle == fan_start, "Photo mode stops the wall fans")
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
		press(KEY_P)
		press(KEY_L)
		g._process(.016)
		var prior:=g.camera.global_transform
		var original:int=hero.lead_id
		press(KEY_B)
		g._process(.016)
		check(mode.pair!=null and not g.player.visible and mode.portrait==null,"B stages the pair independently of the campaign avatar")
		if mode.pair:
			var duo:=mode.pair
			check(duo.actors.size()==2 and duo.shades.visible and duo.steam[0].visible and duo.steam[5].visible,"Both rigs and title effects are present")
			for actor in duo.actors:
				check(g.camera.is_position_in_frustum(actor.face.to_global(Vector3(0,.12,.099))),"Both faces fit the photo")
			var first:=duo.actors[0]
			var basis:=first.head.rotation
			var at_lens:Vector2=first.face.finish.get_shader_parameter("attention")
			var target:=first.face.to_global(Vector3(.0,.1127,.105))
			var forward:=first.face.global_basis.z.normalized()
			var right:=first.face.global_basis.x.normalized()
			var follows:=true
			for side:float in [-1.,1.]:
				duo.aim_at_lens(target+forward*1.8+right*side)
				var gaze:Vector2=first.face.finish.get_shader_parameter("attention")
				var focus:float=first.face.finish.get_shader_parameter("convergence")
				follows=follows and gaze.x*side>.00065 and focus>.00009 and focus<=.00052
				follows=follows and first.head.rotation.distance_to(duo.poses[0])<.17
			duo.aim_at_lens(target-forward*2.)
			var behind:Vector2=first.face.finish.get_shader_parameter("attention")
			duo.aim_at_lens(g.camera.position)
			var returned:Vector2=first.face.finish.get_shader_parameter("attention")
			check(follows and behind.is_zero_approx() and returned.is_equal_approx(at_lens) and basis.is_equal_approx(first.head.rotation),"Head and eyes follow the lens in front, relax behind and restore without drift")
			var second:=duo.actors[1]
			var pose:=second.head.rotation
			duo.aim_at_lens(second.face.global_position-second.face.global_basis.z*2.)
			var relaxed:=second.head.rotation.is_equal_approx(duo.poses[1])
			duo.aim_at_lens(g.camera.position)
			check(relaxed and pose.is_equal_approx(second.head.rotation) and not pose.is_equal_approx(duo.poses[1]),"The singer relaxes and returns to her own mark behind the aviators")
			var held:Array[Transform3D]=[]
			var ages:=PackedFloat32Array()
			for mist in duo.steam:
				held.append(mist.global_transform)
				var state:Vector4=mist.material_override.get_shader_parameter("state")
				ages.append(state.x)
			var prior_eye:=g.camera.position
			duo.update(g,Vector2.ZERO,.85,.0,.0,.24)
			var fixed:=g.camera.position.distance_to(prior_eye)>.12
			for i in duo.steam.size():
				var mist:MeshInstance3D=duo.steam[i]
				var state:Vector4=mist.material_override.get_shader_parameter("state")
				fixed=fixed and mist.mesh is BoxMesh and held[i].is_equal_approx(mist.global_transform)
				fixed=fixed and is_equal_approx(state.x,ages[i]) and state.y>.0
			check(fixed and ages[0]<ages[1] and ages[1]<ages[2],"Orbit keeps six frozen smoke volumes attached to the two marks")
			press(KEY_E)
			check(duo.look==1 and duo.shades.visible and duo.steam[0].visible and not duo.steam[5].visible,"First accusation changes the plume and keeps her aviators")
			var sideways:Vector2=first.face.finish.get_shader_parameter("attention")
			duo.aim_at_lens(target+forward*1.3)
			check(first.face.finish.get_shader_parameter("attention")==sideways and sideways.x<.0,"The accusation keeps its sideways glance")
			button(JOY_BUTTON_DPAD_RIGHT)
			check(duo.look==2 and duo.shades.visible and not duo.steam[0].visible and duo.steam[5].visible,"Reverse the accusation")
			var before_gas:=g.fart_cooldown
			press(KEY_F)
			check(not duo.steam[5].visible,"F hides the puff")
			button(JOY_BUTTON_BACK)
			check(duo.steam[5].visible and g.fart_cooldown==before_gas,"Controller effect leaves the city untouched")
			mode.taking=true
			press(KEY_B)
			button(JOY_BUTTON_Y)
			press(KEY_E)
			check(mode.pair==duo and mode.pair.look==2,"A capture holds both models")
			mode.taking=false
			button(JOY_BUTTON_LEFT_STICK)
			check(mode.pair==null and g.player.visible and g.camera.global_transform.is_equal_approx(prior),"L3 restores the city framing")
			button(JOY_BUTTON_LEFT_STICK)
			button(JOY_BUTTON_Y)
			check(not mode.pair and mode.portrait!=null and g.player.visible,"Switch straight from duo to single")
			press(KEY_B)
			check(mode.pair and not mode.portrait,"Switch straight back from single to duo")
		press(KEY_P)
		check(g.player.visible and not mode.active and not mode.pair and hero.lead_id==original and g.player.position==from and g.game_time==start,"Direct exit restores play and leaves the original player in place")
		press(KEY_E)
		button(JOY_BUTTON_DPAD_DOWN)
		button(JOY_BUTTON_Y)
		check(mode.active and not mode.portrait and g.current_car==car and mode.toast.text.contains("Step out"),"Triangle stays in the car during a street photo")
		press(KEY_B)
		check(not mode.pair,"No photographic stand-ins while seated")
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
