extends Node

const Press := preload("res://scripts/press.gd")
const LENS_NAMES := ["Wide", "Standard", "Telephoto"]

signal photo_saved(view: Camera3D)
var toast: Label
var tour: Node

var active := false
var overlook_view := false
var taking := false
var angle := 0.0
var distance := 10.0
var height := 4.8
var focus := Vector3.ZERO
var focus_origin := Vector3.ZERO
var camera: Camera3D
var interface: CanvasLayer
var saved_notice_left := 0.0
var framing_guide: Control
var gameplay_fov := 75.0
var lens := 1
const Portrait := preload("res://scripts/portrait_camera.gd")
var portrait: Portrait
const Pair:=preload("res://scripts/double_exposure.gd")
var pair:Pair
var show_guide := true
var controller := false
var forecast_text:=""
var in_car := false

func cycle_lens() -> void:
	if pair:
		pair.lens=(pair.lens+1)%LENS_NAMES.size()
		camera.fov=pair.LENSES[pair.lens]
		return
	if portrait:
		portrait.lens = (portrait.lens+1)%LENS_NAMES.size()
		camera.fov = portrait.LENSES[portrait.lens]
		return
	lens = (lens + 1) % LENS_NAMES.size()
	_apply_lens()

func _apply_lens() -> void:
	camera.fov = [minf(gameplay_fov + 20.0, 115.0), gameplay_fov, maxf(gameplay_fov - 32.0, 20.0)][lens]

func build_guide(layer: CanvasLayer) -> void:
	framing_guide = Control.new()
	framing_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(framing_guide)
	framing_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	framing_guide.draw.connect(_draw_guide)
	framing_guide.hide()

func double_exposure(game:Node3D)->void:
	if not active or taking or overlook_view:return
	if pair:
		pair.finish()
		pair=null
		_apply_lens()
		game.view_lens.set_shader_parameter("aperture",.0)
		game.view_lens.set_shader_parameter("focus_distance",.0)
		_update_pose(game)
		saved_notice_left=.0
	elif not game.current_car:
		if portrait:close_up(game)
		var finder:=Pair.new()
		if finder.open(game):
			pair=finder
			saved_notice_left=.0
		elif toast:
			toast.text="Stand on an open stretch of sidewalk for a double portrait."
			saved_notice_left=2.
	framing_guide.queue_redraw()

func plume(game:Node3D)->void:
	if pair and not taking:
		pair.toggle_cloud(game)
		saved_notice_left=.0

func close_up(game: Node3D) -> void:
	if not active or taking: return
	if pair:double_exposure(game)
	saved_notice_left = 0.
	if portrait:
		portrait.finish()
		portrait = null
		_apply_lens()
		game.view_lens.set_shader_parameter("aperture",0.)
		game.view_lens.set_shader_parameter("focus_distance",0.)
		_update_pose(game)
	elif not overlook_view:
		var finder := Portrait.new()
		if finder.open(game):
			portrait = finder
		elif toast:
			toast.text = "Step out of the car for a portrait." if game.current_car else "Find a little more space for a portrait."
			saved_notice_left = 2.
	framing_guide.queue_redraw()

func emote(by: int) -> void:
	if pair and not taking:
		pair.pose(by)
		saved_notice_left=.0
	elif portrait and not taking:
		portrait.pose(by)
		saved_notice_left = 0.

func cycle_light(game: Node3D) -> void:
	if game.city.night:
		game.city.golden_hour = false
		game.city.change_time()
	elif game.city.golden_hour:
		game.city.change_time()
	else:
		game.city.toggle_golden_hour()

func guides() -> void:
	if taking:return
	show_guide = not show_guide
	framing_guide.visible = show_guide
	if toast:toast.visible = show_guide

func _controls() -> void:
	var keys := "Cross   Capture     Square   Lens" if controller else "Enter   Capture     L   Lens"
	if pair:
		keys += "     ← / →   Pose     L3   City     Triangle   Solo" if controller else "     Q / E   Pose     B   City     C   Solo"
		if pair.look!=4:keys+=("     Select   Gas" if controller else "     F   Gas")
	elif portrait:
		keys += "     D-pad L/R   Expression     Triangle   City" if controller else "     Q / E   Expression     C   City"
	elif not in_car and not overlook_view:
		keys += "     Triangle   Portrait" if controller else "     C   Portrait"
	if not pair and not in_car and not overlook_view:keys+="     L3   Duo" if controller else "     B   Duo"
	keys += "     R3   Guides     Circle   Exit" if controller else "     H   Guides     Esc   Exit"
	var moves := "Left stick   Pan     Right stick   Orbit     Triggers   Zoom     L1   Rain     R1   Light     ↑   Weather" if controller else "WASD   Pan     Arrows   Orbit     PgUp / PgDn   Zoom     R   Rain     K   Sunset     N   Night     Shift+R   Weather"
	moves+="    •    "+forecast_text
	var font := Press.typeface(false)
	var sz := 17
	var required := maxf(font.get_string_size(keys,0,-1,sz).x,font.get_string_size(moves,0,-1,sz).x)
	var screen := framing_guide.size
	if required>screen.x-120.:
		sz = maxi(11,floori(sz*(screen.x-120.)/required))
		required = maxf(font.get_string_size(keys,0,-1,sz).x,font.get_string_size(moves,0,-1,sz).x)
	var area := Rect2(floorf((screen.x-required)*.5)-23.,screen.y-91.,ceilf(required)+46.,64.)
	framing_guide.draw_rect(area,Color("110f23dc"))
	framing_guide.draw_rect(Rect2(area.position,Vector2(4.,area.size.y)),Press.MINT)
	framing_guide.draw_string(font,area.position+Vector2(0,25),keys,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,sz,Press.PAPER)
	framing_guide.draw_string(font,area.position+Vector2(0,49),moves,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,sz,Color("b1c8de"))

func _draw_guide() -> void:
	_controls()
	if overlook_view:
		_draw_scope()
		return
	var frame := Rect2(Vector2.ONE * 32.0, framing_guide.size - Vector2.ONE * 64.0)
	var color := Color(0.91, 0.94, 0.95, 0.68)
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var at := frame.position + frame.size * corner
		var inward := Vector2.ONE - corner * 2.0
		framing_guide.draw_line(at, at + Vector2(inward.x * 19.0, 0.0), color, 2.0, true)
		framing_guide.draw_line(at, at + Vector2(0.0, inward.y * 19.0), color, 2.0, true)
	if portrait or pair or tour == null or tour.index >= tour.shots.size():
		return
	var target: Vector3 = tour.shots[tour.index]
	if camera.is_position_behind(target) or camera.global_position.distance_to(target) > 26.0:
		return
	var pixel := camera.unproject_position(target)
	if not frame.has_point(pixel):
		return
	var marker_color := Color("b9e48f") if tour.framing_hint(camera).is_empty() else Color("ffc565")
	for side: float in [-1.0, 1.0]:
		var edge := pixel + Vector2(side * 15.0, 0)
		var clipped := false
		if tour.BOARD_HALF_WIDTH.has(tour.index):
			var board_end := target + Vector3.BACK * side * float(tour.BOARD_HALF_WIDTH[tour.index])
			if not camera.is_position_behind(board_end):
				var projected := camera.unproject_position(board_end)
				var outward := signf(projected.x - pixel.x)
				clipped = not frame.has_point(projected)
				edge = (projected + Vector2.RIGHT * outward * 7.0).clamp(frame.position, frame.end)
		framing_guide.draw_line(edge - Vector2.UP * 5.0, edge + Vector2.UP * 5.0, marker_color, 2.0, true)
		if clipped:
			var inward := (pixel - edge).normalized()
			var shoulder := edge + inward * 9.0
			var wing := inward.orthogonal() * 5.0
			framing_guide.draw_line(edge, shoulder + wing, marker_color, 2.0, true)
			framing_guide.draw_line(edge, shoulder - wing, marker_color, 2.0, true)

func _draw_scope() -> void:
	const SIDES := 96
	var center := framing_guide.size * 0.5
	var radius := minf(center.x, center.y) * 0.92
	if radius <= 0.0:
		return
	var outer := center.length() + 8.0
	for index in SIDES:
		var a := Vector2.from_angle(TAU * index / SIDES)
		var b := Vector2.from_angle(TAU * (index + 1) / SIDES)
		framing_guide.draw_colored_polygon(PackedVector2Array([
			center + a * radius, center + a * outer, center + b * outer, center + b * radius,
		]), Color("14101deb"))
	framing_guide.draw_arc(center, radius, 0.0, TAU, SIDES, Color("2c2027"), 9.0, true)
	framing_guide.draw_arc(center, radius + 3.0, 0.0, TAU, SIDES, Color("af8958"), 2.0, true)
	for index in 24:
		var direction := Vector2.from_angle(TAU * index / 24.0)
		var length := 15.0 if index % 6 == 0 else 6.0
		framing_guide.draw_line(center + direction * (radius - 6.0), center + direction * (radius - 6.0 - length), Color("e8c995b0"), 2.0, true)

func toggle(game: Node3D) -> void:
	if taking:
		return
	if portrait:close_up(game)
	if pair:double_exposure(game)
	active = not active
	show_guide = true
	controller = game.using_pad
	in_car = game.current_car != null
	overlook_view = false
	game.city.overlook_viewer_prompt.visible = not active
	if active:
		gameplay_fov = camera.fov
		camera.h_offset = 0.
		camera.v_offset = 0.
		game.view_lens.set_shader_parameter("rush",0.)
		lens = 1
		focus = game.player.position + Vector3.UP * 1.0
		focus_origin = focus
		angle = 0.0
		distance = 10.0
		height = 4.8
		if tour.index == tour.STICKER_STOP_COUNT and game.player.position.distance_squared_to(game.city.SKYLINE_PHOTO_CURB) <= 2.25:
			lens = 0
			distance = 13.0
			height = 12.0
			_apply_lens()
		elif tour.index < tour.shots.size() and tour.TITLES[tour.index] == tour.MEMORIAL_TITLE \
				and game.player.position.distance_squared_to(game.city.QUIET_PARK_PHOTO_SPOT) <= 2.25:
			focus = game.city.QUIET_PARK_PHOTO_TARGET + Vector3.UP * 0.85
			focus_origin = focus
			angle = PI
			distance = 6.6
			height = 1.5
		saved_notice_left = 0.0
	interface.visible = not active
	framing_guide.visible = active
	framing_guide.queue_redraw()
	if toast != null:
		toast.visible = active
		if active:
			toast.text = tour.caption() + "   •   Enter / Cross to capture"
	if not active:
		camera.fov = gameplay_fov
		game.update_camera(1.0)
		game.message("Back on the street.", 1.05)

func open_overlook(game: Node3D) -> void:
	if active or taking:
		return
	toggle(game)
	overlook_view = true
	lens = 2
	_apply_lens()
	distance = 13.0
	height = 1.5
	angle = PI
	focus = game.city.OVERLOOK_VIEWER + Vector3(0, 0.19, distance)
	focus_origin = focus
	saved_notice_left = 4.0
	if toast != null:
		toast.text = "LAST BREEZE OVERLOOK\nThe view is complimentary. Looking impressed costs extra.\nEnter Capture  ·  Esc Return"
	_update_pose(game)
	framing_guide.queue_redraw()

func update(game: Node3D, delta: float) -> void:
	if taking:
		return
	controller = game.using_pad
	forecast_text=game.city.weather.caption()
	var turn := float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
	var tilt := float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
	var zoom := float(Input.is_key_pressed(KEY_PAGEUP)) - float(Input.is_key_pressed(KEY_PAGEDOWN))
	var pan := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	pan += Vector2(game.axis(JOY_AXIS_LEFT_X), game.axis(JOY_AXIS_LEFT_Y))
	turn = clampf(turn + game.axis(JOY_AXIS_RIGHT_X), -1.0, 1.0)
	tilt = clampf(tilt - game.axis(JOY_AXIS_RIGHT_Y), -1.0, 1.0)
	zoom = clampf(zoom + game.axis(JOY_AXIS_TRIGGER_RIGHT) - game.axis(JOY_AXIS_TRIGGER_LEFT), -1.0, 1.0)
	if pair:
		pair.update(game,pan.limit_length(),turn,tilt,zoom,delta)
		framing_guide.queue_redraw()
		saved_notice_left=maxf(.0,saved_notice_left-delta)
		if toast and saved_notice_left==.0:
			toast.text="DOUBLE EXPOSURE    ·    %s\n%s"%[LENS_NAMES[pair.lens],Pair.NAMES[pair.look]]
		return
	if portrait:
		portrait.update(game,pan.limit_length(),turn,tilt,zoom,delta)
		framing_guide.queue_redraw()
		saved_notice_left = maxf(0.,saved_notice_left-delta)
		if toast and saved_notice_left==0.:
			toast.text = "PORTRAIT    ·    %s\n%s" % [LENS_NAMES[portrait.lens],portrait.CAPTIONS[portrait.look]]
		return
	if not pan.is_zero_approx():
		pan_focus(game, pan.limit_length() * delta * 4.0)
	angle += turn * delta * 1.4
	height = clampf(height + tilt * delta * 6.0, 1.5, 16.0)
	distance = clampf(distance - zoom * delta * 9.0, 3.0, 20.0)
	_update_pose(game)
	framing_guide.queue_redraw()
	saved_notice_left = maxf(0.0, saved_notice_left - delta)
	if toast != null and saved_notice_left == 0.0:
		var hint: String = tour.framing_hint(camera)
		toast.text = ("LAST BREEZE OVERLOOK" if overlook_view else tour.caption())+"    ·    "+LENS_NAMES[lens]
		if not overlook_view and not hint.is_empty():toast.text+="\n"+hint

func _update_pose(game: Node3D) -> void:
	var offset := Vector3(sin(angle) * distance, height, cos(angle) * distance)
	var end:=focus+offset
	end.y=maxf(end.y,game.Relief.ground(end)+.43)
	camera.position = game.city.camera_clearance(focus, end, game.vehicle_obstacles, game.current_car)
	if camera.position.distance_squared_to(focus) > 0.001:
		camera.look_at(focus + Vector3.UP * (2.7 if overlook_view else 0.0), Vector3.UP)

func pan_focus(game: Node3D, motion: Vector2) -> void:
	var offset := Vector3(motion.x, 0, motion.y).rotated(Vector3.UP, angle)
	var next := focus_origin + (focus + offset - focus_origin).limit_length(8.0)
	next.y=maxf(next.y,game.Relief.ground(next)+.6)
	focus = game.city.camera_clearance(focus, next, game.vehicle_obstacles, game.current_car)

func capture() -> void:
	if not active or taking or DisplayServer.get_name() == "headless":
		return
	taking = true
	var folder := "user://photos"
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "%s/GasCity-%s-%d.png" % [folder, stamp, Time.get_ticks_msec()]
	var notice := "PHOTO SAVE FAILED · Could not write to the photos folder"
	if DirAccess.make_dir_recursive_absolute(folder) == OK:
		framing_guide.hide()
		if toast != null:
			toast.hide()
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		if shot.save_png(path) == OK:
			if pair:
				notice="DUO SAVED    "+Pair.NAMES[pair.look]
			elif portrait:
				notice = "PORTRAIT SAVED    "+portrait.CAPTIONS[portrait.look]
			else:
				var previous: int = tour.index
				photo_saved.emit(camera)
				notice = _capture_notice(previous)
		if toast != null:
			toast.visible = show_guide
		framing_guide.visible = show_guide
	if toast != null:
		toast.text = notice
		saved_notice_left = 3.0
	taking = false

func _capture_notice(previous: int) -> String:
	if tour.index > previous:
		var landmark: String = tour.TITLES[previous]
		var notice := "PNG SAVED · TOUR SHOT ACCEPTED\n%s\n%s" % [landmark, tour.caption()]
		if tour.index == tour.STICKER_STOP_COUNT:
			notice += "\nI Brake for Good Light sticker unlocked. Press B in a car."
		elif landmark == tour.SKYLINE_TITLE:
			notice += "\nROOFTOP BONUS +600"
		elif landmark == tour.MEMORIAL_TITLE:
			notice += "\nPANORAMA BONUS +350"
		return notice
	if tour.index < tour.shots.size():
		return "PNG SAVED\n" + tour.framing_hint(camera)
	return "PNG SAVED · PHOTO TOUR COMPLETE"

