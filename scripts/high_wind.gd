extends RefCounted

# The park clock drives the carriage. A short fade bridges the handoff
# to the next seat as it crosses the bottom of its arc.
const T:=preload("res://scripts/air_type.gd")
const Change:=preload("res://scripts/story_change.gd")
const INK:=Color("071126ed")
const ZONE:=.052
var g:Node3D
var park:Node3D
var active:=false
var seated:=false
var view:=0
var yaw:=.0
var tilt:=-.12
var dragging:=false
var rider:Node3D
var seat:MeshInstance3D
var elapsed:=.0
var won:=false
var result:=""
var note:=""
var note_time:=.0
var cooldown:=.0
var swing:=.0
var velocity:=.0
var exit_fade:=-1.
var panel:Panel
var sign:Label
var layer:=CanvasLayer.new()
var wipe:ColorRect
var cue:Label
var controls:Label
var message:Label
var marker:Panel
var altitude:Label
var readout:Panel

func setup(site:Node3D)->void:
	park=site
	g=park.g
	rider=g.player.get_meta("cartoon_hero")
	park.add_child(layer)
	layer.layer=43
	layer.name="HighWind"
	layer.hide()
	panel=T.frame(g.game_interface.gameplay,Rect2(368,523,544,49),INK,14,1,T.SUN)
	sign=T.label(panel,"",Rect2(0,0,544,49),20,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	panel.hide()
	readout=T.frame(layer,Rect2(29,27,302,110),INK,16,1,Color("798fb76b"))
	T.label(readout,"HIGH WIND",Rect2(19,6,173,42),24,T.SUN,T.HEAD)
	altitude=T.label(readout,"",Rect2(130,8,151,36),17,T.MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	T.frame(readout,Rect2(19,53,264,10),Color("3a485f"),5)
	T.frame(readout,Rect2(19+264*(.5-ZONE),53,528*ZONE,10),T.MINT,5)
	marker=T.frame(readout,Rect2(14,46,10,24),T.PAPER,5,2,T.INK)
	cue=T.label(readout,"",Rect2(19,71,266,31),17,T.PAPER,T.BOLD)
	var bar:=T.frame(layer,Rect2(264,643,752,52),INK,18,1,Color("7189b96b"))
	controls=T.label(bar,"",Rect2(.0,.0,752,51),19,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	message=T.label(layer,"",Rect2(80,576,1120,51),24,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	message.add_theme_constant_override("outline_size",8)
	message.add_theme_color_override("font_outline_color",T.INK)
	wipe=ColorRect.new()
	wipe.color=T.INK
	wipe.size=Vector2(1280,720)
	wipe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(wipe)

func close()->bool:
	return g.campaign.live and not active and not g.current_car and not g.runner.flight and not g.paused and g.campaign.logbook.active=="" and g.player.position.distance_squared_to(park.DESK)<3.25

func hint()->void:
	panel.visible=close()
	if not panel.visible:return
	var reason:=Change.blocking(g)
	sign.text="High Wind    /    "+(("[Y]" if g.using_pad else "[E]")+"  Ride the wheel free" if reason=="" else reason)

func enter()->bool:
	if not close():return false
	var reason:=Change.blocking(g)
	if reason!="":
		g.message(reason,2.)
		return true
	# Pick a seat at least one fade away. Keep moving during boarding.
	var spacing:float=park.CYCLE/park.pods.size()
	var t:float=fposmod(park.age,park.CYCLE)
	var next:=ceili((t+.37)/spacing)
	seat=park.pods[posmod(-next,park.pods.size())]
	elapsed=t-spacing*next
	seated=false
	active=true
	won=false
	exit_fade=-1.
	cooldown=.0
	swing=.0
	velocity=.0
	dragging=false
	view=0
	yaw=.0
	tilt=-.117
	note_time=.0
	panel.hide()
	g.street_guide.cancel()
	g.pranks.clear()
	g.reset_jump()
	g.game_interface.gameplay.hide()
	g.sound.suspend()
	g.pursuit.pause(true)
	g.campaign.nearby=false
	g.city.freight_yard.listen_to_fan(g.player.position,true)
	g.city.listen_to_fountains(g.player.position,true)
	g.city.signals.listen(g.player.position,true)
	g.fart_cooldown=.0
	wipe.modulate.a=.0
	layer.show()
	_refresh()
	return true

func leave()->void:
	if not active:return
	active=false
	seated=false
	layer.hide()
	g.game_interface.gameplay.show()
	g.player.transform=Transform3D(Basis(Vector3.UP,PI),park.DESK)
	g.player.show()
	g.player.get_meta("actor_shadow").show()
	g.reset_jump()
	rider._pose(.0)
	g.camera_subject=null
	g._center_view()
	g.camera_shake=.0
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
	hint()
	if won:g.message("HIGH WIND   /   "+result,2.8)

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		dragging=event.pressed
		return
	if event is InputEventMouseMotion:
		if dragging:_look(event.relative.x*.0041,event.relative.y*.0032)
		return
	var key:=KEY_NONE
	var button:=JOY_BUTTON_INVALID
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	elif event is InputEventJoypadButton and event.pressed:button=event.button_index
	else:return
	if key==KEY_ESCAPE or button==JOY_BUTTON_START:
		dragging=false
		g._toggle_pause()
	elif key in [KEY_G,KEY_E] or button in [JOY_BUTTON_Y,JOY_BUTTON_B]:
		if exit_fade<.0:exit_fade=.0
	elif seated and exit_fade<.0:
		if key==KEY_C or button==JOY_BUTTON_RIGHT_STICK:
			view=(view+1)%3
			yaw=.0
			tilt=-.117 if view==0 else .0
		elif key==KEY_F or button==JOY_BUTTON_RIGHT_SHOULDER:toot()

func _look(x:float,y:float)->void:
	var limit:float=[1.87,.58,.41][view]
	yaw=clampf(yaw-x,-limit,limit)
	tilt=clampf(tilt-y,-.681 if view==0 else -.224,.525 if view==0 else .253)

func green()->bool:
	return absf(elapsed/park.CYCLE-.5)<=ZONE

func toot()->void:
	if cooldown>.0:return
	if g.gas<8.:
		note="Out of gas. Snacks at any tent are $2."
		note_time=2.
		return
	g.gas-=8.
	g.sound.let_rip(g,false)
	velocity+=.617 if swing<.0 else -.617
	cooldown=.82
	var puff:Node3D=g.acquire_cloud()
	puff.visual_only=true
	puff.position=seat.to_global(Vector3(.35,-1.82,.071))
	puff.strength=.67
	puff.scale=Vector3.ONE*.641
	puff.release_velocity=Vector3(1.92,.0,1.14)
	puff.drift(.0,Vector3.ZERO,g.city,g.camera)
	if not won and green():
		won=true
		result="Bean paste +1" if g.wallet.order(0,1,"") else "Perfect pitch!"
		g.score+=125
		g.sound.token(4)
		g.sound.events.cue(&"ovation",park.DESK,-16.)
		note="You broke wind at 16 metres.   /   "+result+"   •   +125"
		note_time=3.92
	elif not won:
		note="Too soon! Try again in the green." if elapsed<park.CYCLE*.5 else "You missed the peak by a squeak."
		note_time=1.71

func _refresh()->void:
	controls.text="Right stick   Look        R3   Camera        RB   Fart        Y   Get off" if g.using_pad else "Right drag   Look        C   Camera        F   Fart        E   Get off"
	readout.visible=seated
	message.visible=not seated or note_time>.0
	if not seated:
		message.text="Next basket    /    "+str(ceili(maxf(.0,-elapsed)))+" s"
		return
	if note_time>.0:message.text=note
	var action:="[RB]" if g.using_pad else "[F]"
	altitude.text="%.1f m    /    %d%% gas"%[seat.global_position.y-.69,roundi(g.gas)]
	marker.position.x=14.+264.*clampf(elapsed/park.CYCLE,.0,1.)
	cue.text="Perfect pitch!   /   +125" if won else action+"   Fart now!" if green() else "Next ride is free" if elapsed>park.CYCLE*.5 else "Fart in green for bean paste"
	cue.add_theme_color_override("font_color",T.MINT if green() or won else T.PAPER)

func _place(dt:float)->void:
	# Damped pendulum driven by the passenger. Base sway is supplied by
	# the wheel each frame. Keep the rider and camera in the same space.
	for i in maxi(1,ceili(dt*90.)):
		var h:=dt/maxi(1,ceili(dt*90.))
		velocity-=h*(11.72*sin(swing)+1.01*velocity)
		swing=clampf(swing+velocity*h,-.275,.275)
	seat.rotation.z+=swing
	g.player.transform=seat.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,-1.388-rider.HIP,-.288))
	rider.position=Vector3.ZERO
	g.player.visible=view!=0
	var beat:=.82-cooldown
	var kick:=smoothstep(.0,.12,beat)*(1.-smoothstep(.128,.578,beat))
	var turn:=yaw if view==0 else yaw*.87 if view==2 else .43*sin(elapsed*.724)
	rider.ride_pose(dt,turn,tilt,seat.rotation.z,kick)
	var cam:Camera3D=g.camera
	var eye:=seat.to_global(Vector3(.0,-.683,.119))
	if view==0:
		var gaze:=Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))
		cam.position=eye
		cam.look_at(eye+gaze)
		cam.rotate_object_local(Vector3.BACK,seat.rotation.z*-.486)
		cam.fov=70.
	elif view==1:
		var offset:=Vector3(sin(yaw),-sin(tilt),cos(yaw))*4.05
		cam.position=seat.global_position+offset+Vector3.DOWN*.525
		cam.look_at(seat.global_position+Vector3.DOWN*.963)
		cam.fov=43.
	else:
		var target:Vector3=rider.head.global_position+Vector3.UP*.042
		cam.position=seat.to_global(Vector3(-yaw,-.696-tilt,.503))
		cam.look_at(target)
		cam.fov=49.

func tick(dt:float)->void:
	elapsed+=dt
	cooldown=maxf(.0,cooldown-dt)
	note_time=maxf(.0,note_time-dt)
	if exit_fade>=.0:
		exit_fade+=dt
		if exit_fade>=.341:
			leave()
			return
	elif elapsed>=park.CYCLE:
		leave()
		return
	wipe.modulate.a=maxf(smoothstep(.0,.326,exit_fade),maxf(1.-smoothstep(.0,.343,absf(elapsed)),smoothstep(park.CYCLE-.34,park.CYCLE,elapsed)))
	if elapsed>=.0:
		seated=true
		g.player.get_meta("actor_shadow").hide()
		_look(g.axis(JOY_AXIS_RIGHT_X)*dt*2.31,g.axis(JOY_AXIS_RIGHT_Y)*dt*1.53)
		_place(dt)
	_refresh()
