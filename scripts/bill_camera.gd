extends Control

# The shutter only accepts a legible meter receipt. It does not save
# screenshots, change the player's photo settings or read the framebuffer.
const T:=preload("res://scripts/air_type.gd")
const Meter:=preload("res://scripts/billing_meter.gd")
var g:Node3D
var job:Node
var meter:Meter
var old_view:Transform3D
var old_fov:=60.
var saved:Dictionary={}
var aim:=Vector2.ZERO
var standby:=0.
var still:=0.
var miss:=0.
var flash:=0.
var taken:=false
var sharp:=false
var staged:=false
var pad:=false
var held:=false
var assisted:=false
var skin:=StyleBoxFlat.new()

func build(owner_job:Node,host:Node3D)->void:
	job=owner_job
	g=host
	name="CopyCamera"
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	skin.bg_color=Color("080f1ff0")
	skin.set_corner_radius_all(16)
	skin.border_color=Color("556e8c")
	skin.set_border_width_all(1)
	hide()

func open(subject:Meter)->void:
	if visible:return
	var camera:Camera3D=g.camera
	old_view=camera.global_transform
	old_fov=camera.fov
	pad=g.using_pad
	meter=subject
	g.game_interface.hide()
	still=0.
	standby=0.
	miss=0.
	taken=false
	held=false
	sharp=false
	staged=false
	flash=0.
	assisted=false
	g.sound.suspend()
	g.pursuit.pause(true)
	g.radio.update(g,0.,g.current_car!=null,true)
	g.nitrous.surge.stream_paused=true
	# A passing cab, a pedestrian or the player's own shoulder can come
	# between the lens and the paper. Restore only those we temporarily hid.
	var center:Vector3=meter.to_global(meter.CENTER)
	for actor:Node3D in [g.player]+g.people+g.vehicle_obstacles+g.clouds:
		if not actor.visible or actor.global_position.distance_squared_to(center)>21.:continue
		saved[actor]=true
		actor.hide()
	aim=Vector2(.191,-.091) if job.index==0 else Vector2(-.219,.12)
	show()
	_pose()

func close()->void:
	if not visible:return
	for actor in saved:
		if is_instance_valid(actor):actor.show()
	saved.clear()
	hide()
	g.camera.global_transform=old_view
	g.camera.fov=old_fov
	g.game_interface.show()
	g.city.update_weather(g.camera,g.wind)
	if taken:job.develop(sharp)
	else:job.canceled()

func _pose()->void:
	# Offset is measured on the same tangent plane as the curved sheet.
	var center:Vector3=meter.to_global(meter.CENTER)
	var target:Vector3=center+meter.global_basis*Vector3(aim.x,-aim.y,.0)
	var camera:Camera3D=g.camera
	camera.fov=34.
	camera.global_position=target+meter.global_basis*Vector3(.035,.094,1.54)
	camera.look_at(target)
	g.city.update_weather(camera,g.wind)
	queue_redraw()

func _snap()->void:
	if taken or standby<.18:return
	if not ready_to_send():
		miss=1.04
		g.sound.select_tick()
		return
	taken=true
	sharp=aim.length()<.018 and not assisted
	flash=1.36
	g.sound.race_chime(4 if sharp else 2)

func _drag(offset:Vector2)->void:
	if taken:return
	aim=(aim+offset).clamp(Vector2(-.288,-.162),Vector2(.288,.162))
	_pose()

func handle(event:InputEvent)->void:
	pad=g.using_pad
	if event is InputEventMouseMotion:
		if held:_drag(-event.relative*.0013)
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			held=event.pressed
			if held and get_local_mouse_position().distance_to(Vector2(1098,365))<65.:
				held=false
				_snap()
		if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:close()
		return
	var key:=-1
	var button:=-1
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	elif event is InputEventJoypadButton and event.pressed:button=event.button_index
	else:return
	if key in [KEY_ESCAPE,KEY_P,KEY_TAB] or button in [JOY_BUTTON_BACK,JOY_BUTTON_B,JOY_BUTTON_START]:close()
	elif key in [KEY_ENTER,KEY_SPACE,KEY_F12,KEY_KP_ENTER] or button==JOY_BUTTON_A:
		if taken:close()
		else:_snap()
	elif key==KEY_C or button==JOY_BUTTON_RIGHT_STICK:
		assisted=true
		aim=Vector2.ZERO
		_pose()

func in_frame()->bool:
	return absf(aim.x)<.05 and absf(aim.y)<.038

func ready_to_send()->bool:
	return in_frame() and still>=.16

func step(dt:float)->void:
	dt=minf(.08,dt)
	standby+=dt
	if taken:
		flash-=dt
		if flash<=0.:close()
		else:queue_redraw()
		return
	miss=maxf(.0,miss-dt)
	var v:=Vector2(float(g.pressed(KEY_D) or g.pressed(KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT))-float(g.pressed(KEY_A) or g.pressed(KEY_LEFT,JOY_BUTTON_DPAD_LEFT)),
		float(g.pressed(KEY_S) or g.pressed(KEY_DOWN,JOY_BUTTON_DPAD_DOWN))-float(g.pressed(KEY_W) or g.pressed(KEY_UP,JOY_BUTTON_DPAD_UP)))
	v+=Vector2(g.axis(JOY_AXIS_RIGHT_X)+g.axis(JOY_AXIS_LEFT_X),g.axis(JOY_AXIS_RIGHT_Y)+g.axis(JOY_AXIS_LEFT_Y))
	if v.length()>.17:
		_drag(v.limit_length()*(.251 if in_frame() else .526)*dt)
		still=.0
	elif in_frame() and not held:
		still+=dt
	else:still=0.
	if ready_to_send() and not staged:
		staged=true
		g.sound.select_tick()
	if not in_frame():staged=false
	queue_redraw()

func _text(p:Vector2,w:float,words:String,size_px:int,col:=T.PAPER,font:Font=T.BOLD,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	draw_string(font,p,words,align,w,size_px,col)

func _draw()->void:
	var ok:=ready_to_send()
	var color:=T.MINT if ok else T.CORAL if miss>0. else T.SUN
	var hole:=Rect2(458,69,364,582)
	var ink:=Color("07102969")
	for r in [Rect2(0,0,458,720),Rect2(822,0,458,720),Rect2(458,0,364,69),Rect2(458,651,364,69)]:
		draw_rect(r,ink)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner:=hole.get_center()+hole.size*.5*Vector2(x,y)
			draw_polyline(PackedVector2Array([corner-Vector2(0,39*y),corner,corner-Vector2(39*x,0)]),color,5.,true)
	draw_style_box(skin,Rect2(28,44,309,149))
	draw_circle(Vector2(59,78),6.,T.CORAL)
	_text(Vector2(78,85),238,"THE DRAFT    /    EVIDENCE",17,T.MINT,T.BOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(53,138),264,"COPY   %02d / 02"%(job.index+1),45,T.PAPER,T.HEAD,HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(53,172),250,"Meter 14   •   Puff Street" if job.index==0 else "Meter 82   •   Silent But Deli",19,T.PAPER,T.BODY,HORIZONTAL_ALIGNMENT_LEFT)
	draw_style_box(skin,Rect2(48,661,1184,49))
	_text(Vector2(75,693),326,"Right stick   Aim" if pad else "WASD  /  Drag   Aim",19,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(496,693),288,"R3   Auto-frame" if pad else "C   Auto-frame",19,T.MINT)
	_text(Vector2(925,693),273,"Circle   Back" if pad else "Esc   Back",19,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	var p:=Vector2(1098,365)
	draw_circle(p,66.,T.INK,true,-1.,true)
	draw_circle(p,61.,color,false,4.,true)
	draw_circle(p,52.,color,true,-1.,true)
	_text(p-Vector2(56,-8),112,"Cross" if pad else "Enter",23,T.INK)
	draw_style_box(skin,Rect2(962,456,272,82))
	_text(Vector2(966,491),264,"SENT TO FLO" if taken else "TAKE PHOTO" if ok else "HOLD STILL" if in_frame() else "FRAME THE BILL",26,color,T.NARROW)
	_text(Vector2(966,518),264,"Sample 0008" if taken else "Receipt in focus" if ok else "Fit it inside the corners",17,T.PAPER,T.BODY)
	if taken:
		draw_style_box(skin,Rect2(28,226,309,143))
		_text(Vector2(41,269),283,"PERFECT COPY" if sharp else "COPY SAVED",32,T.MINT,T.NARROW)
		_text(Vector2(41,304),283,"$39.99   /   Two squeaks",21)
		_text(Vector2(41,341),283,"Same sample as 14!" if job.index else "Now check meter 82",18,T.SUN)
		if flash>1.08:draw_rect(Rect2(0,0,1280,720),Color(1.,.983,.88,smoothstep(1.08,1.36,flash)))
