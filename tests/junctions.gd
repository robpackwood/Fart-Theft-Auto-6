extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
var failures := 0
var rendered := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("OK ",message)
	else:
		push_error(message)
		failures += 1

func alignment(signals: Node3D) -> bool:
	for axis in 2:
		var batch: MultiMesh = signals.fixtures[axis]
		if batch.instance_count != signals.junctions.size() or not batch.use_colors:
			return false
		var arrays := batch.mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for tile in signals.junctions:
			var slot: int = signals.junctions[tile]
			var post: Node3D = signals.walk_signs[tile][axis].get_parent().get_parent()
			var pose := post.transform
			if rendered and not pose.is_equal_approx(batch.get_instance_transform(slot)):
				return false
			var forward := Vector3.RIGHT if axis == 0 else Vector3.BACK
			var lenses := 0
			for i in tags.size():
				var row := roundi(tags[i].x)
				if row < 1 or row > 3:
					continue
				var facing := forward.dot(pose.basis * normals[i])
				if absf(facing) < 0.99:
					return false
				lenses |= 1 << (row-1 + (3 if facing < 0.0 else 0))
			if lenses != 63:
				return false
	return true

func sequence(city: Node3D) -> void:
	var signals: Node3D = city.signals
	var lamps := true
	var traffic := true
	var crossing := true
	var reflected := true
	var states := 0
	# Include both sides of the phase boundaries and the clock wrap.
	for tick in range(0,322):
		signals.time = tick*0.05+0.0001
		signals.update(city,0.0)
		for tile: Vector2i in signals.junctions:
			var center: Vector3 = Vector3(tile.x,0,tile.y)*city.BLOCK
			var slot: int = signals.junctions[tile]
			for axis in 2:
				var t := fposmod(tick*0.05+0.0001+tile.x*3+tile.y*5+axis*8,16.0)
				var active := 0 if t < 6.5 else 1 if t < 7.4 else 2
				var phase: int = signals.previous_state[axis][slot]
				states |= 1 << phase
				lamps = lamps and phase == active
				if rendered:
					lamps = lamps and roundi(signals.fixtures[axis].get_instance_custom_data(slot).r) == active
					var shade: Color = signals.pools.multimesh.get_instance_custom_data(slot*2+axis)
					# OpenGL reads the custom buffer back at half precision.
					var tint: Color = signals.COLORS[active]
					reflected = reflected and absf(shade.a-(2.53+0.24*active)) < .003
					reflected = reflected and absf(shade.r-tint.r)+absf(shade.g-tint.g)+absf(shade.b-tint.b)<.003
				var direction := Vector3.RIGHT if axis == 0 else Vector3.BACK
				var stopped: bool = signals.stop_at_red(center-direction*6.0,center)
				var reverse: bool = signals.stop_at_red(center+direction*6.0,center)
				traffic = traffic and stopped == (active != 0) and reverse == stopped
				var wait: bool = signals.pedestrian_waits(center-direction*4.6,direction*0.2)
				var walk: bool = signals.walk_signs[tile][axis].text == "WALK"
				var countdown: Label3D = signals.countdowns[tile][axis]
				crossing = crossing and wait == stopped and walk != wait and countdown.visible == (active < 2)
				if active == 1:
					crossing = crossing and countdown.text.begins_with("CLEAR")
	check(lamps and states == 7, "All three signal colours follow the cycle across 25 junctions")
	check(traffic, "Traffic from both directions obeys its visible signal")
	check(crossing, "Walk signs, curb clearance and timers agree with traffic")
	if rendered:
		check(reflected, "Wet road light matches the active lens")
	var wet: bool = city.wet
	var night: bool = city.night
	city.toggle_rain(city.get_viewport().get_camera_3d())
	city.change_time()
	check(signals.pools.visible != wet and signals.housing.get_shader_parameter("night") != night, "Rain and sunset update the entire signal network")

func run() -> void:
	# Dummy returns identity and black for every MultiMesh buffer. Test
	# actual GPU buffers as well with Test-GasCity.ps1 -CheckJunctions.
	var profile := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(profile + "/"):
		quit(1)
		return
	if rendered and "--check-junctions" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game := Driver.new()
	root.add_child(game)
	game.set_process(false)
	var city := game.city
	if rendered:
		await RenderingServer.frame_post_draw
	check(alignment(city.signals),"All six lenses on each head face the correct lanes")
	sequence(city)
	var hardware := city.get_node("FixedStreetDetails")
	var painted := 0
	var custom_paint := 0
	var hardware_count := 0
	for item: MultiMeshInstance3D in hardware.get_children():
		if item.multimesh.use_custom_data:
			painted += item.multimesh.instance_count
			if item.material_override == city.fittings.enamel and item.multimesh.use_colors:
				hardware_count += item.multimesh.instance_count
			elif item.material_override.get_shader_parameter("pigment_per_instance"):
				custom_paint += item.multimesh.instance_count
	check(custom_paint > 3000 and hardware_count > 500 and custom_paint + hardware_count == painted, "Merged street trim carries a finish for every piece")
	if rendered:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	game.sound.suspend()
	game.queue_free()
	await process_frame
	await create_timer(.25).timeout
	if not failures:
		print("PASS junctions")
	quit(failures)
