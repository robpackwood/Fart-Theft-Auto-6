extends Control

const Units := preload("res://scripts/units.gd")

const Press := preload("res://scripts/press.gd")
const TAKES := preload("res://assets/second-takes.png")
const FACES := preload("res://assets/wedding-cast.png")
const NAMES := ["JULES", "MOM", "BRO", "DEV"]
const INK := Color("19162e")
const PAPER := Color("fff4d9")
const GOLD := Color("ffce43")
const ROSE := Color("ff4976")
const AQUA := Color("53efdc")
const TONES := [AQUA, Color("ff8db1"), GOLD, Color("9bcaff")]
var game: Node3D
var ui: Control
var current: Control
var heading: Label
var number: Label
var task: Label
var extra: Label
var pic: TextureRect
var who: Label
var bubble: Control
var copy: Label
var call: Control
var pointer: Control
var distance: Label
var arrow: Polygon2D
var last_stage := -1
var cuts: Array[Polygon2D] = []
var levels: Array[Polygon2D] = []
var name_tag: Polygon2D
var call_motion: Tween
var completed := false
var result: ColorRect
var comic: Control
var ink_burst:Polygon2D
var tint_burst:Polygon2D
var word:Label
var punch:Tween

func build(host: Node3D) -> void:
	game = host
	ui = game.game_interface
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	current = Control.new()
	current.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(current)
	var card := Press.card(current,Rect2(24,21,395,78))
	Press.strip(card, Rect2(0,0,393,76),Color("100e24e6"),15)
	Press.strip(card, Rect2(7,0,54,40),GOLD,8)
	Press.strip(card, Rect2(62,0,11,40),GOLD,8)
	heading = Press.text(card,"", Rect2(79,1,292,39),25,GOLD)
	number = Press.text(card,"", Rect2(7,-2,53,43),25,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	task = Press.text(card,"",Rect2(19,38,359,35),17,PAPER,false)
	for i in 10:
		cuts.append(Press.strip(card,Rect2(0,76,32,3),AQUA,1))
	extra = Press.text(current,"",Rect2(30,103,369,32),17,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	extra.add_theme_stylebox_override("normal",ui.style(AQUA,INK,1,1))
	pointer = Control.new()
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	current.add_child(pointer)
	for layer in 2:
		var tip := Polygon2D.new()
		tip.polygon = PackedVector2Array([Vector2(0, -15), Vector2(13, 11), Vector2(0, 6), Vector2(-13, 11)])
		tip.color = INK if layer == 0 else GOLD
		if layer == 0:
			arrow = tip
			pointer.add_child(tip)
		else:
			tip.scale = Vector2.ONE * 0.7
			tip.position.y = 0.8
			arrow.add_child(tip)
	distance = ui.label(pointer, "", Rect2(-34, -44, 68, 25), 14, PAPER)
	distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	distance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	distance.add_theme_stylebox_override("normal", ui.style(INK, INK, 4, 1))
	current.hide()
	call = Control.new()
	add_child(call)
	call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	call.position = Vector2(323,559)
	bubble = Press.card(call,Rect2(59,1,578,91))
	Press.strip(bubble,Rect2(0,6,578,84),Color("0d0c20eb"),16)
	Press.strip(bubble,Rect2(14,89,546,2),Color("ffffff64"),0)
	Press.halftone(bubble,Rect2(465,7,94,82),Color("938ad423"))
	copy = Press.text(bubble,"",Rect2(49,19,488,60),19,PAPER,false)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var print_frame := Press.card(call,Rect2(0,0,92,92))
	print_frame.rotation = -0.064
	Press.strip(print_frame,Rect2(1,3,94,94),INK,0)
	Press.strip(print_frame,Rect2(-2,-2,94,94),PAPER,0)
	pic = TextureRect.new()
	print_frame.add_child(pic)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.position = Vector2(1,1)
	pic.size = Vector2(88,88)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_tag = Press.strip(call, Rect2(100,-10,119,29),AQUA,7.0)
	who = Press.text(name_tag,"",Rect2(31,-1,76,29),19,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 5:
		levels.append(Press.strip(name_tag,Rect2(16+i*4,0,2.5,1),INK,0))
	call.hide()
	_build_comic()

func _process(_delta: float) -> void:
	if not call.visible:
		return
	var beat: float = Time.get_ticks_msec() * 0.013
	for i in levels.size():
		var amplitude := 5.0 + 12.0 * absf(sin(beat+float(i)*1.6) * cos(beat*0.61-i))
		levels[i].position.y = (29.0-amplitude)*0.5
		levels[i].scale.y = amplitude

func _build_comic()->void:
	comic=Press.card(self,Rect2())
	comic.rotation=-.125
	var points:=PackedVector2Array()
	for i in 28:
		var a:=TAU*i/28.
		var r:=(1.03+.13*sin(5.*a)) if i%2==0 else .74
		points.append(Vector2.from_angle(a)*r)
	ink_burst=Press.shape(comic,points,INK)
	tint_burst=Press.shape(comic,points,PAPER)
	tint_burst.position.y=-1.5
	word=Press.text(comic,"",Rect2(-160,-36,320,68),35,INK)
	word.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	word.add_theme_constant_override("outline_size",6)
	word.add_theme_color_override("font_outline_color",PAPER)
	comic.hide()

func pop(noise: String, tint := Color("d3fa43")) -> void:
	if punch and punch.is_valid():punch.kill()
	comic.position = Vector2(944 if game.dash.active else 866, 346)
	ink_burst.scale=Vector2(maxf(87,45+noise.length()*8),63)
	tint_burst.scale=ink_burst.scale*Vector2(.91,.86)
	tint_burst.color=tint
	word.text=noise
	comic.modulate=Color.WHITE
	comic.show()
	comic.scale = Vector2.ONE * 0.1
	punch = comic.create_tween()
	punch.tween_property(comic, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	punch.tween_property(comic, "position:y", 324.0, 0.70)
	punch.parallel().tween_property(comic, "modulate:a", 0.0, 0.22).set_delay(0.48)
	punch.tween_callback(comic.hide)

func show_call(index: int, words: String, faces: Texture2D = FACES, override_name := "") -> void:
	copy.text = words
	var font_size := 19
	while font_size > 15 and Press.typeface(false).get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,485,font_size).y > 56:
		font_size -= 1
	copy.add_theme_font_size_override("font_size",font_size)
	who.text = NAMES[index] if override_name.is_empty() else override_name
	name_tag.color = TONES[index]
	pic.texture = Press.portrait(faces,index,game.campaign.logbook.player_id)
	if is_instance_valid(ui.local_call):
		ui.local_call.hide()
	if call_motion and call_motion.is_valid():
		call_motion.kill()
	call.position = Vector2(296,530 if game.dash.active else 559)
	call.show()
	call_motion = call.create_tween()
	call_motion.tween_property(call,"position:x",323,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func call_card_visible(shown: bool) -> void:
	call.visible = shown and (game.wedding.call_left > 0.0 or game.tax.active and game.tax.line_time>0.)

func clear_call() -> void:
	call.hide()

func header(m:int,count:int,title:String,note:String)->void:
	current.show()
	if m != last_stage:
		last_stage = m
		var slot := 379.0 / count
		for i in cuts.size():
			cuts[i].visible = i < count
			cuts[i].position.x = i * slot
			cuts[i].scale.x = (slot - 3) / 32.0
			cuts[i].color = AQUA if i < m else GOLD if i == m else Color("564865")
		current.position = Vector2.ZERO
		Press.snap_in(current,Vector2(-68,0))
	number.text = "%02d" % (1 + m)
	heading.text = title.to_upper()
	task.text = note
	var size_px := 17
	while size_px > 14 and Press.typeface(false).get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > 350:
		size_px -= 1
	task.add_theme_font_size_override("font_size", size_px)

func refresh(story:Node)->void:
	var m:int=game.mission
	header(m,6 if story.tour_active else 10,story.stage_title(),story.note)
	extra.text = ""
	if m == 4 and story.duet_ready():
		var notes: String = story.song_parts()[story.riff]
		var symbols := PackedStringArray()
		for i in notes.length():
			var mark := ("L3" if notes[i] == "H" else "R1") if game.using_pad else notes[i]
			if story.listen > 0.0:
				symbols.append("[" + mark + "]" if i == story.played else mark if i < story.played else "·")
			else:
				symbols.append("✓" if i < story.progress else mark if story.mistakes > 0 else "_")
		extra.text = "%d / 2     " % (story.riff + 1) + "     ".join(symbols)
	elif story.tour_active and m == 5 and not game.current_car:
		extra.text = "BARRY     %d%%     •     %s" % [roundi(story.progress * 100 / 3.0), ["FLAT", "A LITTLE WIND", "HOLD IT IN!", "READY TO POP!"][story.progress]]
	elif m == 6:
		extra.text = "CAKE     %d / 3     •     %s" % [story.tiers, "JUST THE BASE" if story.tiers == 1 else "BALANCE  %d%%" % ceili(story.stability)]
	elif m == 7 and story.flight > 0.0:
		extra.text = "LANDING IN   %.1f s" % maxf(0, minf(5.2, 2.85 + story.attempts * 0.58) - story.flight)
	elif game.arrest_timer > 0.0:
		extra.text = "MOVE!     CAUGHT IN  %.1f s" % (2.0 - game.arrest_timer)
	extra.visible = not extra.text.is_empty()

func _point_at(at: Vector3) -> void:
	pointer.hide()
	if not at.is_finite():
		return
	var meters: float = game.player.position.distance_to(at)
	if meters < 2.55:
		return
	var camera: Camera3D = game.camera
	var point := at + Vector3.UP * (2.6 if meters < 12.0 else 3.3)
	var local := camera.to_local(point)
	var screen := camera.unproject_position(point)
	var center := Vector2(640, 360)
	var clip := Rect2(150, 194, 980, 270)
	var dir := Vector2.DOWN
	var relative: Vector3 = camera.global_basis.inverse() * (at - game.player.position)
	if game.wedding.tour_active and game.mission == 2 and relative.z <= 0 and not camera.is_position_behind(point):
		var crown := camera.unproject_position(at + Vector3.UP * 4.62)
		if crown.x > 150 and crown.x < 1130:
			if crown.y < 97 or meters < 8.0:
				return
			screen = crown - Vector2(0,20)
			clip.position.y = 68
			clip.size.y = 396
	var pinned := relative.z > 0 or camera.is_position_behind(point) or not clip.has_point(screen)
	# The lit mic and speaker arches are landmarks. Leave their lettering clear.
	if not pinned and game.wedding.tour_active and game.mission in [0,5] and meters < 12.0:
		return
	if pinned:
		dir = Vector2(relative.x, relative.z).normalized() if relative.z > 0 or local.z > -1 else (screen - center).normalized()
		screen = center + dir * minf(470.0 / maxf(absf(dir.x), 0.01), (108.0 if dir.y > 0 else 158.0) / maxf(absf(dir.y), 0.01))
	else:
		screen.y += 4.0 * sin(game.game_time * 4.5)
	# A short driving hint can sit directly over a gate's distance tag.
	# Keep the gate at its true bearing and restore the tag after the hint.
	if game.banner.visible and game.banner.get_global_rect().intersects(Rect2(screen-Vector2(38,48),Vector2(76,68))):
		return
	pointer.position = screen
	arrow.rotation = dir.angle() + PI / 2
	distance.text = Units.distance(meters)
	pointer.show()

func finish() -> void:
	current.hide()
	clear_call()

func show_end(which: String, score: int) -> void:
	completed = true
	result = ColorRect.new()
	result.color = Color("131126cc")
	add_child(result)
	result.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Press.card(result,Rect2(263,116,754,483))
	Press.strip(card,Rect2(-10,5,776,486),INK,29)
	Press.strip(card,Rect2(-14,-3,775,483),PAPER,29)
	var tour: bool = game.wedding.tour_active
	var frame := Press.card(card,Rect2(25,17,689,221))
	frame.clip_contents = true
	var photo := TextureRect.new()
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_SCALE
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(photo)
	photo.texture = preload("res://assets/buns-marquee.png") if tour else preload("res://assets/wedding-ride.png")
	photo.size = photo.texture.get_size() * (frame.size.x / photo.texture.get_width())
	if tour:
		photo.size = frame.size
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		photo.position.y = (frame.size.y-photo.size.y)*0.32
	var banner := Press.strip(card,Rect2(0,-21,353,53),GOLD,16)
	banner.rotation = -0.037
	Press.text(banner,"97.3 FM    /    THE DRAFT" if tour else "TILL DEATH DO US FART",Rect2(26,0,314,51),31,INK)
	Press.strip(card, Rect2(157,194,436,74),INK,20)
	Press.text(card,which, Rect2(157,187,420,85),56,GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(card, "%s COMPLETE    /    %06d PTS    /    %d FARTS" % ["SHOW" if tour else "SIDE STORY",score,game.wedding.farts], Rect2(41,277,673,52),28,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	Press.text(card, "Get in a car and tune in to 97.3 FM [J] to hear your single" if tour else "Keys Only bumper sticker unlocked",Rect2(41,328,673,32),18,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	var button: Button = ui._menu_button(card, "BACK TO CITY" if game.campaign.live else "FREE ROAM", "ENTER / CROSS", Vector2(185,390), AQUA)
	Press.snap_in(card,Vector2(0,28))
	button.pressed.connect(dismiss)
	var buttons: Array[Button] = [button]
	ui._enable_menu_focus(buttons)
	button.grab_focus()

func dismiss() -> void:
	if completed:
		completed = false
		result.queue_free()
		if game.wedding.tour_active:
			game.wedding.tour.show_art.stage.hide()
			game.wedding.tour.show_art.stereo.hide()
			game.wedding.tour_active = false
		if game.campaign.live:
			game.wedding.retire()
			game.campaign.resume_streets()
