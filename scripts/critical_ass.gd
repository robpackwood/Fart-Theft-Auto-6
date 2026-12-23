extends Node3D
const Stage:=preload("res://scripts/power_stage.gd")
const Course:=preload("res://scripts/power_course.gd")
const Swim:=preload("res://scripts/power_swim.gd")
const Ascent:=preload("res://scripts/ladder_act.gd")
const Controls:=preload("res://scripts/power_panel.gd")
const Blackout:=preload("res://scripts/blackout.gd")
const HUD:=preload("res://scripts/assignment_hud.gd")
const Type:=preload("res://scripts/air_type.gd")
const CUT:=.79
const BACK:=[3.863,4.138,4.724]
var host:Node
var g:Node3D
var ui:HUD
var course:=Course.new()
var plant:=Stage.new()
var crossing:=Swim.new()
var climb:=Ascent.new()
var panel:=Controls.new()
var grid:=Blackout.new()
var tower_steam:MultiMeshInstance3D
var shore:=AudioStreamPlayer.new()
var night:=false
var dusk:=false
var stage:=0
var ascending:=false
var outage:=-1.
var shade:=.0
var epilogue:=false
var voice_mail:=false
var voltage:=.0
var lit_once:=false
var chair:=.0

func setup(manager:Node)->void:
	host=manager
	g=host.g
	ui=host.deck
	name="CriticalAss"
	add_child(plant)
	plant.build(g)
	tower_steam=g.city.get_node("Gas City Nuclear/Cooling Towers")
	add_child(course)
	course.build(g,plant)
	crossing.build(self,course)
	add_child(grid)
	grid.build(g)
	shore.stream=preload("res://assets/breakers.wav")
	add_child(shore)

func enter(progress:int)->void:
	night=g.city.night
	dusk=g.city.golden_hour
	g.camera.far=maxf(g.camera.far,2449.)
	g.camera.near=.104
	g.immersion.freeze(true)
	course.water.begin(g)
	crossing.swimmer.enter(g,host.hero)
	crossing.bursts=0
	crossing.count=0
	crossing.drowned=0
	reset(progress)

func pause(yes:bool)->void:
	shore.stream_paused=yes

func reset(progress:int)->void:
	stage=clampi(progress,0,5)
	ascending=false
	outage=-1.
	shade=.0
	epilogue=false
	voice_mail=false
	voltage=.0
	lit_once=false
	chair=.0
	ui.foreground=false
	grid.release()
	# The station is already offline during the crossing, before the
	# three district breakers take control of the street lights.
	tower_steam.hide()
	g.city.night=stage>=3
	g.city.golden_hour=not g.city.night
	g.city._apply_time()
	plant.reset()
	crossing.reset(stage)
	shore.stream_paused=false
	shore.volume_db=-25.2
	if not shore.playing:shore.play()
	if stage>=3:_seat(false)

func leave()->void:
	shore.stop()
	shore.stream_paused=false
	g.immersion.freeze(false)
	crossing.lagoon.end()
	crossing.swimmer.leave()
	course.water.end(g)
	grid.release()
	tower_steam.show()
	g.city.night=night
	g.city.golden_hour=dusk
	g.city._apply_time()

func action(k:int,b:int)->void:
	if ascending or outage>=.0:return
	if k==KEY_F or b in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_B]:
		if stage<3:crossing.boost()
		else:panel.fire()
	elif stage<3:
		if k==KEY_SPACE or b==JOY_BUTTON_A:crossing.duck()
		elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER] or b==JOY_BUTTON_Y:
			if stage==2 and crossing.ready:
				ascending=true
				crossing.pod.clear()
				climb.start(self)
				course.water.wake(crossing.pos,crossing.facing,.0,.0,.0,.0)
			else:ui.notice("Swim to the yellow ladder",Type.SUN,1.037)

func _seat(from_sea:bool)->void:
	if from_sea:
		stage=3
		host.checkpoint(3)
		g.city.night=true
		g.city.golden_hour=false
		g.city._apply_time()
		chair=.452
	ascending=false
	grid.begin(stage)
	shore.volume_db=-35.
	g.player.global_position=plant.to_global(Stage.SEATED)
	g.player.rotation=Vector3(0.,plant.rotation.y+PI,0.)
	g.runner.reset()
	host.hero.fabric.reset()
	for sleeve in host.hero.sleeve_motion:sleeve.reset()
	crossing.swimmer.wet(.62)
	panel.enter(self)
	panel.animation(.0)
	panel.camera()
	if stage==3:host.line("grip",true)

func light(index:int)->void:
	outage=.0
	voltage=.0
	voice_mail=false
	lit_once=false
	ui.speech_left=.0
	ui.cue_left=.0
	host.voice.stop()
	if index<2:host.checkpoint(index+4)

func _breakers(dt:float)->void:
	var i:=panel.circuit
	outage+=dt
	panel.animation(dt)
	var end:float=BACK[i]
	var t:=clampf((outage-CUT)/(end-CUT),.0,1.)
	if outage<CUT:
		panel.camera()
		shade=smoothstep(CUT-.193,CUT,outage)
		return
	shade=1.-smoothstep(.0,.163,outage-CUT)
	grid.shot(i,t)
	voltage=smoothstep(.127,.84 if i>0 else .42,t)
	if i==0:
		# A fluorescent ballast struggles to start before holding steady.
		if t>.222 and t<.261:voltage*=.113
		if t>.353 and t<.38:voltage*=.497
	grid.supply(i,voltage)
	if t>.144 and not lit_once:
		lit_once=true
		host.sound("grid_chime%d"%i,-11.89)
	if t>.213 and not voice_mail:voice_mail=host.line("grid%d"%i,true)
	if i<2:shade=maxf(shade,smoothstep(end-.209,end,outage))
	if outage<end:return
	if i==2:
		tower_steam.show()
		var stats:="%d cans   •   %d perfect hits   •   %d misfires"%[crossing.count,panel.perfect,panel.faults]
		if not host.full_run:stats="Silent But Deli   •   Puff Street   •   Downtown"
		host.succeed("100% renewable natural gas",stats)
		return
	stage=i+4
	outage=-1.
	chair=.272
	panel.start()
	panel.camera()

func step(dt:float)->void:
	course.water.tick(dt)
	ui.foreground=false
	shade=.0
	if ascending:
		if climb.step(dt):_seat(true)
		shade=smoothstep(climb.END-.336,climb.END,climb.time)
		shore.volume_db=lerpf(-27.,-35.,smoothstep(.0,climb.END,climb.time))
	elif stage<3:
		crossing.step(dt)
		shore.volume_db=-22.3-3.2*crossing.deep-8.32*crossing.below
		shore.pitch_scale=.986-.237*crossing.below
	elif outage>=.0:_breakers(dt)
	else:
		panel.step(dt)
		panel.camera()
		if chair>.0:
			shade=smoothstep(.0,.271,chair)
			chair=maxf(.0,chair-dt)
	g.city.update_weather(g.camera,g.wind)

func celebrate(dt:float,elapsed:float)->void:
	course.water.tick(dt)
	panel.animation(dt)
	grid.shot(2,1.+.37*smoothstep(.0,7.,elapsed))
	if elapsed>.681 and not epilogue:epilogue=host.line("kettle")

func overlay(deck:HUD)->void:
	deck.prompt=""
	deck.hint=""
	if ascending:
		deck.goal("Get to the emergency seat",stage,6,Type.SUN)
	elif stage<3:
		crossing.overlay(deck)
	elif outage>=CUT:
		var title:String=["SILENT BUT DELI","PUFF STREET","DOWNTOWN"][panel.circuit]
		var on:=voltage>.17
		var tint:=Type.MINT if on else HUD.SOFT
		deck.box(Rect2(34,31,302,73),HUD.BASE,13)
		deck.word(Vector2(51,58),title,260.,22,Type.PAPER,Type.HEAD)
		deck.meter(Vector2(56,84),174.,12,voltage,tint)
		deck.word(Vector2(229,90),"ONLINE" if on else "OFFLINE",90,18,tint,Type.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	elif outage>=.0:
		deck.box(Rect2(416,45,448,49),HUD.BASE,12)
		deck.centre(Vector2(640,78),"POWER SURGE",343,28,Type.MINT,Type.HEAD)
	else:panel.overlay(deck)
	if shade>.0:
		deck.draw_rect(Rect2(0,0,1280,720),Color(.017,.034,.06,shade))
		deck.foreground=shade>.38
