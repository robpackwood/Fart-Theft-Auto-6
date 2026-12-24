extends Node

# Battle of the Buns runs on the same checkpoint, dialogue and music systems
# as the side story, but has its own stage rules, scenery, record and cast.
const SAVE := "user://battle-of-the-buns.cfg"
const TITLES := ["Mic check", "Get the fart started", "Pass the gas", "Park & toot", "Name that toot", "Pop goes the bean"]
const FACES := preload("res://assets/dash-cast.png")
const NAMES := ["LEN", "FLO", "YOU", "YOU"]
const LEN := 0
const FLO := 1
const YOU := 2
const STRAIN := 3
const RIFFS := ["FFH", "HFFHF"]
const MIC := Vector3(0, 0, -0.5)
# Flank the microphone without standing inside a speaker or in the
# camera's reverse angle. Both pairs have a clear path away from the mic.
const FANS := [
	Vector3(-3.58, 0, -0.58), Vector3(-1.93, 0, -1.38),
	Vector3(1.93, 0, -1.38), Vector3(3.58, 0, -0.58)
]
const GATES := [Vector3(0, 0, -23), Vector3(0, 0, -46), Vector3(0, 0, -69)]
const PARK := Vector3(0, 0, -87)
const FINAL := Vector3(0, 0, -95)
var story: Node
var game: Node3D
var show_art: Node3D
var audio := preload("res://scripts/air_audio.gd").new()
var completed := [false, false, false]
var checkpoint := 0
var pulse := 0.0
var missed := -1
var inflate: Tween

func setup(controller: Node) -> void:
	story = controller
	game = story.game
	add_child(audio)
	var saved := ConfigFile.new()
	if saved.load(SAVE) == OK:
		var stage: Variant = saved.get_value("story", "step", 0)
		if stage is int and stage > 0 and stage < TITLES.size():
			checkpoint = stage

func build() -> void:
	if show_art:
		show_art.show()
		show_art.stage.show()
		return
	show_art = preload("res://scripts/air_stage.gd").new()
	add_child(show_art)
	show_art.build(game)
	for i in GATES.size():
		show_art.gates[i].position = GATES[i]

# The gate run starts at a busy intersection. On retry, find a clear
# launch with the same approach to gate one. Leave live traffic intact.
func _grid() -> Vector3:
	var start := Vector3(2.55,0.,5.)
	var car:Node3D=story.wedding_car
	var slots: Array[Vector3] = [start]
	for z:float in [-4.5,-7.5,-10.,-12.,11.,16.]:
		for x:float in [1.84,2.58]:
			slots.append(Vector3(x,0.,z))
	for meters:float in [9.,4.,0.]:
		for at in slots:
			if not game.city.car_fits(at,0.,game.vehicle_obstacles,car,at,game.people):continue
			if meters>0. and not game.city.car_fits(at+Vector3.FORWARD*meters,0.,game.vehicle_obstacles,car,at):continue
			return at
	return start

func restart_at(beat: int) -> Vector3:
	match beat:
		2: return _grid()
		3: return GATES[-1]
		_: return PARK

func start(beat: int) -> void:
	game.island_traffic.show_detour()
	checkpoint = beat
	pulse = 0.0
	story.burst = 0.0
	if inflate and inflate.is_valid():
		inflate.kill()
	show_art.stage.position = MIC if beat < 2 else FINAL
	show_art.balloon.visible = beat >= 2
	show_art.balloon.scale = Vector3.ONE * 0.37
	show_art.stereo.visible = beat < 5
	show_art.reset_coffee(beat)
	for arch in show_art.gates:
		arch.visible = beat == 2
	if beat >= 3 and not game.city.golden_hour and not game.city.night:
		game.city.toggle_golden_hour()
	match beat:
		0:
			audio.intro()
			story._say(LEN, "We’re live! Best fart wins a record deal.")
			story._say(YOU, "Want a sample?")
			story._say(FLO, "Just the audio, sweetheart. Put the jar away.")
		1:
			story._say(FLO, "You’re in! Take the blue car. You just blew the doors off the other one.")
			story._say(LEN, "Did you hear that little whistle at the end?")
			story._say(STRAIN, "That was my belt begging for its life.")
		2:
			completed.fill(false)
			missed = -1
			story._say(LEN, "Fart through all three gates! Easy on the first one. My coffee’s on the roof.")
			story._say(FLO, "You left a full cup on a car that runs on farts?")
			story._say(LEN, "It’s fine. I’ve got a lid on it.")
		3:
			story._say(FLO, "Park by the stage! Len, did you save any coffee?")
			story._say(LEN, "Half a teaspoon. It’s in the lid.")
		4:
			story.riff = 0
			story.mistakes = 0
			story._replay_phrase()
			story._say(LEN, "Copy our jingle. The horn does the high notes. You’re on the low end.")
			story._say(FLO, "Your sheet music’s on the roll. Tear along the dotted line.")
		5:
			story._say(LEN, "One last job! Get out and fart into the mic to inflate our mascot, Barry the Bean.")
			story._say(STRAIN, "What happened to the pump?")
			story._say(FLO, "You beat it in the semifinals.")

func _closest_gate(at: Vector3) -> int:
	var closest := -1
	for i in GATES.size():
		if not completed[i] and (closest < 0 or at.distance_squared_to(GATES[i]) < at.distance_squared_to(GATES[closest])):
			closest = i
	return closest

func _award(i: int) -> void:
	completed[i] = true
	show_art.gates[i].hide()
	story.progress += 1
	game.score += 350
	audio.ding(story.progress)
	story.ui.pop(["FIRST RIP!", "DOUBLE RIP!", "HAT TRICK!"][story.progress - 1])
	story.props.celebrate(GATES[i])
	pulse = 1.0
	if story.progress == 3:
		story._next(750, false)

func _drive(start_pos: Vector3) -> void:
	var at: Vector3 = story.wedding_car.position
	for i in GATES.size():
		if completed[i]:
			continue
		var closest := at
		if start_pos.is_finite() and not start_pos.is_equal_approx(at):
			closest = Geometry3D.get_closest_point_to_segment(GATES[i], start_pos, at)
		if closest.distance_to(GATES[i]) > 4.5:
			continue
		if story.burst > 0.0:
			_award(i)
			return
		if missed != i:
			missed = i
			story._react_once("miss", FLO, "That one needs a fart. Reverse is fine, love. You’re facing the right way.")

func toot(noise: String) -> void:
	pulse = 1.0
	var at: Vector3 = game.player.position
	if game.current_car == story.wedding_car:
		if story._speed() > 2.0:
			story.burst = 0.84
			game.camera_shake = 0.07
			noise = "FART BOOST!"
			var back: Vector3 = story.wedding_car.global_basis.z
			story.props.gas_burst(at + back * 2.3, back)
		if game.mission == 2:
			var nearest := _closest_gate(at)
			if nearest >= 0 and at.distance_to(GATES[nearest]) <= 4.5:
				story.farts += 1
				_award(nearest)
				guide()
				return
	elif not game.current_car:
		if game.mission == 0 and at.distance_to(MIC) <= 2.75:
			story._fart_beat("ON AIR!")
			story.props.gas_burst(MIC, Vector3.UP)
			story._next(500)
			for i in 4:
				var fan: Node3D = game.people[i]
				game.expose(fan, MIC)
				fan.set_meta("flee_direction", Vector3.RIGHT * signf(fan.position.x))
			return
		if game.mission == 5 and at.distance_to(FINAL) <= 3.0:
			if story.progress == 3 and game.jump_time > 0.0:
				story._fart_beat("KA-POOT!")
				_finish()
				return
			if story.progress < 3:
				_pump()
				return
			story._react_once("jump", FLO, "He’s full! Fart jump, quick! Barry’s starting to untie himself!")
		elif game.mission == 0:
			story._react_once("far", FLO, "Closer, sweetheart. The mic didn’t hear it. The man at the bus stop did.")
	story._fart_beat(noise)

func _pump() -> void:
	story.progress += 1
	audio.pump(story.progress)
	story._fart_beat(["PFFT!", "FWOOOMP!", "FULL BEAN!"][story.progress - 1])
	story.props.gas_burst(FINAL, Vector3.UP)
	if inflate and inflate.is_valid():
		inflate.kill()
	inflate = show_art.balloon.create_tween()
	inflate.tween_property(show_art.balloon, "scale", Vector3.ONE * (0.37 + 0.21 * story.progress), 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if story.progress == 1:
		story._react_once("round", FLO, "He’s got your cheeks! Keep farting!")
	elif story.progress == 3:
		story._react_once("full", LEN, "He’s full! One fart jump and it’s bean confetti!")
		# Never leave the pump instruction visible after the third puff.
		story.call_left = 0.0
	guide()

func tick(delta: float, drive_start: Vector3) -> void:
	pulse = maxf(0.0, pulse - delta * 1.6)
	show_art.tick(game.game_time, pulse)
	var driving: bool = game.current_car == story.wedding_car
	match game.mission:
		1:
			if driving:
				story._next(350, false)
		2:
			if driving:
				_drive(drive_start)
		3:
			if story._parked(PARK):
				# A quick stop used to cut the coffee gag in half. Give Len
				# his reply before the first note even on a perfect approach.
				var reply_due: bool = not story.calls.is_empty()
				var heard_question: bool = story.calls.size() == 1
				story._next(500)
				story.listen += story.call_left
				if reply_due:
					var answer := "Half a teaspoon. It’s in the lid." if heard_question else "I saved half a teaspoon of coffee. It’s in the lid."
					story.calls.push_front([LEN, answer, false])
					story.listen += 2.3
		4:
			story.play_phrase(delta)
	guide()

func guide() -> void:
	var beat: int = game.mission
	var car: Node3D = game.current_car
	var pad: bool = game.using_pad
	var fart := "R1" if pad else "F"
	var door := "Triangle" if pad else "E"
	var jump := "Cross" if pad else "Space"
	var horn := "L3" if pad else "H"
	var ring := true
	if beat in [0, 5]:
		story.target = MIC if beat == 0 else FINAL
		if car:
			story.note = "Get out and walk to the mic  [%s]" % door
		elif beat == 0:
			story.note = "Walk to the mic and fart  [%s]" % fart
		elif story.progress < 3:
			story.note = "Fart at the mic  [%s]   Inflate Barry  %d/3" % [fart,story.progress]
		else:
			story.note = "Fart jump at the mic to pop him  [%s]" % jump
	elif car != story.wedding_car:
		story.target = story.wedding_car.position
		story.note = "Get in the blue car  [%s]" % door if not car else "Stop and get out  [%s]" % door
	elif beat == 2:
		ring = false
		story.target = GATES[_closest_gate(car.position)]
		story.note = "Fart through each gate  [%s]      %d/3" % [fart, story.progress]
	elif beat == 3 or not story.duet_ready():
		story.target = PARK
		story.note = "Stop in the ring   Brake  [%s]" % jump
	else:
		story.target = PARK
		story.note = ("Listen…" if story.listen > 0.0 else "Copy it!") + "   Horn [%s]   Fart [%s]" % [horn, fart]
	story.props.halo.visible = ring
	if ring:
		story.props.halo.position = story.target
		story.props.halo.scale = Vector3.ONE * (1.12 if story.target == story.wedding_car.position else 1.55)
	story.guide_to_target()

func _finish() -> void:
	game.campaign.finish("buns")
	audio.pop()
	var center: Vector3 = show_art.balloon.global_position + Vector3.UP * 1.5
	show_art.balloon.hide()
	for i in 6:
		var direction := Vector3.BACK.rotated(Vector3.UP, i * TAU / 6)
		story.props.celebrate(center + direction * 1.4)
		story.props.gas_burst(center + direction * 0.6, direction * 1.75)
	game.camera_shake = 0.19
	game.mission = 10
	game.score += 2500
	game.wallet.award("Battle champion",750)
	story.clear_guest()
	story.active = false
	story.banked = game.score
	story.checkpoint = 0
	checkpoint = 0
	story._save()
	story.target = Vector3.INF
	story.props.halo.hide()
	if game.destination_map.destination_name == game.destination_map.ACTIVE_MISSION:
		game.destination_map._set_pin("", Vector3.INF)
	game.radio.debut_pending = true
	game.radio.spot_timer = 0.0
	story.calls.clear()
	story.call_left = 0.0
	story.ui.finish()
	story.ending = "GOLDEN BUNS"
	story._say(LEN, "You won! Your first record is going straight to number one!")
	story._say(STRAIN, "Can we stop at a bathroom? I think I’ve got a number two.")
	story._say(FLO, "A double release! Call the label.")
