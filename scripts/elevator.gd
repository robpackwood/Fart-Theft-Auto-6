extends Node3D

const Book:=preload("res://scripts/floor_book.gd")
const Kit:=preload("res://scripts/elevator_parts.gd")
const Finishes:=preload("res://scripts/interior_finishes.gd")
const Sound:=preload("res://scripts/lift_audio.gd")
const T:=preload("res://scripts/air_type.gd")
const HALL:=1<<17
enum { IDLE, SELECT, BOARD, RUN, EXIT }
var upper:=preload("res://scripts/high_floor.gd").new()
var panel:=preload("res://scripts/elevator_panel.gd").new()
var s:RefCounted
var f:Dictionary={}
var level:=0
var destination:=0
var phase:=IDLE
var time:=.0
var duration:=.0
var landing:=Node3D.new()
var frame:MeshInstance3D
var cabin:MeshInstance3D
var wings:Array[MeshInstance3D]=[]
var indicator:Label3D
var number:Label3D
var counter:Label3D
var selected:Label3D
var hall:Node3D
var chime:Sound
var light:=OmniLight3D.new()
var finish:=ShaderMaterial.new()
var tip:Panel
var bound:Label
var subtitle:Label
var fade:ColorRect
var home:=Vector3.ZERO
var lobby_mask:=0
var original:={}
var ready_once:=false
var arrival:=Vector3.ZERO
var start:=Vector3.ZERO
var short_cut:=false
var unlocked:=false

func setup(service:RefCounted)->void:
	s=service
	name="BuildingLift"
	s.g.add_child(self)
	add_child(landing)
	landing.add_child(light)
	landing.hide()
	add_child(upper)
	upper.prepare(s.overlay)
	panel.prepare(s.overlay)
	tip=T.frame(s.overlay,Rect2(929,34,318,87),Color("0b1d26ef"),10,1,Color("85f1cc59"))
	T.frame(tip,Rect2(0,16,4,54),T.MINT)
	bound=T.label(tip,"",Rect2(17,7,286,39),28,T.PAPER,T.NARROW)
	subtitle=T.label(tip,"",Rect2(17,47,286,28),16,T.MINT,T.BOLD)
	tip.hide()
	fade=ColorRect.new()
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fade.color=Color("080e13")
	fade.size=Vector2(1280,720)
	fade.hide()
	s.overlay.add_child(fade)

func _label(p:Vector3,length:float,words:String,tint:Color)->Label3D:
	var l:=Label3D.new()
	l.font=T.NARROW
	l.font_size=80
	l.pixel_size=length/80.
	l.modulate=tint
	l.outline_size=1
	l.text=words
	l.position=p
	l.layers=HALL
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	landing.add_child(l)
	return l

func _engrave(p:Vector3,h:float,words:String,tint:Color)->Label3D:
	var lab:=_label(p,h,words,tint)
	lab.reparent(cabin,false)
	lab.outline_size=0
	return lab

func _build()->void:
	ready_once=true
	chime=Sound.new()
	add_child(chime)
	finish.shader=preload("res://scripts/room_finish.gdshader")
	Finishes.dress(finish)
	var kit:=Kit.new()
	kit.frame_kit()
	frame=kit.mount(landing,finish)
	kit=Kit.new()
	kit.wing()
	var mesh:=kit.bake()
	for sign_x in [-1.,1.]:
		var wing:=MeshInstance3D.new()
		wing.material_override=finish.duplicate()
		wing.mesh=mesh
		wing.scale.x=sign_x
		landing.add_child(wing)
		wings.append(wing)
	kit=Kit.new()
	kit.cabin()
	cabin=kit.mount(landing,finish)
	cabin.layers=HALL
	cabin.hide()
	selected=_engrave(Vector3(.902,1.452,.254),.053,"G",T.MINT)
	for i in 15:
		var pos:=Vector3(.836+(i%3)*.066,1.330-floori(i/3.)*.078,.259)
		_engrave(pos,.024,["1","2","3","4","5","6","7","8","9","C","0","G","<>","B","><"][i],T.PAPER if i!=13 else T.SUN)
	_engrave(Vector3(-.903,1.597,.245),.028,"WINDLIFT",T.PAPER)
	_engrave(Vector3(-.903,1.561,.245),.019,"10 PERSONS",T.PAPER)
	_engrave(Vector3(-.903,1.537,.245),.019,"800 KG",T.PAPER)
	_engrave(Vector3(-.903,1.142,.249),.028,"SOS",T.PAPER)
	indicator=_label(Vector3(0,2.034,.187),.131,"G",T.MINT)
	number=_label(Vector3(.97,1.472,.149),.144,"G",T.PAPER)
	counter=_label(Vector3(.0,1.789,.148),.158,"",T.MINT)
	counter.hide()
	light.omni_range=3.19
	light.light_energy=1.04
	light.light_color=Color("ffdfb4")
	light.position=Vector3(0,1.853,1.321)
	light.light_specular=.382
	light.hide()
	for node:VisualInstance3D in [frame,wings[0],wings[1],light]:node.layers=HALL

func begin(building:Dictionary)->void:
	f=building
	unlocked=f.has("plate") and not s.g.campaign.shifts.active and not s.g.campaign.shifts.playing
	if not unlocked:return
	if not ready_once:_build()
	phase=IDLE
	level=0
	hall=s.visit if f.kind=="visit" else s.room
	home=Vector3(2.043,.144,3.871) if f.kind=="visit" else Vector3(1.946,.158,4.07 if f.kind=="deli" else 4.23)
	Finishes.tune(finish,Book.key(f,0),Color("606458"))
	for wing in wings:Finishes.tune(wing.material_override,Book.key(f,0),Color("606458"))
	_landing(0)
	_hint()

func _landing(which:int)->void:
	level=which
	var here:Node3D=upper if level else hall
	var at:=Vector3(0,.144,upper.current.d-.101) if level else home
	landing.transform=here.transform*Transform3D(Basis(Vector3.UP,PI),at)
	landing.show()
	cabin.hide()
	counter.hide()
	indicator.show()
	number.show()
	frame.show()
	var layer:=HALL if level or f.kind=="visit" else 1
	for node:VisualInstance3D in [frame,indicator,number,wings[0],wings[1],light]:node.layers=layer
	light.light_cull_mask=layer
	light.show()
	indicator.text="▲   "+Book.number(level) if level==0 else "▼   "+Book.number(level)
	number.text=Book.number(level)
	_slide(.0)
	arrival=Vector3(at.x,0,at.z-1.069)
	if not level:
		arrival.x=minf(1.706,arrival.x)
		if f.kind!="visit":arrival.z=minf(arrival.z,3.015)

func _slide(openness:float)->void:
	var amount:=smoothstep(0.,1.,clampf(openness,0.,1.))
	for i in 2:
		var k:=1. if i else -1.
		# Slide into pockets, leaving only the span in the portal visible.
		wings[i].position.x=k*.744*amount
		wings[i].material_override.set_shader_parameter("pocket",.744*(1.-amount))
		wings[i].visible=amount<.999

func _hint()->void:
	tip.visible=unlocked and not s.counter.visible and not s.home.music_open and not s.g.campaign.shifts.playing
	if not tip.visible:return
	bound.text="G    /    ELEVATOR" if not level else "FLOOR "+Book.number(level)+"    /    "+str(f.levels)
	subtitle.text=("D-pad ↑" if s.g.using_pad else "V")+"   Directory    •    "+str(f.levels)+" floors"

func _near()->bool:
	if not unlocked:return false
	var at:=Vector3(0,0,upper.current.d-.1) if level else home
	var gap:Vector3=s.on_floor-at
	return absf(gap.x)<1.054 and gap.z> -1.66

func _show_directory()->void:
	if not unlocked or phase!=IDLE:return
	short_cut=not _near()
	phase=SELECT
	s.bar.hide()
	panel.open(f,level,s.g.using_pad)
	s.g.art.animate(s.g.player,.0)
	s.g.player.get_meta("cartoon_hero").position.y=.144
	s.g.player.visible=false
	s.g.camera.transform=landing.transform*Transform3D(Basis.IDENTITY,Vector3(.68,1.61,2.328)).looking_at(Vector3(.62,1.118,0))
	s.g.camera.fov=53.
	tip.hide()
	if level:upper.display.hide()
	else:s.visit.panel.hide()
	chime.trigger(Sound.CALL)
	s.footer.text="Select a floor. The lobby leads back outside."

func _cancel()->void:
	panel.hide()
	s.bar.show()
	phase=IDLE
	s.entry_delay=.169
	s.g.player.visible=true
	s.tick(.0)

func ride(which:int)->void:
	if phase!=SELECT or which<0 or which>=f.levels:return
	if which==level:
		_cancel()
		return
	panel.hide()
	s.bar.show()
	time=.0
	destination=which
	phase=BOARD
	upper.read_view=false
	chime.trigger(Sound.OPEN)
	start=landing.to_local(s.g.player.global_position)
	if short_cut:start=Vector3(-.277,.0,1.682)
	start.y=0.
	s.g.player.visible=true
	s.g.player.rotation.y=landing.rotation.y
	_status(level)
	s.footer.text="Boarding    /    "+Book.label(f,which)
	_board(.0)

func _status(i:int)->void:
	tip.show()
	bound.text=("▲    " if destination>level else "▼    ")+Book.number(i)+"     /     "+Book.number(destination)
	subtitle.text=Book.label(f,destination)
	counter.text=Book.number(i)
	indicator.text=Book.number(i)

func _black(alpha:float)->void:
	fade.visible=alpha>.001
	fade.modulate.a=clampf(alpha,0.,1.)

func _actor(at:Vector3,effort:float)->void:
	var g:Node3D=s.g
	g.player.position=landing.transform*at-Vector3.UP*.144
	g.player.visible=true
	g.art.animate(g.player,effort)
	g.player.get_meta("cartoon_hero").position.y=.144

func _board(t:float)->void:
	var stride:=smoothstep(.164,1.14,t)
	_slide(t/.669)
	_actor(start.lerp(Vector3(0,0,.307),stride),minf(.658,stride*3.2))
	var eye:=Vector3(-.764,1.564,2.566).lerp(Vector3(-.399,1.51,1.757),stride)
	s.g.camera.transform=landing.transform*Transform3D(Basis.IDENTITY,eye).looking_at(Vector3(.03,1.103,.198))
	s.g.camera.fov=65.
	_black(smoothstep(.808,1.088,t))

func _passengers(enable:bool)->void:
	# The legacy cashier rooms use the street layer. The new rooms have
	# already isolated the player and restore that mask on street exit.
	if f.kind=="visit":return
	if enable and original.is_empty():
		lobby_mask=s.g.camera.cull_mask
		for item:GeometryInstance3D in s.g.player.find_children("*","GeometryInstance3D",true,false):
			original[item]=item.layers
			item.layers=HALL
		s.g.camera.cull_mask=HALL
	elif not enable and not original.is_empty():
		for item in original:
			if is_instance_valid(item):item.layers=original[item]
		original.clear()
		s.g.camera.cull_mask=lobby_mask

func _depart()->void:
	phase=RUN
	time=.0
	duration=1.31+absf(Book.height(f,destination)-Book.height(f,level))*.048
	s.g.art.animate(s.g.player,.0)
	hall.hide()
	upper.close()
	_passengers(true)
	landing.transform=Transform3D(landing.basis,f.plate.base+Vector3.UP*(Book.height(f,level)-f.plate.base.y+.144))
	for node:VisualInstance3D in [frame,indicator,number,wings[0],wings[1],light]:node.layers=HALL
	light.light_cull_mask=HALL
	selected.text=("▲  " if destination>level else "▼  ")+Book.number(destination)
	cabin.show()
	counter.hide()
	frame.show()
	if destination>0:upper.arrange(f,destination)
	chime.trigger(Sound.CLOSE)
	s.footer.text="In transit    /    "+Book.label(f,destination)+"       "+("A" if s.g.using_pad else "Enter")+"   Skip ride"
	_travel(.0)

func _travel(t:float)->void:
	var progress:=clampf((t-.519)/duration,0.,1.)
	var eased:=smoothstep(.0,1.,progress)
	var height:=lerpf(Book.height(f,level),Book.height(f,destination),eased)
	landing.position.y=height+.144
	var next:=level
	for i in range(mini(level,destination),maxi(level,destination)+1):
		if absf(Book.height(f,i)-height)<absf(Book.height(f,next)-height):next=i
	_status(next)
	var speed:=4.*progress*(1.-progress)
	chime.speed(speed)
	_slide(1.-t/.618)
	_black(1.-smoothstep(.02,.23,t)+smoothstep(duration+.492,duration+.743,t))
	s.g.player.visible=false
	s.g.player.position=landing.transform*Vector3(0,-.144,1.171)
	var eye:=Vector3(.113,1.54+.008*speed*sin(t*12.),1.619)
	s.g.camera.transform=landing.transform*Transform3D(Basis.IDENTITY,eye).looking_at(Vector3(.128,1.262,.0))
	s.g.camera.fov=71.

func _arrive()->void:
	chime.speed(.0)
	chime.trigger(Sound.UP if destination>level else Sound.DOWN)
	chime.trigger(Sound.OPEN)
	time=.0
	phase=EXIT
	_landing(destination)
	if level:
		upper.show()
	else:
		hall.show()
		_passengers(false)
	s.on_floor=arrival
	s.turn=.0
	s.peek=.0
	s.looking=false
	s.g.player.rotation.y=landing.rotation.y+PI
	s.footer.text="Arriving    /    "+Book.label(f,level)
	bound.text="G    /    LOBBY" if level==0 else "FLOOR  "+Book.number(level)
	_exit(.0)
	if level:upper.window(s.g,.0,true)

func _exit(t:float)->void:
	var stride:=smoothstep(.161,1.03,t)
	var end:=landing.to_local((upper if level else hall).transform*arrival)
	end.y=.0
	_actor(Vector3(0,0,.307).lerp(end,stride),.657*sin(PI*stride))
	_slide(minf(t/.468,(1.382-t)/.599))
	_black(1.-smoothstep(.0,.287,t))
	var eye:=Vector3(-.663,1.641,2.663).lerp(Vector3(-.787,1.68,3.079),stride)
	s.g.camera.transform=landing.transform*Transform3D(Basis.IDENTITY,eye).looking_at(Vector3(0,1.261,.274+stride*.697))
	s.g.camera.fov=65.

func tick(dt:float)->bool:
	if not unlocked:return false
	if phase==SELECT:
		if panel.axis(s.g.axis(JOY_AXIS_LEFT_Y),dt):chime.trigger(Sound.CALL)
		return true
	time+=dt
	match phase:
		BOARD:
			_board(time)
			if time>=1.103:_depart()
			return true
		RUN:
			_travel(time)
			if time>=duration+.75:_arrive()
			return true
		EXIT:
			_exit(time)
			if time<1.382:return true
			phase=IDLE
			s.entry_delay=.22
			s.g.runner.reset()
			s.g.player.position=(upper if level else hall).transform*arrival
			s.g.player.rotation.y=(upper if level else hall).rotation.y
			s.g.player.reset_physics_interpolation()
			s.g.camera.reset_physics_interpolation()
	_hint()
	if level:
		upper.tick(s,dt)
		if _near():s.footer.text=("Y" if s.g.using_pad else "E")+"   Elevator      /      "+("B" if s.g.using_pad else "Esc")+"   Return to lobby"
		return true
	return false

func handle(event:InputEvent)->bool:
	if not unlocked or s.counter.visible or s.home.music_open or s.g.campaign.shifts.playing:return false
	var k:int=event.keycode if event is InputEventKey and event.pressed and not event.echo else -1
	var b:int=event.button_index if event is InputEventJoypadButton and event.pressed else -1
	var back:=k in [KEY_ESCAPE,KEY_BACKSPACE] or b in [JOY_BUTTON_B,JOY_BUTTON_START]
	var confirm:=k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or b in [JOY_BUTTON_Y,JOY_BUTTON_A]
	var call_lift:=k==KEY_V or b==JOY_BUTTON_DPAD_UP
	if phase==SELECT:
		if back:
			_cancel()
			return true
		if confirm:
			ride(panel.selected)
			return true
		var pick:int=panel.selected
		if k in [KEY_UP,KEY_W] or b==JOY_BUTTON_DPAD_UP:pick-=1
		elif k in [KEY_DOWN,KEY_S] or b==JOY_BUTTON_DPAD_DOWN:pick+=1
		elif k in [KEY_LEFT,KEY_PAGEUP] or b==JOY_BUTTON_DPAD_LEFT:pick=maxi(0,pick-7)
		elif k in [KEY_RIGHT,KEY_PAGEDOWN] or b==JOY_BUTTON_DPAD_RIGHT:pick=mini(f.levels-1,pick+7)
		elif k in [KEY_HOME,KEY_G]:pick=0
		elif k==KEY_END:pick=f.levels-1
		elif event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:pick-=1
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:pick+=1
			elif event.button_index==MOUSE_BUTTON_LEFT:
				var row:=panel.point(event.position)
				if row>=0:ride(row)
				return true
		if panel.choose(pick):chime.trigger(Sound.CALL)
		return true
	if phase==RUN and confirm:
		# Keep the arrival cue, final deceleration and walk off the lift.
		time=maxf(time,duration+.364)
		return true
	if phase!=IDLE:return true
	if call_lift or (_near() and confirm):
		_show_directory()
		return true
	if level==0:return false
	if back:
		if upper.read_view:upper.read_view=false
		else:
			_show_directory()
			ride(0)
	elif confirm:upper.action(s)
	elif k==KEY_C or b==JOY_BUTTON_RIGHT_STICK:
		s.turn=.0
		s.peek=.0
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		s._look(event.relative*.006)
	elif k==KEY_F or b==JOY_BUTTON_RIGHT_SHOULDER:
		s.g.sound.let_rip(s.g,false)
	return true

func close()->void:
	if not unlocked:return
	chime.speed(.0)
	_passengers(false)
	phase=IDLE
	level=0
	upper.close()
	panel.hide()
	s.bar.show()
	landing.hide()
	tip.hide()
	fade.hide()
	hall.show()
	unlocked=false
	f={}
