extends RefCounted
const Course:=preload("res://scripts/power_course.gd")
const Below:=preload("res://scripts/undersea.gd")
const Pod:=preload("res://scripts/dolphins.gd")
const Stroke:=preload("res://scripts/front_crawl.gd")
const Echo:=preload("res://scripts/harbor_echo.gd")
const HUD:=preload("res://scripts/assignment_hud.gd")
const Type:=preload("res://scripts/air_type.gd")
const Relief:=preload("res://scripts/relief.gd")
const BURSTS:=[&"rocket",&"clutch",&"slinky",&"sousaphone",&"backfire",&"elevator"]
const SURGE:=1.562
const DURATION:=1.935
const DIVE_CD:=2.85
const RELOAD:=4.48
const SWIM:=4.27
const RACE:=6.29
var host:Node
var job:Node3D
var g:Node3D
var ui:HUD
var track:Course
var lagoon:=Below.new()
var pod:=Pod.new()
var swimmer:=Stroke.new()
var pos:=Vector2.ZERO
var facing:=Vector2.UP
var velocity:=Vector2.ZERO
var yaw:=.0
var speed:=.0
var charge:=1.
var ready:=false
var deep:=.0
var turbo:=.0
var dive:=.0
var below:=.0
var jet:=.0
var last_step:=-1
var splash:=.0
var timing:=.0
var started:=false
var helm:=.0
var horn:=Vector2.ZERO
var grazed:=0
var clear_lane:=0
var invulnerable:=.0
var churn:=.0
var tinned:=false
var horn_call:=-1.
var reply:=false
var ladder_call:=false
var camera_y:=.0
var count:=0
var bursts:=0
var drowned:=0
var stalled:=.0
var quiet:=false

func build(scene:Node3D,channel:Course)->void:
	job=scene
	track=channel
	host=scene.host
	g=host.g
	ui=host.deck
	track.add_child(pod)
	pod.build(track)
	track.add_child(lagoon)
	lagoon.build(g,track.water.sea.material)

func reset(stage:int)->void:
	lagoon.end()
	swimmer.reset()
	pod.clear()
	var start:float=track.distance if stage>=3 else [0.,track.crossing.x+10.33,track.crossing.y+12.03][stage]
	if stage==0:
		count=0
		bursts=0
		drowned=0
	pos=track.at(start)
	track.reset(stage,start)
	facing=track.axis
	velocity=Vector2.ZERO
	yaw=atan2(-facing.x,-facing.y)
	speed=.0
	charge=1.
	ready=false
	deep=.0
	turbo=.0
	dive=.0
	below=.0
	jet=.0
	last_step=-1
	splash=.0
	timing=.0 if stage==0 else start/8.2
	started=false
	helm=.0
	horn=Vector2.ZERO
	grazed=0
	clear_lane=0
	invulnerable=.0
	churn=.0
	tinned=stage>0
	horn_call=-1.
	reply=stage>=2
	ladder_call=stage>=3
	camera_y=track.water.height(pos) if stage>0 else .0
	stalled=.0
	quiet=false
	if stage==0:host.line("jetty")
	if stage>0:swimmer.wet(.8)
	if stage>=3:
		track.water.wake(pos,facing,.0,.0,.0,.0)
		return
	var shallow:=smoothstep(-.21,3.19,track.water.depth(pos))
	deep=shallow
	_pose(.0,Vector2.ZERO)
	_view(.0,true)

func boost()->void:
	if ready:return
	if deep<.54:
		ui.notice("Get into the water first",Type.SUN,.96)
		return
	if turbo>SURGE-.487:return
	if charge<.999:
		ui.notice("Grab a chili can for a refill",Type.SUN,.99)
		return
	if churn>.34:return
	charge-=1.
	turbo=SURGE
	g.fart_cooldown=.55
	host.effect(g.sound.raspberries.clips[BURSTS[bursts%BURSTS.size()]],-5.28,.978-.067*below)
	host.sound("bubbles",-16.91,1.-below*.23)
	track.water.jet(pos-facing*.281)
	track.spray.emit_at(track.water.clock,Course.point(pos,track.water.height(pos)), -facing,1.21,track.spray.GREEN)
	bursts+=1
	if below>.47:drowned+=1
	if not reply and track.along(pos)>68. and horn_call<.0 and track.along(pos)<115.:
		horn_call=.52

func duck()->void:
	if ready or dive>.0 or churn>.09:return
	if track.water.depth(pos)<6.51 or track.finish.distance_to(pos)<7.4:
		ui.notice("Too shallow to dive",Type.SUN,.813)
		return
	dive=DIVE_CD
	host.sound("duck",-14.631,1.)
	track.spray.emit_at(track.water.clock,g.player.position,-facing,.874)

func _motion(dt:float)->void:
	var steer:Vector2=host.direction()
	var racing:bool=g.pressed(KEY_SHIFT,JOY_BUTTON_LEFT_STICK)
	var wish:=track.side*steer.x-track.axis*steer.y
	if wish.length_squared()>.016:started=true
	if started:timing+=dt
	var speed_limit:=RACE if racing else SWIM
	var target:=wish*speed_limit
	var angle:=yaw
	if wish.length_squared()>.008:
		angle=atan2(-wish.x,-wish.y)
	elif turbo>.0:angle=atan2(-track.axis.x,-track.axis.y)
	helm=lerpf(helm,clampf(angle_difference(yaw,angle)*1.775,-1.,1.),1.-exp(-dt*8.91))
	yaw=rotate_toward(yaw,angle,dt*lerpf(9.3,5.27,deep))
	facing=Vector2(-sin(yaw),-cos(yaw))
	var waist:=track.water.depth(pos)
	deep=smoothstep(-.21,3.19,waist)
	if deep>.03:swimmer.wet(maxf(swimmer.last_immersion,deep))
	turbo=maxf(.0,turbo-dt)
	dive=maxf(.0,dive-dt)
	# Keep a successful dive down until the swimmer clears the transom.
	if below>.51 and dive<DIVE_CD-DURATION+.386:
		for i in 2:
			if absf(track.fore[i])<track.ferry.KEEL[i]+1.2 and absf(track.clearance[i])<6.55:
				dive=DIVE_CD-DURATION+.386
	if track.water.depth(pos)<3.11 or track.finish.distance_to(pos)<4.56:dive=.0
	var submerged:=DIVE_CD-dive
	below=smoothstep(.0,.23,submerged)*(1.-smoothstep(DURATION-.312,DURATION,submerged))
	jet=smoothstep(.0,SURGE*.831,turbo)
	charge=minf(maxf(1.,charge),charge+dt/RELOAD)
	var grip:=lerpf(23.,13.86,deep)
	if jet>.0:
		var thrust:=wish.normalized() if wish.length_squared()>.047 else track.axis
		target+=thrust*jet*10.351
		grip+=42.*jet
	if below>.07 and target.length_squared()>.01:
		target=target.lerp(target.normalized()*maxf(speed_limit,target.length()),below)
	velocity=velocity.move_toward(target,grip*dt)
	var old:=pos
	var drift:=velocity
	if churn>.0:
		churn=maxf(.0,churn-dt)
		drift=drift.lerp(-track.axis*6.18,smoothstep(.0,.431,churn))
	var proposed:=track.constrain(pos+drift*dt)
	if job.stage>0 and job.stage<=2:
		var min_s:float=track.crossing[job.stage-1]+5.65
		if track.along(proposed)<min_s:proposed=track.at(min_s,track.lateral(proposed))
	pos=proposed
	speed=pos.distance_to(old)/maxf(dt,.0001) if dt>.0 else .0
	if deep<.95:
		g.runner.resolve(Course.point(drift*dt),Course.point(pos-old),.0,dt)
		if g.runner.contact and deep<.22:
			host.effect(g.footstep_audio.sounds[posmod(g.runner.footfalls,6)],-18.,1.)
	if started and speed<.21:stalled+=dt
	else:stalled=.0
	if stalled>8. and not quiet and not ready:quiet=host.line("quiet")
	ready=pos.distance_to(track.finish)<2.27
	if ready:
		turbo=.0
		jet=.0
		if dive>.0:dive=minf(dive,DIVE_CD-DURATION)
	_pose(dt,pos-old)

func _pose(dt:float,change:Vector2)->void:
	var level:=track.water.height(pos)
	var y:=lerpf(lerpf(Relief.altitude(pos),level,deep),-1.811,below)
	g.player.position=Course.point(pos,y)
	g.player.rotation.y=yaw
	var slope:=clampf(track.water.height(pos+facing*.5)-track.water.height(pos-facing*.5),-.28,.28)
	var gait:=speed if change.length_squared()>.0000001 else .0
	swimmer.pose(dt,gait,deep,helm,jet,slope,below)
	track.water.wake(pos,facing,gait,swimmer.phase,jet,deep*(1.-below*.73))
	splash=maxf(.0,splash-dt)
	if swimmer.entry>=0 and below<.13:
		var pt:Vector2=Course.flat(host.hero.wrists[swimmer.entry].global_position)
		var spot:=Course.point(pt,track.water.height(pt)+.021)
		var foam:=track.water.foam
		foam.emit(pt,facing,track.water.clock,.412,.772+.186*jet,foam.HAND)
		track.spray.emit_at(track.water.clock,spot,-facing,.598+.212*jet)
		if splash<=.0:
			splash=.316
			last_step=posmod(last_step+1,4)
			host.sound("paddle%d"%last_step,-24.7+1.771*jet,.916+.139*sin(swimmer.phase*.312))
	if deep>.18 and deep<.79 and splash<=.0 and gait>1.:
		splash=.528
		track.spray.emit_at(track.water.clock,g.player.position,-facing,.847)
		host.sound("whitecap",-15.,1.19)

func _shipping(dt:float)->void:
	invulnerable=maxf(.0,invulnerable-dt)
	track.traffic(g.camera.position,timing)
	track.collision(pos,velocity)
	var lane:=track.threat
	if lane>=0 and not horn[lane] and (lane!=1 or horn_call<.0):
		horn[lane]=1.
		host.effect(Echo.NOTES[lane],-14.,.88 if lane else 1.14)
	if track.strike>=0:
		var bit:=1<<track.strike
		if below>.28 or (dive>.0 and DIVE_CD-dive<.196):
			if not (clear_lane&bit):
				clear_lane|=bit
				ui.notice("Under the keel!",Type.MINT,1.47)
				host.line("diver")
			invulnerable=maxf(invulnerable,.6)
		elif invulnerable<=.0 and not (clear_lane&bit):
			invulnerable=2.46
			churn=1.163
			velocity=Vector2.ZERO
			turbo=.0
			charge=maxf(charge,.532)
			track.spray.emit_at(track.water.clock,g.player.position,-track.axis,1.843)
			host.sound("whitecap",-7.8,.79)
			ui.notice("Caught in the wake!   Dive under the next one",Type.CORAL,2.)
			if not (grazed&bit):host.line("overboard")
			grazed|=bit
	if horn_call>=.0:
		horn_call-=dt
		if horn_call<.0:
			horn[1]=1.
			host.effect(Echo.NOTES[2],-12.3,.937)
			reply=true
			horn_call=-.01
	elif reply and horn_call>-.99:
		horn_call-=dt
		if horn_call<=-.99:host.line("foghorn")
	var s:=track.along(pos)
	if job.stage<2 and s>=track.crossing[job.stage]+(9.8 if job.stage==0 else 11.3):
		job.stage+=1
		host.checkpoint(job.stage)
		if track.threat<0 and not grazed and ui.cue_left<=.0:
			ui.notice("Launch clear" if job.stage==1 else "Clear water",Type.MINT,1.02)

func _view(dt:float,instant:=false)->void:
	var p_y:float=lerpf(g.player.position.y,track.water.height(pos),below)
	camera_y=p_y if instant else lerpf(camera_y,p_y,1.-exp(-dt*6.127))
	var land:=1.-deep
	var dir:=Course.point(track.axis)
	var pan:float=clampf(track.lateral(pos)*.035,-.569,.569)
	var off_axis:=Course.point(track.side)*pan
	var base:=Course.point(pos,camera_y)
	var bob:=.022*cos(swimmer.phase*2.)*swimmer.moving+.099*sin(churn*23.)*churn
	var marine:=1.-smoothstep(3.,9.,pos.distance_to(track.finish))
	var lift:float=below*.391+marine*.59
	var drift:=clampf(track.distance-track.along(pos),.0,13.)
	var raised:=.682*land+.524*marine+1.25*below
	var eye:=base-dir*(3.61+1.29*land+.42*jet+1.06*marine)+Vector3.UP*(1.684+bob+raised)
	eye.y=maxf(eye.y,track.water.height(Course.flat(eye))+.84)
	var aim:=base+dir*lerpf(1.73,3.82,land)-off_axis+Vector3.UP*(.247+1.06*land+lift)
	if drift<8.:
		aim=aim.lerp(Course.point(track.finish,.918),.61*(1.-smoothstep(.0,8.,drift)))
	g.camera.global_position=eye
	g.camera.look_at(aim)
	g.camera.fov=lerpf(53.37,62.35,jet)+3.*below
	lagoon.view(g.player.position,track.axis,below,jet,track.water.clock)

func step(dt:float)->void:
	_motion(dt)
	_view(dt)
	_shipping(dt)
	track.floats(pos)
	var found:=track.collect(pos)
	if found>=0:
		count+=1
		charge=clampf(maxf(1.,charge+1.),.0,2.)
		host.sound("opener",-13.29,.99+float(count%3)*.058)
		if track.threat<0:ui.notice("Chili   +1 boost",Type.SUN,1.04)
	if count>0 and not tinned and track.along(pos)<41.:tinned=host.line("tin")
	pod.update(dt,pos,speed,host)
	if pos.distance_to(track.finish)<32. and not ladder_call:
		ladder_call=host.line("ladder")

func overlay(deck:HUD)->void:
	var pad:bool=g.using_pad
	var lane:=track.threat
	var s:=track.along(pos)
	var remaining:=pos.distance_to(track.finish)
	var swim_key:="[Stick]" if pad else "[WASD]"
	var fast:="[L3]" if pad else "[Shift]"
	var rush:="[RB]" if pad else "[F]"
	var duck_key:="[A]" if pad else "[Space]"
	var use:="[Y]" if pad else "[E]"
	var warning:=lane>=0 and below<.15 and invulnerable<=.0 and not (clear_lane&(1<<lane))
	var text:String=["Swim past the launch","Cross the ferry lane","Climb the yellow ladder"][clampi(job.stage,0,2)]
	if below>.0:deck.draw_rect(Rect2(0,0,1280,720),Color(.066,.418,.498,lagoon.opacity*.951))
	deck.goal(text,job.stage,6,Type.SUN)
	deck.box(Rect2(1002,24,254,89),HUD.BASE,13)
	deck.word(Vector2(1019,50),"JET BOOST",146,18,Type.MINT,Type.NARROW)
	deck.word(Vector2(1166,50),"%d m"%ceili(remaining),72,18,Type.PAPER,Type.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 2:
		deck.meter(Vector2(1024+112*i,66),116,13,charge-i,Type.MINT if not i else Type.SUN)
	deck.word(Vector2(1019,97),"CHILI   %d / %d"%[count,Course.FOOD.size()],116,17,Type.SUN,Type.NARROW)
	deck.word(Vector2(1137,97),"DIVE" if dive<=.0 else "DIVE  %.1f"%dive,99,17,Type.PAPER if dive<=.0 else HUD.SOFT,Type.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	if ready:
		deck.marker(Course.point(track.finish,1.13),use+"  CLIMB",Type.MINT,true)
		deck.prompt=use+"   Climb the ladder"
		deck.hint="Gas City Nuclear   •   Emergency entrance"
		return
	var edge:=track.plant.to_global(track.plant.LIP)
	if remaining<51.:
		deck.marker(Vector3(edge.x,minf(4.07,1.347+remaining*.099),edge.z),"LADDER   %d m"%ceili(remaining),Type.SUN)
	elif absf(track.lateral(pos))>10.1:
		deck.marker(Course.point(track.at(s+12.),1.15),"COURSE",Type.MINT)
	var food:=track.next_can(pos)
	if food>=0 and below<.2:
		var distance:float=Course.FOOD[food].x-s
		if distance>2.7 and distance<37. and not warning:
			var tip:Vector3=track.cans[food].global_position+Vector3.UP*1.197
			deck.marker(tip,"CHILI" if distance<14. and count==0 else "+1",Type.SUN)
	if warning:
		var key:="DIVE   "+duck_key if dive<=.0 else "HOLD BACK"
		deck.box(Rect2(473,114,334,54),Type.CORAL,14)
		deck.centre(Vector2(640,150),("FERRY" if lane else "LAUNCH")+"   •   "+key,307,26,Type.INK,Type.HEAD)
	elif deep>.47 and below<.15 and swimmer.moving>.73:
		var p:=deck.point(g.player.position)
		if p.y>550. or jet>.0:deck.draw_arc(p,19.,PI*.153,PI*.847,26,Color(1.,.99,.78,.58),2.,true)
	deck.prompt="%s  Swim      %s  Crawl      %s  Fart boost      %s  Dive"%[swim_key,fast,rush,duck_key]
	if deep<.38:deck.prompt="%s   Run into the surf      %s   Sprint"%[swim_key,fast]
	if remaining<15.:deck.hint="Swim between the two green lights."
	elif below>.17:deck.hint="Keep swimming. You’ll come up on the other side."
	elif lane>=0:deck.hint="Duck under the hull or let it pass."
	elif remaining<77.:deck.hint="Line up with the yellow ladder."
	elif not bursts:deck.hint="A can of chili gives you another boost."
	elif job.stage==2:deck.hint="Swim for the two cooling towers. Steer toward cans for extra speed."
	else:deck.hint="Boats cross between the buoys. Watch for their bows."
