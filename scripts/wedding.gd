extends Node

# Campaign progress deliberately lives outside the sandbox save. A checkpoint
# stores the beat, not a snapshot of NPCs or traffic that might block the road.
const SAVE := "user://till-death-do-us-fart.cfg"
const TITLES := [
	"Speak now or fart", "Just farted", "Grand theft gas", "Groom for one more",
	"Name that toot", "Rear-view cameras", "Tier gas", "Who cut the cheese?",
	"Fast & flatulent", "In sickness & in smell"
]
const AISLE := Vector3(0, 0, -0.5)
const PICKUP := Vector3(46, 0, -23)
const PARTY := Vector3(0, 0, -23)
const CAMERAS := [Vector3(57.5, 0, -25.4), Vector3(66.6, 0, -14), Vector3(71.4, 0, -30)]
const LANDINGS := [Vector3(0, 0, -31), Vector3(0, 0, -40), Vector3(-8, 0, -46)]
const COURSE := [Vector3(0, 0, -46), Vector3(0, 0, -69), Vector3(-23, 0, -69), Vector3(-46, 0, -69), Vector3(-69, 0, -69)]
const RIFFS := ["HFH", "FFHHF"]
const JULES := 0
const MOM := 1
const BRO := 2
const DEV := 3

var game: Node3D
var props := preload("res://scripts/wedding_props.gd").new()
var tour := preload("res://scripts/on_air.gd").new()
var tour_active := false
var active := false
var checkpoint := 0
var banked := 0
var ending := ""
var farts := 0
var target := Vector3.INF
var note := ""
var calls: Array = []
var call_left := 0.0
var beats_heard: Dictionary = {}
var retries := 0
var burst := 0.0
var getaway_started := false
var exhaust := preload("res://scripts/boost_trail.gd").new()
var steer := 0.0
var progress := 0
var camera_live := [true, true, true]
var riff := 0
var listen := 0.0
var played := -1
var mistakes := 0
var stability := 100.0
var tiers := 3
var flight := 0.0
var attempts := 0
var clock := 0.0
var bonus_time := 0
var race_started := false
var wedding_car: Node3D
var ui: Control

func setup(host: Node3D) -> void:
	game = host
	wedding_car = game.cars[0]
	wedding_car.add_child(exhaust)
	add_child(props)
	props.build(game, COURSE)
	ui = preload("res://scripts/wedding_ui.gd").new()
	game.game_interface.gameplay.add_child(ui)
	game.game_interface.gameplay.move_child(ui, game.destination_map.get_index())
	ui.build(game)
	add_child(tour)
	tour.setup(self)
	_load_run(SAVE, TITLES.size())

func _load_run(path: String, stage_count: int) -> void:
	checkpoint = 0
	banked = 0
	farts = 0
	var saved := ConfigFile.new()
	if saved.load(path) == OK:
		var beat: Variant = saved.get_value("story", "step", 0)
		if beat is int and beat > 0 and beat < stage_count:
			checkpoint = beat
			var count: Variant = saved.get_value("story", "farts", 0)
			if count is int:
				farts = clampi(count, 0, 999999)
			var points: Variant = saved.get_value("story", "points", 0)
			if points is int:
				banked = clampi(points, 0, 999999999)

func _save() -> void:
	var saved := ConfigFile.new()
	saved.set_value("story", "step", checkpoint)
	saved.set_value("story", "points", banked)
	saved.set_value("story", "farts", farts)
	if saved.save(tour.SAVE if tour_active else SAVE) != OK:
		game.message("Couldn't write the checkpoint. This run is still playable.", 4.0)

func begin_tour() -> void:
	tour_active = true
	_load_run(tour.SAVE, tour.TITLES.size())
	if game.campaign.live and game.campaign.logbook.active=="buns":
		checkpoint=game.campaign.logbook.step_for("buns")
		tour.checkpoint=checkpoint
	tour.build()
	begin(checkpoint > 0)

func stage_title() -> String:
	return (tour.TITLES if tour_active else TITLES)[game.mission]

func song_parts() -> Array:
	return tour.RIFFS if tour_active else RIFFS

func duet_ready() -> bool:
	return _parked(tour.PARK if tour_active else PICKUP, 5.5)

func begin(resume: bool) -> void:
	ending=""
	active = true
	if not resume:
		checkpoint = 0
		banked = 0
		farts = 0
		retries = 0
		_save()
	restore()

func seat_guest()->void:
	if game.mission < 1:return
	wedding_car.get_node("Cockpit").story_rider(13 if tour_active else 1, Color("985545" if tour_active else "5b637f"), 0)
	game.passenger = true

func clear_guest()->void:
	wedding_car.set_meta("occupied", false)
	game.passenger = false
	game.cabin = 0.

func retire()->void:
	clear_guest()
	active=false
	ending=""
	if tour_active and tour.show_art:
		tour.show_art.stereo.hide()
		tour.show_art.hide()
	tour_active=false
	calls.clear()
	call_left=0.
	game.sound.voices.dialogue.stop()
	target=Vector3.INF
	burst=0.
	exhaust.drive(.0)
	props.reset_motion()
	props.mic_live(false)
	for item in props.gates+props.lenses+[props.arch,props.halo,props.cake,props.bouquet,props.ribbons,props.groom]:item.hide()
	ui.pointer.hide()
	ui.last_stage=-1
	ui.finish()

func restore(reason := "") -> void:
	game.nitrous.cut()
	game.rollovers.reset(wedding_car)
	game.pursuit.reset(game)
	game.mission = checkpoint
	game.score = banked
	if game.current_car:
		game._hide_headlights(game.current_car)
		game.current_car.set_meta("speed", 0.0)
	game.current_car = null
	game.fragile_air.cancel(game, "")
	if game.air_miles.fare_car:
		game.air_miles.fail(game, "Ride ended.")
	game.city.transit.reset()
	game.heat = 0.0
	game.patrol_event = false
	game.arrest_timer = 0.0
	game.police.position = game.POLICE_START
	game.police.hide()
	game.route_timer = 0.0
	game.cabin = 0.0
	game.windows_open = false
	game.fart_cooldown = 0.0
	game.combo = 0
	game.combo_time = 0
	game.player.visible = true
	game.player.rotation = Vector3.ZERO
	game.player.position = game.START
	game.reset_jump()
	game.debris.clear()
	props.reset_motion()
	wedding_car.position = Vector3(2.55, 0, 5)
	wedding_car.rotation = Vector3.ZERO
	wedding_car.set_meta("speed", 0.0)
	clear_guest()
	burst = 0.0
	exhaust.drive(0.0)
	steer = 0.0
	if checkpoint >= 2:
		match checkpoint:
			3: wedding_car.position = Vector3(0, 0, -23)
			4, 5: wedding_car.position = PICKUP
			6: wedding_car.position = Vector3(69, 0, -23)
			7, 8: wedding_car.position = PARTY
			9: wedding_car.position = COURSE[-1]
		if checkpoint in [3, 4, 5]:
			wedding_car.rotation.y = -PI / 2
		if checkpoint in [6, 9]:
			wedding_car.rotation.y = PI / 2
		if tour_active:
			wedding_car.rotation = Vector3.ZERO
			wedding_car.position = tour.restart_at(checkpoint)
		wedding_car.set_meta("occupied", false)
		game.current_car = wedding_car
		seat_guest()
		game.player.visible = false
		game.player.position = wedding_car.position
	elif checkpoint == 0:
		for i in 4:
			var guest: Node3D = game.people[i]
			game.panic.reset(guest)
			game.injuries.reset(guest)
			game.npc_ids.erase(i)
			guest.set_meta("flee", 0.0)
			if tour_active:
				guest.position = tour.FANS[i]
				guest.rotation.y = atan2(guest.position.x, guest.position.z - tour.MIC.z)
			else:
				guest.position = Vector3([-2.35, -1.1, 1.1, 2.35][i], 0, -1.7 if i % 2 else -2.7)
	game.clear_clouds()
	game.message_time = 0.0
	game.banner.hide()
	game.destination_map._set_pin("", Vector3.INF)
	game.update_camera(1.0)
	_start_beat()
	game._refresh_handoff_sign()
	if not reason.is_empty():
		retries += 1
		game.message(reason, 2.8)
		if reason.begins_with("SUNK"):
			calls.clear()
			_say(tour.FLO if tour_active else JULES, "We stayed afloat for six seconds. Then you stopped farting.")
		elif tour_active:
			calls.clear()
			_say(tour.FLO, "They asked you to blow into the tube. Next time, use your mouth.")
		elif reason.begins_with("Caught"):
			calls.clear()
			_say(MOM, "He wants you to blow into a little tube. For once, use your mouth." if retries % 2 else "They've got your fingerprints, your mugshot and, thanks to you, a stool sample.")
			_say(JULES, "Floor it! I'll tell him that was the exhaust.", true)

func _next(points: int, celebrate := true) -> void:
	if celebrate:
		props.celebrate(game.player.position)
	game.sound.cue(true)
	game.score += points
	game.wallet.stage(tour_active,game.mission,points)
	game.mission += 1
	banked = game.score
	checkpoint = game.mission
	game.campaign.checkpoint("buns" if tour_active else "wedding",checkpoint)
	_save()
	_start_beat(tour_active)

func _start_beat(finish_sentence := false) -> void:
	var beat: int = game.mission
	progress = 0
	game.gas = 100.0
	game.cabin = 0.0
	game.heat = 0.0
	game.arrest_timer = 0.0
	game.delivery_marker.hide()
	game.banner.hide()
	game.message_time = 0
	props.arch.visible = not tour_active and beat <= 1
	props.mic_live(not tour_active and beat == 0)
	props.ribbons.visible = not tour_active
	props.groom.visible = not tour_active and beat in [3, 4]
	props.cake.visible = not tour_active and beat == 6
	props.bouquet.hide()
	props.halo.hide()
	for gate in props.gates:
		gate.hide()
	for lens in props.lenses:
		lens.hide()
	# Skip stale instructions on a fast playthrough, but let the line
	# on air finish with its portrait. Retries still cut to the new cue.
	calls.clear()
	beats_heard.clear()
	if not finish_sentence or call_left <= 0.0:
		call_left = 0.0
		game.sound.voices.dialogue.stop()
		ui.clear_call()
	if tour_active:
		tour.start(beat)
		tour.guide()
		game.update_hud()
		return
	match beat:
		0:
			_say(JULES, "I wanted a quiet wedding. Mom put it on TV! Bro, fart into the mic so I can escape.")
			_say(BRO, "I’ve had three bowls of chili. You want the short one or the director’s cut?")
			_say(JULES, "Short. We’re still paying for the church windows.", true)
		1:
			_say(JULES, "Grandma’s wig just landed in the punch! Get in the blue car!", true)
			_say(BRO, "Should I fish it out?")
			_say(JULES, "Too late. Uncle Ray’s combing it with a fork.")
		2:
			getaway_started = false
			game.route_timer = 0.0
			_say(MOM, "A cop just clocked your fart at 94 miles an hour!")
			_say(BRO, "But I was standing still!", true)
			_say(MOM, "I know! He’s chasing it on foot!", true)
		3:
			_say(JULES, "Quick head count. Bride, brother, six tins of beans… WHERE’S MY GROOM?", true)
			_say(DEV, "I’m down the street. I can still taste the first one.")
			_say(BRO, "Smoked paprika?", true)
			_say(DEV, "And a hint of regret.")
		4:
			riff = 0
			mistakes = 0
			_replay_phrase()
			_say(DEV, "Prove it’s you. Play our secret knock. I’ll honk and fart, you copy.", true)
		5:
			camera_live = [true, true, true]
			for i in CAMERAS.size():
				props.lenses[i].position = CAMERAS[i]
				props.lenses[i].rotation.y = PI if i == 1 else 0.0
				props.lenses[i].show()
			_say(JULES, "Mom sent three TV cameras! Hop out and fog the lenses. Use your good cheek.")
			_say(BRO, "They’re both good. Left does bass. Right does jazz.")
		6:
			tiers = 3
			stability = 100.0
			for tier in props.cake.get_children():
				tier.show()
			if not game.city.golden_hour and not game.city.night:
				game.city.toggle_golden_hour()
			_say(MOM, "I saved the cake! It’s on the roof. Drive it to the party. Easy on the gas. Both kinds.")
			_say(DEV, "It’s a soufflé. If it falls, stop and fart. All it needs is hot air.", true)
		7:
			flight = 0.0
			attempts = 0
			_say(JULES, "That fart blew my bouquet apart! Quick, catch all three bunches!", true)
			_say(BRO, "You said to cut the cheese.", true)
			_say(JULES, "I handed you a knife and pointed at the cheese.")
		8:
			if not game.city.night:
				game.city.change_time()
			race_started = false
			clock = 24.0 + bonus_time
			for gate in props.gates:
				gate.show()
			_say(DEV, "Fartin’ Martin can marry us at his garage! Boost through the gates before he closes.",true)
			_say(MOM, "Sweetheart, your mic’s still on. You just interrupted the weather.")
			_say(BRO, "I am the weather.")
		9:
			if not game.city.night:
				game.city.change_time()
			game.patrol_event = true
			game.heat = 2.8
			game.route_timer = 0.0
			_say(MOM, "The cops are back! They followed your skid marks.")
			_say(BRO, "I barely touched the brakes.",true)
			_say(MOM, "Who said anything about tires?",true)
			_say(JULES, "Park at Martin’s. Honk to mute the mic, or fart the wedding march live on air.")
	_update_objective()
	game.update_hud()

func _say(speaker: int, words: String, alternate := false) -> void:
	calls.append([speaker, words, alternate])

# Let the current sentence land, but cancel any lines made obsolete by a stunt.
func _react_once(event: String, speaker: int, words: String, alternate := false) -> bool:
	if beats_heard.has(event):
		return false
	beats_heard[event] = true
	calls.clear()
	call_left = minf(call_left,1.25)
	_say(speaker,words,alternate)
	return true

func _advance_calls(delta: float) -> void:
	call_left = maxf(0.0, call_left - delta)
	if call_left > 0.0:
		return
	if calls.is_empty():
		ui.clear_call()
		return
	var line: Array = calls.pop_front()
	var live:bool=tour_active or (line.size()>3 and line[3])
	var avatar:int=game.campaign.logbook.avatar if live and line[0] in [tour.YOU,tour.STRAIN] else -1
	var spoken:float=game.sound.voices.say(line[1],false,avatar)
	call_left = maxf(spoken,clampf(line[1].length() * 0.044 + 1.0, 2.6, 5.7))
	if live:
		ui.show_call(line[0], line[1], tour.FACES, tour.NAMES[line[0]])
	else:
		ui.show_call(line[0], line[1], ui.TAKES if line[2] else ui.FACES)

func _speed() -> float:
	return absf(float(wedding_car.get_meta("speed", 0.0)))

func _parked(at: Vector3, reach := 4.0) -> bool:
	return game.current_car == wedding_car and wedding_car.position.distance_to(at) < reach and _speed() < 1.0

func _replay_phrase() -> void:
	progress = 0
	listen = 0.85 + 0.64 * song_parts()[riff].length()
	played = -1

func _play_note(key: String) -> void:
	if key == "H":
		game.sound.horn()
	else:
		game.sound.song_toot()

func _music(key: String) -> void:
	if listen > 0.0:
		return
	_play_note(key)
	if key == "F":
		_fart_beat("TOOT!")
	if key != song_parts()[riff][progress]:
		mistakes += 1
		if mistakes == 1 and tour_active:
			_react_once("riff%d" % riff, tour.FLO, "The little H means horn. Unless your butt can do both?" if riff == 0 and not game.using_pad else "That last note went down your leg. Back to the top!")
		elif mistakes == 1:
			_react_once("riff%d" % riff, DEV, "That’s my doorbell. Try again." if riff == 0 else "Close! The last note comes out of you, not the car.")
		_replay_phrase()
		return
	progress += 1
	if progress >= song_parts()[riff].length():
		riff += 1
		if riff == song_parts().size():
			_next(950)
		else:
			mistakes = 0
			_replay_phrase()

# Return true only when a special action replaces the normal horn or toot.
func intercept(key: String) -> bool:
	if not active:
		return false
	if game.mission == 4 and duet_ready():
		_music(key)
		return true
	if tour_active:
		return false
	if game.mission == 9 and _parked(game.GARAGE) and game.heat <= 0.0:
		if key == "F":
			game.sound.finale()
			_fart_beat("PRAAAAP!")
			props.gas_burst(wedding_car.position, Vector3.UP * 0.2)
		else:
			_play_note(key)
		_finish(key == "F")
		return true
	return false

func _fart_beat(noise: String) -> void:
	farts += 1
	ui.pop(noise)

func on_toot() -> void:
	var sound: String = game.sound.fart_caption
	if not active:
		ui.pop(sound)
		return
	if tour_active:
		tour.toot(sound)
		return
	var at: Vector3 = game.player.position
	if game.current_car == wedding_car:
		if game.mission == 6 and _speed() < 1.0 and tiers < 3:
			var tier: Node3D = props.cake.get_child(tiers)
			tier.scale = Vector3(0.6, 0.02, 0.6)
			tier.show()
			tier.create_tween().tween_property(tier, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tiers += 1
			stability = 100.0
			props.gas_burst(at + Vector3.UP * 1.3, Vector3.UP)
			sound = "POOF!"
			game.banner.hide()
			game.message_time = 0
			if _react_once("puff", DEV, "It’s rising! What kind of flour is in that?",true):
				_say(BRO, "Self-raising. With a little help from my buns.")
		elif wedding_car.get_meta("speed", 0.0) > 2.0:
			if game.mission == 3:
				_react_once("boost",JULES,"I just saw my veil pass us on the left!",true)
			elif game.mission == 6 and tiers == 3:
				_react_once("full",MOM,"That better be a chocolate drizzle.")
			burst = 0.84
			game.camera_shake = 0.07
			sound = "FART BOOST!"
			props.gas_burst(at + wedding_car.global_basis.z * 2.3, wedding_car.global_basis.z)
	elif game.mission == 0 and at.distance_to(AISLE) <= 3.75:
		sound = "OBJECTION!"
		props.blow_wig()
		props.gas_burst(AISLE, Vector3.UP * 0.6)
	_fart_beat(sound)
	if game.current_car != null:
		return
	if game.mission == 0 and at.distance_to(AISLE) <= 3.75:
		_next(400)
		for i in 4:
			var guest: Node3D = game.people[i]
			game.expose(guest, AISLE)
			guest.set_meta("flee_direction", Vector3.RIGHT * signf(guest.position.x))
	elif game.mission == 5:
		for i in CAMERAS.size():
			if camera_live[i] and at.distance_to(CAMERAS[i]) <= 3.0:
				camera_live[i] = false
				props.lenses[i].hide()
				props.celebrate(CAMERAS[i])
				progress += 1
				game.score += 300
				game.sound.cue(true)
				if progress == 3:
					_next(600, false)
				else:
					_react_once("camera%d" % progress,MOM,"Gary, wipe that lens! With a cloth, Gary. Not your tie." if progress == 1 else "Gary? Can you hear me? Blink twice if you’re in the cloud.")
				break

func impact() -> void:
	if active and game.mission == 6 and game.current_car == wedding_car:
		_lose_tier()

func _lose_tier() -> void:
	if tiers <= 1:
		stability = 100.0
		return
	tiers -= 1
	var layer: Node3D = props.cake.get_child(tiers)
	var skid := signf(steer) if absf(steer)>0.12 else (1.0 if tiers == 2 else -1.0)
	var velocity := wedding_car.basis*Vector3(-skid*2.6,2.8,-float(wedding_car.get_meta("speed",0.0))*0.76 + 2.5)
	game.debris.toss(layer,velocity,Vector3(4.4,1.5,skid*7.0),0.16,0.21,0.36)
	props.celebrate(wedding_car.position + Vector3.UP)
	game.message("Cake down! Stop and fart to puff it back up.", 3.0)
	stability = 100.0

func _fly(delta: float) -> void:
	var spot: Vector3 = LANDINGS[progress]
	var distance: float = game.player.position.distance_to(spot)
	if game.current_car != null or distance > 16.0:
		props.bouquet.hide()
		flight = 0.0
		return
	var duration := minf(5.2, 2.85 + attempts * 0.58)
	flight += delta
	var t := minf(flight / duration, 1.0)
	props.bouquet.show()
	# A hanging toss with drag on the leaves. Solve the launch speed
	# against the displayed catch time so retry assists still land on cue.
	var drag := 1.14
	var cap := 9.81/drag
	var rise_time := (1.0-exp(-duration*drag))/drag
	var v0 := (cap*duration-0.66)/rise_time-cap
	var rise := (v0+cap)*(1.0-exp(-minf(duration,flight)*drag))/drag - cap*minf(duration,flight)
	var wind: Vector3 = game.wind*minf(1.2,0.5*duration)*sin(t*PI)
	props.bouquet.position = spot+Vector3(3.7*(1.0-t),1.6+rise,0)+wind
	props.bouquet.rotation = Vector3(t*TAU*1.4,t*TAU,0.48*sin(t*8)+wind.x*0.18)
	if t < 1.0:
		return
	flight = 0
	if distance > 2.25:
		attempts += 1
		game.message("Missed!  Another toss coming.", 1.7)
		return
	props.celebrate(spot)
	game.sound.cue(true)
	game.score += 250 if attempts == 0 else 100
	attempts = 0
	progress += 1
	if progress == LANDINGS.size():
		_next(650, false)
	else:
		_react_once("flowers%d" % progress,JULES,"Those were roses. Now they’re stinkweeds." if progress == 1 else "One more bunch! Mind the little brown one. I didn’t buy that.",true)

func play_phrase(delta: float) -> void:
	if duet_ready() and listen > 0.0:
		listen = maxf(0.0, listen - delta)
		var i: int = song_parts()[riff].length() - ceili(listen / 0.64)
		if i >= 0 and i < song_parts()[riff].length() and i != played:
			_play_note(song_parts()[riff][i])
			played = i

func tick(delta: float, drive_start: Vector3) -> void:
	burst = maxf(0.0, burst - delta)
	if game.current_car==wedding_car and game.nitrous.power>0.:burst=maxf(burst,game.nitrous.power*.55)
	exhaust.drive(game.nitrous.power if game.current_car == wedding_car else 0.0)
	if not game.showing_help:
		_advance_calls(delta)
	if not active:
		if call_left <= 0.0 and not ending.is_empty():
			ui.show_end(ending, banked)
			ending = ""
		return
	props.tick(game.game_time, _speed(), steer, delta)
	if game.gas < 16.0:
		game.gas = minf(16.0, game.gas + delta * 3.5)
	if tour_active:
		tour.tick(delta, drive_start)
		return
	var in_car: bool = game.current_car == wedding_car
	match game.mission:
		1:
			if in_car:
				_next(500, false)
		2:
			# Start the scripted pursuit once, when the getaway is moving.
			if in_car and _speed() > 3.0:
				if not getaway_started:
					getaway_started = true
					game.heat = maxf(game.heat, 3.5)
				elif game.heat <= 0.0:
					_next(900)
		3:
			if _parked(PICKUP):
				_next(500)
		4: play_phrase(delta)
		6:
			if in_car:
				if _speed() > 14.0 and tiers > 1:
					stability -= delta * (26.0 + absf(steer) * 36.0)
					if stability <= 0.0:
						_lose_tier()
				else:
					stability = minf(100.0, stability + delta * 19.0)
				if _parked(PARTY, 4.8):
					_next(300 + 350 * tiers)
		7: _fly(delta)
		8:
			if in_car and _speed() >= 1.0:
				race_started = true
			if race_started:
				clock -= delta
				if clock <= 0:
					bonus_time = mini(30, bonus_time + 6)
					restore("Time's up!   Retry with %ds" % (24 + bonus_time))
					return
			if in_car and race_started:
				var nearest := wedding_car.position
				if drive_start.is_finite() and not drive_start.is_equal_approx(nearest):
					nearest = Geometry3D.get_closest_point_to_segment(COURSE[progress], drive_start, nearest)
				if nearest.distance_to(COURSE[progress]) < 4.05:
					if burst > 0.0:
						clock += 2.0
						game.score += 150
						ui.pop("+2 SEC!")
					props.gates[progress].hide()
					props.celebrate(COURSE[progress])
					progress += 1
					game.sound.cue(true)
					game.score += 200
					if progress == COURSE.size():
						_next(700 + int(clock) * 20, false)
		9:
			game._refresh_handoff_sign()
	_update_objective()

func _update_objective() -> void:
	var beat: int = game.mission
	var car: Node3D = game.current_car
	var at: Vector3 = game.player.position
	var pad: bool = game.using_pad
	var toot := "R1" if pad else "F"
	var horn := "L3" if pad else "H"
	var door := "Triangle" if pad else "E"
	target = Vector3.INF
	note = ""
	var needs_car := beat in [1, 2, 3, 4, 6, 8, 9]
	if needs_car and car != wedding_car:
		target = wedding_car.position
		note = "Get in the blue car  [%s]" % door if car == null else "Stop and get out  [%s]" % door
		if beat == 8 and not car:
			note = "Back to the blue car  [%s]" % door
		elif beat == 6 and not car:
			note = "Get the cake car  [%s]   Park at the party" % door
	elif beat == 0:
		target = AISLE
		note = "Walk to the mic and fart  [%s]" % toot if car == null else "Get out and walk up the aisle  [%s]" % door
	elif beat == 2:
		note = "Lose the cops. Fart to boost  [%s]" % toot if game.heat > 0.0 else "Hit the gas to get away!"
	elif beat == 3:
		target = PICKUP
		note = "Stop inside the ring to pick up Dev"
	elif beat == 4:
		target = PICKUP
		if not _parked(PICKUP, 5.5):
			note = "Stop beside Dev to hear the song"
		else:
			note = ("Listen…" if listen > 0.0 else "Play it back!") + "   Horn [%s]   Fart [%s]" % [horn, toot]
	elif beat == 5:
		for i in CAMERAS.size():
			if camera_live[i] and (not target.is_finite() or at.distance_to(CAMERAS[i]) < at.distance_to(target)):
				target = CAMERAS[i]
		note = ("Exit  [%s]   Fog the cameras on foot" % door if car else "Fart in each camera ring  [%s]" % toot) + "   %d/3" % progress
	elif beat == 6:
		target = PARTY
		note = "Park at the party. Keep under 31 mph" if tiers == 3 else "Stop and fart [%s] to regrow a tier" % toot
	elif beat == 7:
		target = LANDINGS[progress]
		note = "Get out to catch the bouquet  [%s]" % door if car else "Run into the ring before it lands   %d/3" % progress
	elif beat == 8:
		target = COURSE[progress]
		note = "Gates   %d/5     %.1f s     Fart boost [%s] +2s" % [progress, clock, toot]
	elif beat == 9:
		target = game.GARAGE
		note = "Lose the patrol, then park at the garage" if game.heat > 0.0 else "Park at Fartin' Martin's garage"
		if _parked(target) and game.heat <= 0.0:
			note = "Honk to mute [%s]   Fart live [%s]" % [horn, toot]
	props.halo.visible = target.is_finite() and beat != 5 and (beat != 8 or not race_started and car != wedding_car)
	if props.halo.visible:
		props.halo.position = target
		props.halo.scale = Vector3.ONE * (1.0 if beat == 7 else 1.75 if beat in [0, 3, 4, 6, 9] else 1.12)
	guide_to_target()

func guide_to_target() -> void:
	var nav: Control = game.destination_map
	if target.is_finite() and (nav.destination_name.is_empty() or nav.destination_name == nav.ACTIVE_MISSION) and target != nav.destination:
		nav._set_pin(nav.ACTIVE_MISSION, target)
	ui.refresh(self)

func _finish(live: bool) -> void:
	clear_guest()
	game.campaign.finish("wedding",0,1 if live else 2)
	active = false
	game.mission = 10
	game.campaign_completed = true
	game.score += 2600
	game.wallet.award("Wedding finale",850)
	game._save_side_progress()
	game._refresh_handoff_sign()
	banked = game.score
	checkpoint = 0
	_save()
	target = Vector3.INF
	burst = 0.0
	props.halo.hide()
	props.celebrate(game.player.position)
	props.celebrate(game.player.position + Vector3.RIGHT * 2.3)
	calls.clear()
	call_left = 0
	game.sound.voices.dialogue.stop()
	ui.finish()
	if live:
		ending = "LIVE ON AIR"
		_say(JULES, "Did you just fart the entire wedding march?",true)
		_say(BRO, "In B flatulent.")
		_say(MOM, "They want an encore! Quick, get him the rest of the chili.",true)
	else:
		ending = "JUST MARRIED"
		_say(DEV, "I do.",true)
		_say(JULES, "I do.")
		_say(BRO, "I did. You might want to open that garage door.",true)
