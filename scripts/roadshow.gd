extends Control

# The two shots use the actual loaded street and the player's rig. Nothing
# here moves simulation objects. A first input returns the normal camera on
# the same frame, including a held stick or a key pressed on the title.
const Press := preload("res://scripts/press.gd")
const CUT := 2.30
const END := 3.72
var host: Node3D
var live := false
var markers: Array[Label3D] = []
var clock := 0.0
var tag: Control
var top: ColorRect
var bottom: ColorRect
var flash: ColorRect
var label: Label
var main: Label

func _bar(box: Rect2, fill: Color) -> ColorRect:
	var node := ColorRect.new()
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.position = box.position
	node.size = box.size
	node.color = fill
	add_child(node)
	return node

func begin(world: Node3D) -> void:
	host = world
	live = true
	host.game_interface.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	host.game_interface.gameplay.hide()
	for marker: Label3D in [host.city.transit.marker, host.air_miles.marker]:
		if marker and marker.visible:
			markers.append(marker)
			marker.hide()
	top = _bar(Rect2(0,0,1280,68), Color("0c0815"))
	bottom = _bar(Rect2(0,652,1280,68), Color("0c0815"))
	tag = Press.card(self,Rect2(50,430,498,184))
	tag.rotation = -0.045
	Press.strip(tag, Rect2(11,2,280,35), Press.MINT)
	label = Press.text(tag,"97.3 FM    /    CENTRAL GAS CITY",Rect2(28,0,250,38),15,Press.INK,false)
	main = Press.outline(Press.text(tag,"BATTLE OF", Rect2(3,22,512,95),77,Press.PAPER),11)
	var second := Press.outline(Press.text(tag,"THE BUNS",Rect2(-6,81,520,110),97,Press.MANGO),11)
	Press.snap_in(second,Vector2(-142,16),0.32)
	Press.snap_in(main,Vector2(-115,0),0.25)
	Press.text(bottom, "MOVE TO SKIP",Rect2(1032,9,204,48),14,Press.PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
	flash = _bar(Rect2(0,0,1280,720), Color("ffefcf"))
	frame(0.0)

func finish() -> void:
	if not live:
		return
	live = false
	for marker in markers:
		marker.show()
	host.game_interface.gameplay.show()
	host.view_lens.set_shader_parameter("aperture",0.0)
	host.update_camera(1.0)
	hide()
	queue_free()

func frame(delta: float) -> void:
	if not live:
		return
	clock += minf(0.075,delta)
	if clock >= END or host.pressed(KEY_W) or host.pressed(KEY_S) or host.pressed(KEY_A) or host.pressed(KEY_D) or absf(host.axis(JOY_AXIS_LEFT_Y)) > 0.25 or absf(host.axis(JOY_AXIS_LEFT_X)) > 0.25:
		finish()
		return
	var cam: Camera3D = host.camera
	var p: Vector3 = host.player.position
	var focus: Vector3
	var clarity := 0.91
	var open := smoothstep(CUT+0.29, END-0.05, clock)
	var t := clampf(clock/CUT,0,1)
	top.position.y = -68.0 * open
	bottom.position.y = 652.0 + 68.0 * open
	tag.modulate.a = 1.0 - smoothstep(0.85,1.0,t)
	flash.modulate.a = maxf(0.0,0.6-clock*3.7) + 0.34 * (1.0-smoothstep(0.0,0.13,absf(clock-CUT)))
	if clock < CUT:
		# An arc with a long lens. Keep the eyeline on the upper third.
		var bearing := lerpf(-0.48,-0.14,t)
		var sight := Vector3(sin(bearing), 0, -cos(bearing))
		cam.position = p + sight * (2.31-t*0.45) + Vector3.UP * (1.09+t*0.23)
		focus = p + Vector3.UP*1.35 + Vector3(-sight.z,0,sight.x)*0.26
		cam.fov = 34.0 + 2.0*t
	else:
		# Match the last frame to the default shoulder camera exactly.
		var phase := 1.0 - pow(1.0-(clock-CUT)/(END-CUT), 2.45)
		cam.position = p + Vector3(-2.0,5.28,5.55).lerp(Vector3(1.24,2.78,7.65),phase)
		focus = p + Vector3(0,1.68,-4.35).lerp(Vector3(0.65,1.52,0),phase)
		cam.fov = lerpf(58.0,56.0,phase)
		clarity = 0.44*(1.0-phase)
	cam.look_at(focus,Vector3.UP)
	host.view_lens.set_shader_parameter("focus_distance",cam.position.distance_to(focus))
	host.view_lens.set_shader_parameter("aperture",clarity)
