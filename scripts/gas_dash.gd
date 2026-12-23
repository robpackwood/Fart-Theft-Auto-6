extends Node3D

const Units := preload("res://scripts/units.gd")

# A radio sports day on the closed boulevard. The road is a timed course, so
# neither NPC pathfinding nor traffic is allowed to determine a player's result.
const Press := preload("res://scripts/press.gd")
const CAST := preload("res://assets/dash-cast.png")
const SAVE := "user://gas-dash.cfg"
const START := 6.0
const METRES := 100.0
const MIC_PAUSE := .42
const DISTANCES := [11.0, 24.0, 37.0, 50.0, 63.0, 76.0, 89.0]
const LANES := [0.0, -1.45, 1.45, 0.0, 1.85, -1.85, 0.0]
const INK := Press.INK
const SUN := Press.MANGO
const MINT := Press.MINT
const ROSE := Press.PINK
const PAPER := Press.PAPER
const INTRO := [
	["Flo, any tips for the 109-yard Gas Dash?", "Never trust a warm-up fart. I had to change my name in ’68."],
	["Is that a tailwind, Flo?", "It is now. That flag was pointing the other way a second ago."],
	["The judges have asked for a clean race.", "Then they shouldn’t have put a chili cook-off at the start line."]
]
const PERFECT := [
	["What’s keeping that runner up there?", "Two eggs, a tin of beans and a very brave pair of shorts."],
	["Was that a pop in the stands?", "Man opening an umbrella. He’s been here before."],
	["How much gas can one person have?", "The label said twelve servings. Someone took that personally."]
]
const MISSED := [
	["Oh! Straight under the ring!", "Practice fart. Hear the little question mark at the end?"],
	["A miss! Could it be a pulled muscle?", "Wrong finger, Len."],
	["Our runner’s lost a little gas.", "I know where it went. Could someone open the booth?"]
]
var game: Node3D
var props: Node3D
var ui: Control
var active := false
var finished := false
var built := false
var elapsed := 0.0
var record := 0.0
var distance := 0.0
var index := 0
var hits := 0
var streak := 0
var attempts := 0
var last_line := -1
var scene_time := 0.0
var voice_end := 0.0
var intro_time := 0.0
var started := false
var buffer := 0.0
var gates: Array[Node3D] = []
var markers: Array[Node3D] = []
var spectators: Array[Node3D] = []
var ticks: Array[Polygon2D] = []
var board: Control
var prompts: Label
var split: Label
var pace: Label
var progress: Polygon2D
var target: Label
var finish_card: ColorRect
var latex: Dictionary = {}
var banner: Node3D
var tape: Node3D

# The sprint borrows both the street cast and the HUD. Return their
# transforms and visibility when the player leaves, including on a retry.
var stowed:Dictionary={}
var crowd_pose:Array[Transform3D]=[]
var before_crowd:Dictionary={}

func _close_street()->void:
	show()
	for child in ui.gameplay.get_children():
		if child is CanvasItem and child!=game.wedding.ui and child!=board:
			stowed[child]=child.visible
			child.hide()
	for actor in game.traffic+game.cars+game.people:
		stowed[actor]=actor.visible
		actor.hide()
	for i in 48:
		var person:Node3D=game.people[i]
		before_crowd[person]=person.transform
		if built:
			person.transform=crowd_pose[i]
			person.show()

func leave()->void:
	if not active:return
	game.sound.voices.cut()
	active=false
	finished=false
	board.hide()
	hide()
	if is_instance_valid(finish_card):
		finish_card.hide()
		finish_card.queue_free()
		finish_card=null
	for child in stowed:
		if is_instance_valid(child):child.visible=stowed[child]
	stowed.clear()
	for person in before_crowd:person.transform=before_crowd[person]
	before_crowd.clear()
	game.wedding.ui.clear_call()
	game.wedding.ui.comic.hide()
	game.reset_jump()
	game.player.position=Vector3(0,0,START)
	game.camera_subject=null
	game._center_view()
	game.update_camera(1.)
	game.update_hud()

func _again()->void:
	if game.campaign.live:game.campaign.replay_here("dash")
	begin()

func _back()->void:
	if not game.campaign.live:
		game._return_title()
		return
	leave()
	game.campaign.resume_streets()

func begin() -> void:
	game = get_parent()
	game.sound.voices.cut()
	ui = game.game_interface
	props = game.wedding.props
	if not active:_close_street()
	active = true
	if not built:
		_course()
		_board()
		var records := ConfigFile.new()
		if records.load(SAVE) == OK:
			var saved: Variant = records.get_value("race", "best", 0.0)
			if saved is float and is_finite(saved) and saved > 0.0:
				record = saved
		built = true
	if is_instance_valid(finish_card):
		finish_card.hide()
		finish_card.queue_free()
	game.clear_clouds()
	for gate in gates:
		gate.show()
	for pad in markers:
		pad.show()
	for tick in ticks:
		tick.color = Color("6e6485")
	if is_instance_valid(game.wedding.ui.comic):
		game.wedding.ui.comic.hide()
	game.player.position = Vector3(0, 0, START)
	game.player.rotation = Vector3.ZERO
	game.reset_jump()
	game.fart_cooldown = 0.0
	game.camera_shake = 0.0
	game.gas = 100.0
	elapsed = 0.0
	distance = 0.0
	index = 0
	hits = 0
	streak = 0
	scene_time = 0.0
	intro_time = 0.0
	last_line = -1
	buffer = 0.0
	started = false
	finished = false
	board.show()
	tape.show()
	for i in spectators.size():
		var fan := spectators[i]
		fan.position.y = 0.0
		fan.rotation.z = 0.0
	_refresh()
	_camera(1.0)
	_booth(0, INTRO[attempts % INTRO.size()][0])
	attempts += 1

func _course() -> void:
	# A raised track with staggered markings points to the launch zone.
	var track: MeshInstance3D = game.city.block(self,Vector3(0,0.043,-44),Vector3(7.5,0.018,109.0),Color("373252"),false)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://scripts/dash_track.gdshader")
	track.material_override = surface
	for side: float in [-1.0, 1.0]:
		game.city.block(self,Vector3(3.56*side,0.06,-44),Vector3(0.08,0.012,108),PAPER,false,true)
		for edge in 20:
			var pos := Vector3(3.96*side,0.40,7.5-edge*5.5)
			game.city.block(self,pos,Vector3(0.17,0.81,5.45),INK,false)
			game.city.block(self,pos + Vector3.UP*0.4,Vector3(0.19,0.08,5.45),MINT if edge%2 else ROSE,false,true)
			var sponsor: Label3D = game.city._sign(self, ["WIND SPRINT", "97.3  THE DRAFT", "GAS CITY", "BEAN TEAM"][edge%4], pos - Vector3.RIGHT*side*0.093,38,PAPER)
			sponsor.rotation.y = -side * PI/2
			sponsor.font = Press.typeface(true)
			sponsor.outline_size = 1
			sponsor.visibility_range_end = 30
			if edge % 4 == 0:
				_balloons(pos, side)
	for n in 48:
		var fan: Node3D = game.people[n]
		var side := 1.0 if n%2 else -1.0
		var at := Vector3(4.42*side,0.0,2.5 - floorf(n/2.0)*4.38 + 0.26*cos(n))
		# Prefer space at the barrier to a gap behind a traffic signal.
		for shift: float in [0.0,0.9,-1.0,1.7]:
			if game.city.clear_at(at + Vector3.BACK*shift, 0.28):
				at.z += shift
				break
		fan.position = at
		fan.rotation.y = side * 1.12
		fan.show()
		spectators.append(fan)
		crowd_pose.append(fan.transform)
	var gold := ShaderMaterial.new()
	gold.shader = preload("res://scripts/prize_gold.gdshader")
	for i in LANES.size():
		var base: Vector3 = Vector3(LANES[i],0,START-DISTANCES[i])
		var pad := Node3D.new()
		add_child(pad)
		markers.append(pad)
		pad.position = base + Vector3.BACK*4.9
		game.city.block(pad,Vector3.UP*0.025,Vector3(3.05,0.095,4.45),Color("165e69"),false)
		for k in 3:
			for side: float in [-1.0,1.0]:
				var a := Vector3(0,0.09,k*1.22-1.56)
				props._bar(pad,a,a+Vector3(side*1.18,0,0.57),0.105,MINT,true)
		var hoop := Node3D.new()
		add_child(hoop)
		gates.append(hoop)
		hoop.position = base + Vector3.UP*2.37
		# A giant golden toilet seat hangs above each launch pad.
		props._hoop(hoop,Vector3.ZERO,1.80,0.31,INK).rotation.x = PI/2
		var seat: MeshInstance3D = props._hoop(hoop,Vector3.BACK*0.059,1.76,0.25,SUN)
		seat.rotation.x = PI/2
		seat.mesh.rings = 96
		seat.mesh.ring_segments = 24
		seat.material_override = gold
		props._hoop(hoop,Vector3.BACK*0.10,1.596,0.046,PAPER).rotation.x = PI/2
		for side: float in [-1.0,1.0]:
			game.city.block(hoop,Vector3(side*0.47,1.60,0),Vector3(0.34,0.38,0.30),INK,false)
			game.city.block(hoop,Vector3(side*0.47,1.60,0.02),Vector3(0.24,0.30,0.34),PAPER,false,true)
		game.city.block(hoop,Vector3(0,1.84,0),Vector3(1.52,0.13,0.21),SUN,false,true)
		var num: Label3D = game.city._sign(hoop, str(i+1),Vector3(0,1.61,0.17),46,INK)
		num.font = Press.typeface(true)
		num.pixel_size = 0.011
		num.outline_size = 3
		num.outline_modulate = SUN
	banner = Node3D.new()
	add_child(banner)
	banner.position = Vector3(0,0,START-METRES)
	for side: float in [-1.0,1.0]:
		game.city.block(banner,Vector3(3.7*side,2.6,0),Vector3(0.42,5.2,0.42),MINT)
	game.city.block(banner,Vector3.UP*5,Vector3(8.9,1.55,0.43),INK)
	var finish: Label3D = game.city._sign(banner,"FINISH",Vector3(0,5,0.24),76,SUN)
	finish.font = Press.typeface(true)
	finish.pixel_size = 0.016
	finish.visibility_range_end = 90.0
	tape = Node3D.new()
	banner.add_child(tape)
	game.city.block(tape,Vector3.UP*0.96,Vector3(7.4,0.26,0.05),ROSE,false,true)
	for i in 16:
		for k in 2:
			game.city.block(banner,Vector3((i-7.5)*0.45,0.07,k*0.45),Vector3(0.45,0.02,0.45),PAPER if (i+k)%2 else INK,false,true)

func _balloons(pos: Vector3, side: float) -> void:
	for i in 3:
		var end := pos + Vector3(side * 0.6, 2.75 + 0.46 * sin(i*2.2), (i-1)*0.66)
		props._bar(self,pos,end,0.022,PAPER)
		var tint: Color = [SUN,MINT,ROSE][i]
		var balloon: MeshInstance3D = props._ball(self,end,Vector3(0.66,0.85,0.66),tint)
		balloon.mesh.radial_segments = 24
		balloon.mesh.rings = 12
		if not latex.has(tint):
			var vinyl := ShaderMaterial.new()
			vinyl.shader = preload("res://scripts/balloon.gdshader")
			if RenderingServer.get_current_rendering_method()=="forward_plus":
				vinyl.set_shader_parameter("finish_latex",load("res://assets/detail/latex.res"))
			vinyl.set_shader_parameter("hue",tint)
			latex[tint] = vinyl
		balloon.material_override = latex[tint]

func _board() -> void:
	board = Press.card(ui.gameplay,Rect2(0,0,1280,720))
	ui.gameplay.move_child(board,ui.pause_screen.get_index())
	Press.strip(board,Rect2(22,20,246,77),Color("100e24e9"),15)
	Press.strip(board,Rect2(28,20,86,43),SUN,9)
	Press.text(board,"109 YD",Rect2(38,20,70,42),22,INK)
	Press.text(board,"GAS DASH",Rect2(118,19,144,46),29,SUN)
	for i in 7:
		ticks.append(Press.strip(board,Rect2(41+29*i,71,26,12),INK,4))
	Press.strip(board,Rect2(1035,20,217,91),Color("100e24e9"),17)
	Press.strip(board,Rect2(1230,20,22,91),SUN,17)
	pace = Press.text(board,"",Rect2(1048,21,178,55),42,PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	split = Press.text(board,"",Rect2(1042,72,184,26),15,MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.strip(board,Rect2(432,29,417,18),INK,5)
	progress = Press.strip(board,Rect2(440,34,400,8),MINT,1)
	target = Press.outline(Press.text(board,"",Rect2(535,43,210,38),24,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER))
	prompts = Press.text(board,"",Rect2(286,646,708,49),19,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	var band := Press.strip(board,Rect2(284,648,711,48),Color("100e24ec"),11)
	board.move_child(band,prompts.get_index())

func _booth(voice: int, line: String) -> void:
	scene_time = 0.0
	voice_end = game.sound.voices.nearby(game,"dash"+str(voice),line)+MIC_PAUSE
	game.wedding.ui.show_call(voice,line,CAST,["LEN", "FLO"][voice])

func _room_for_pair(pair:Array)->bool:
	# The announcer takes over at the tape. Count both recorded lines
	# and the pause, allowing for the runner's 11.5 m/s launch speed.
	var mic:Node=game.sound.voices
	var first:float=mic.locals.performance.seconds("dash0",pair[0]) if mic.gain>0. else .0
	var last:float=mic.locals.performance.seconds("dash1",pair[1]) if mic.gain>0. else .0
	var seconds:=maxf(first+MIC_PAUSE,1.96)+maxf(last+.26,1.8)
	return METRES-distance>11.5*seconds

func _comment() -> void:
	if scene_time < maxf(voice_end,1.96 if last_line >= 0 else 2.62):
		return
	var bits := PERFECT if hits == index else MISSED
	if last_line == -1:
		if index==0:return
		var choice:=(attempts-1)%bits.size()
		if not _room_for_pair(bits[choice]):
			last_line=-2
			return
		last_line = choice
		if hits != index:
			last_line += PERFECT.size()
		_booth(0, bits[choice][0])
	elif last_line >= 0:
		var response: String = PERFECT[last_line][1] if last_line < PERFECT.size() else MISSED[last_line - PERFECT.size()][1]
		_booth(1, response)
		last_line = -2
	elif scene_time > 4.2:
		game.wedding.ui.clear_call()

func handle(event: InputEvent) -> void:
	if finished:
		if event.is_action_pressed("ui_cancel"):
			_back()
		return
	if (event is InputEventKey and event.keycode in [KEY_SPACE,KEY_F]) or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER]):
		if started:
			buffer = 0.14

func step(delta: float) -> void:
	if finished:
		return
	game.game_time += delta
	scene_time += delta
	game._update_wind()
	game.fart_cooldown = maxf(0.0, game.fart_cooldown - delta)
	var stick: float = game.axis(JOY_AXIS_LEFT_X)
	var forward: bool = game.pressed(KEY_W) or game.pressed(KEY_UP) or game.axis(JOY_AXIS_LEFT_Y) < -0.32
	var side := float(game.pressed(KEY_D) or game.pressed(KEY_RIGHT))-float(game.pressed(KEY_A) or game.pressed(KEY_LEFT)) + stick
	if not started:
		intro_time += delta
		if intro_time >= 3.4 and scene_time >= maxf(3.4,voice_end):
			_booth(1, INTRO[(attempts-1) % INTRO.size()][1])
			intro_time = -1000.0
		elif intro_time < 0 and scene_time >= 4.2:
			game.wedding.ui.clear_call()
		if forward:
			started = true
			if intro_time < 0 and scene_time >= 4.2:
				scene_time = 0.0
	if started:
		elapsed += delta
		if buffer > 0 and game.jump_time <= 0.0:
			game.toot(true)
			buffer = 0.0
		buffer = maxf(0.0, buffer-delta)
		game.gas = 100.0
		var old := distance
		var previous: Vector3 = game.player.position
		var old_height: float = game.jump_height
		game._move_on_foot(Vector2(clampf(side,-1,1)*0.59,-1.0),delta)
		distance = minf(METRES,START-game.player.position.z)
		if index < DISTANCES.size() and distance >= DISTANCES[index]:
			var cross_at := inverse_lerp(old,distance,DISTANCES[index])
			var cross_x := lerpf(previous.x,game.player.position.x,cross_at)
			_cross(absf(cross_x-LANES[index]) <= 1.40 and lerpf(old_height,game.jump_height,cross_at) > 0.60)
		if intro_time >= 0.0 and scene_time >= maxf(2.45,voice_end):
			_booth(1,INTRO[(attempts-1) % INTRO.size()][1])
			intro_time = -1000.0
		if intro_time < 0.0:
			_comment()
		if distance >= METRES:
			_finish()
	for fan in spectators:
		var gap: float = fan.position.z-game.player.position.z
		var animation: AnimationPlayer = fan.get_meta("animation")
		animation.active = absf(gap) < 28.0
		if animation.active:
			var phase: float = float(fan.get_meta("index")) * 1.7
			fan.position.y = maxf(0.0, sin(game.game_time*6.1+phase))*0.27
			fan.rotation.z = sin(game.game_time*4+phase)*0.14
	var shadow: MeshInstance3D = game.player.get_meta("actor_shadow")
	shadow.position.y = 0.16
	shadow.scale = Vector3(1.14,1.0,1.14)*(1.0 - game.jump_height*0.11)
	game.update_clouds(delta)
	game.city.update_weather(game.camera,game.wind)
	_camera(delta)
	_refresh()

func _cross(success: bool) -> void:
	markers[index].hide()
	gates[index].hide()
	ticks[index].color = MINT if success else ROSE
	if success:
		hits += 1
		streak += 1
		game.sound.race_chime(streak)
		props.celebrate(game.player.position)
		game.wedding.ui.pop("CLEAN SEAT!" if streak == 1 else "RIP ×%d!" % streak)
	else:
		streak = 0
		game.sound.race_chime(0)
		game.wedding.ui.pop("MISS! +2s",ROSE)
	index += 1

func _camera(delta: float) -> void:
	var cam: Camera3D = game.camera
	var spot: Vector3 = game.player.position
	var lean := spot.x * 0.48
	cam.position = Vector3(lean,3.15,spot.z+6.35)
	cam.look_at(Vector3(lean,1.33,spot.z-3.0),Vector3.UP)
	cam.fov = lerpf(cam.fov,64.0 + game.jump_height*4.1, 1.0-exp(-delta*9))
	game.view_lens.set_shader_parameter("rush",minf(game.jump_height*0.29,0.66))
	cam.h_offset = 0.0
	cam.v_offset = 0.0

func _refresh() -> void:
	progress.scale.x = maxf(0.001,distance/METRES)
	var finish_yd := roundi(Units.yards(METRES))
	var covered := finish_yd if distance >= METRES else mini(finish_yd-1, floori(Units.yards(distance)))
	target.text = "%d / %d yd" % [covered, finish_yd]
	pace.text = "%05.2f s" % (elapsed+2.0*(index-hits))
	split.text = "BEST   %.2f s" % record if record > 0 else "MISS   +2 SECONDS"
	var pad: bool = game.using_pad
	var jump := "CROSS" if pad else "SPACE"
	prompts.modulate = Color.WHITE
	if not started:
		prompts.text = ("Stick up" if pad else "W") + " to run     •     " + jump + " on the arrows to jump through toilet seats"
	elif index < gates.size() and DISTANCES[index]-distance < 7.35 and DISTANCES[index]-distance > 1.30 and game.jump_time <= 0.1:
		prompts.modulate = MINT
		prompts.text = "FART JUMP!     [ %s ]" % jump
	else:
		prompts.text = ("Left stick" if pad else "A / D") + " to steer     •     " + jump + " to fart jump"

func _finish() -> void:
	finished = true
	board.hide()
	game.wedding.ui.clear_call()
	if is_instance_valid(game.wedding.ui.comic):
		game.wedding.ui.comic.hide()
	tape.hide()
	game.reset_jump()
	game.sound.cue(true)
	props.celebrate(game.player.position)
	var final := elapsed + 2.0*(index-hits)
	game.campaign.finish("dash",roundi(final*1000.))
	game.sound.voices.announce("new_highscore" if record>0. and final<record else "congratulations")
	var best := record == 0.0 or final < record
	if best:
		record = final
		var records := ConfigFile.new()
		records.set_value("race","best",record)
		if records.save(SAVE) != OK:
			push_warning("Dash record only kept in this session.")
	finish_card = ColorRect.new()
	finish_card.color = Color("160c2cc7")
	finish_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.gameplay.add_child(finish_card)
	var card := Press.card(finish_card,Rect2(295,117,690,480))
	Press.strip(card,Rect2(-5,8,704,467),INK,34)
	Press.strip(card,Rect2(0,0,689,464),PAPER,34)
	Press.halftone(card,Rect2(300,22,340,310),Color("e998642d"))
	Press.strip(card,Rect2(18,-19,463,67),SUN,18)
	Press.text(card,"NEW BEST   /   GAS DASH" if best else "GAS DASH   /   RESULTS",Rect2(43,-24,433,76),39,INK)
	Press.text(card,"%05.2f s" % final,Rect2(262,58,355,96),77,INK)
	Press.text(card,"%d / 7 SEATS     •     +%d s PENALTY" % [hits,2*(7-hits)],Rect2(263,153,375,37),23,INK)
	Press.text(card,"TIME   %.2f s       BEST   %.2f s" % [elapsed,record],Rect2(264,192,377,32),18,INK,false)
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.position = Vector2(57,79)
	pic.size = Vector2(176,176)
	pic.rotation = -0.045
	pic.texture = Press.portrait(CAST,2 if hits >= 5 else 3,game.campaign.logbook.player_id)
	card.add_child(pic)
	var joke := "All seven! I’d like to thank my coach, my mother and the entire bean family." if hits == 7 else "My shorts held up beautifully. The elastic just asked for a transfer." if hits >= 4 else "I’d like to appeal. At least three of those farts crossed the finish line before I did."
	var quote := Press.text(card,joke,Rect2(63,263,555,66),19,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var again: Button = ui._menu_button(card,"RUN AGAIN","ENTER / CROSS", Vector2(144,334),SUN)
	var menu: Button = ui._menu_button(card,"BACK TO CITY" if game.campaign.live else "TITLE SCREEN","ESC",Vector2(144,397),MINT)
	again.pressed.connect(_again)
	menu.pressed.connect(_back)
	var buttons: Array[Button] = [again,menu]
	ui._enable_menu_focus(buttons)
	again.grab_focus()
	Press.snap_in(card,Vector2(0,60))
