extends Node3D
const Plan:=preload("res://scripts/heist_floor.gd")
const Watch:=preload("res://scripts/heist_watch.gd")
const House:=preload("res://scripts/heist_set.gd")
const HUD:=preload("res://scripts/assignment_hud.gd")
const T:=HUD.T
const MOVES:=["Steal the deli tip jar","Lift the cash roll","Swipe the cuckoo clock","Slip out the front door"]
const THINGS:=["TIP JAR","CASH ROLL","GOLD CLOCK","FRONT DOOR"]
const PICKUPS:=["jar","roll","clock"]
const SPAWN:=[Plan.START,Vector2(-6.48,-3.98),Vector2(6.87,-3.21),Vector2(1.54,-4.56)]
const MUFFLE:=2.11
const RING_TIME:=1.29
const BURSTS:=[&"zipper",&"plumbing",&"question",&"apology",&"false_start",&"molar",&"counter",&"drain",&"hiccups"]
const PORTIONS:=[7.4,6.81,6.29,7.03,5.92,6.43]
var host:Node
var g:Node3D
var hero:Node3D
var ui:HUD
var map:=Plan.new()
var house:=House.new()
var people:Array[Watch]=[]
var pos:=Plan.START
var speed:=Vector2.ZERO
var heading:=.0
var stage:=0
var time:=.0
var grace:=.0
var gas_left:=.0
var pressure:=.0
var portion:=.0
var cycle:=0
var running:=false
var wave:=.0
var quiet:=false
var origin:=Vector2.ZERO
var radius:=.0
var puff_at:=Vector2.ZERO
var chime:=.0
var busted:=.0
var alarm:=-1
var theft:=.0
var stealing:=-1
var flinch:=.0
var lens:=Vector2.ZERO
var pulled_from:=Transform3D.IDENTITY
var doorway:=Vector2.ZERO
var survey:=.0
var intro:=1.
var counts:=Vector3i.ZERO
var restarts:=0
var mouths:=0
var answered:=0
var queued:=""
var after:=.0
var booking:=.0
var moving_lips:=false
var moved:=false
var warning:=2
var heard:=false
var heard_bird:=false

func setup(manager:Node)->void:
	host=manager
	g=host.g
	ui=host.deck
	name="BreakingWind"
	position=Vector3(0,-314.,0)
	add_child(house)
	house.build(g,map)
	for i in 2:people.append(Watch.new(map,i))

func enter(progress:int)->void:
	hero=host.hero
	host.isolate(House.LAYER)
	g.camera.environment=house.room_env
	g.camera.fov=39.
	g.camera.near=.17
	g.camera.far=66.
	counts=Vector3i.ZERO
	restarts=0
	mouths=0
	answered=0
	heard_bird=false
	reset(progress)

func reset(progress:int)->void:
	stage=clampi(progress,0,3)
	if stage==0:counts=Vector3i.ZERO
	pos=SPAWN[stage]
	speed=Vector2.ZERO
	heading=[.0,PI*.87,-.64,PI][stage]
	time=.0
	grace=2.35 if stage else 1.42
	gas_left=.0
	cycle=0
	portion=PORTIONS[0]
	pressure=.0
	chime=2.67
	busted=.0
	alarm=-1
	stealing=-1
	theft=.0
	flinch=.0
	lens=pos
	survey=.0
	intro=1. if stage==0 else .0
	wave=.0
	moving_lips=false
	moved=false
	running=false
	queued=""
	after=.0
	booking=.0
	warning=2
	heard=false
	ui.reset()
	g.fart_cooldown=.0
	g.runner.reset()
	hero.fabric.reset()
	hero.speed=.0
	hero.position=Vector3.ZERO
	hero.rotation=Vector3.ZERO
	for person in people:person.reset()
	for i in 3:
		house.loot[i].position=house.places[i]
		house.loot[i].scale=Vector3.ONE
		house.loot[i].rotation=Vector3.ZERO
		house.loot[i].visible=i>=stage
	if stage==0 and restarts==0:
		host.line("beans")
		host.sound("latch",-12.)
	elif stage>0:ui.notice("Back inside  •  %d of 3 in the bag"%stage,T.MINT,1.8)
	restarts+=1
	_place(.0)
	_camera(.0,true)

func leave()->void:
	queued=""
	hero.clench(.0)
	hero.rotation=Vector3.ZERO
	hero.position=Vector3.ZERO

func pause(_yes:bool)->void:
	pass

func _can_reach()->bool:
	if pos.distance_to(Plan.TARGETS[stage])>1.449:return false
	for wall:Rect2 in Plan.WALLS:
		if map.intercept(pos,Plan.TARGETS[stage]-pos,wall)<1.:return false
	return true

func _cover()->int:
	for i in 2:
		if pos.distance_squared_to(Plan.COVER[i])<MUFFLE*MUFFLE:return i
	return -1

func action(k:int,b:int)->void:
	if busted>.0:
		if busted<2.84 and (k in [KEY_ENTER,KEY_E,KEY_SPACE] or b in [JOY_BUTTON_A,JOY_BUTTON_Y]):host.retry()
		return
	if stealing>=0:return
	if k==KEY_F or b in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_B]:
		if pressure>.189 and gas_left<=.19:_burst(false)
		else:ui.notice("Give it a second.",T.SUN,.93)
	if k in [KEY_E,KEY_ENTER] or b==JOY_BUTTON_Y:
		if not _can_reach():
			ui.notice("Move closer to the "+THINGS[stage].to_lower(),T.SUN,1.16)
			return
		if stage==3:
			host.sound("latch",-7.,.81)
			pulled_from=g.camera.global_transform
			doorway=pos
			var stat:="Perfect getaway" if counts.z==0 and host.full_run else "%d close calls"%counts.z
			host.succeed("Time well stolen","%s   •   %d farts masked"%[stat,counts.y])
			queued=""
			return
		stealing=stage
		theft=.0
		speed=Vector2.ZERO
		host.sound(["coins","notes","spring"][stage],-9.)

func _noise(p:Vector2,reach:float,masked:bool)->int:
	origin=p
	radius=reach
	wave=RING_TIME
	quiet=masked
	var closest:=-1
	var score:=INF
	if not masked:
		for person in people:
			if person.hear(p,reach):
				var dist:=person.at.distance_to(p)
				if dist<score:
					closest=person.number
					score=dist
	return closest

func _queue(key:String,delay:float)->void:
	queued=key
	after=delay

func _dialog(dt:float)->void:
	booking=maxf(.0,booking-dt)
	if queued=="":return
	after-=dt
	if after<.0 and not host.voice.playing and ui.speech_left<=.0:
		host.line(queued)
		var last:=queued
		queued=""
		if last.begins_with("rita") and last.right(1).to_int()<5:_queue("ed"+last.right(1),.34)
		elif last.begins_with("ed") and last.right(1).to_int()>=5:_queue("rita"+last.right(1),.32)
		booking=4.2

func _burst(forced:bool)->void:
	var cover:=_cover()
	var identity:StringName=BURSTS[posmod(counts.x,BURSTS.size())]
	var gain:=-13. if cover>=0 else -6.
	if not forced and pressure<.38:identity=&"pip" if counts.x%2 else &"flub"
	host.effect(g.sound.raspberries.clips[identity],gain,1.+.032*sin(cycle*2.3))
	counts.x+=1
	gas_left=1.24
	g.fart_cooldown=.55
	puff_at=pos+Vector2(sin(heading),cos(heading))*.32
	var nearby:=_noise(pos,1.67 if cover>=0 else 3.73+pressure*2.79,cover>=0)
	pressure=.0
	cycle+=1
	portion=PORTIONS[cycle%PORTIONS.size()]
	warning=2
	heard=nearby>=0
	if cover>=0:
		counts.y+=1
		ui.notice("Covered by the "+["washer","TV"][cover],HUD.COOL,1.42)
		host.sound("spin" if cover==0 else "quiz",-11.)
		if booking<=.0 and queued=="":_queue("washer" if cover==0 else "television",.57)
	elif counts.x==1 and restarts==1:
		_queue("first",.628)
	elif nearby>=0 and booking<=.0 and queued=="" and ui.speech_left<=.0:
		var pair:=mouths%5 if nearby==0 else 5+answered%3
		if nearby==0:mouths+=1
		else:answered+=1
		_queue(("rita" if nearby==0 else "ed")+str(pair),.62)
		booking=5.18
		return
	elif nearby<0:ui.notice("Nobody heard it.",T.MINT,1.12)

func _snatch(dt:float)->void:
	theft+=dt
	var item:=house.loot[stealing]
	var q:Vector2=Plan.TARGETS[stealing]-pos
	heading=rotate_toward(heading,atan2(-q.x,-q.y),dt*11.)
	var reach:=smoothstep(.12,.486,theft)
	var pocket:=smoothstep(.496,.73,theft)
	var scale_at:=.191 if stealing==2 else .83
	var hand:=House.floor_at(pos+q.normalized()*.427,1.15-.071*reach-.36*pocket)
	item.position=house.places[stealing].lerp(hand,reach)+Vector3.UP*sin(reach*PI)*.182
	item.rotation.y=lerp_angle(.0,heading,reach)
	item.scale=Vector3.ONE*maxf(.013,lerpf(1.,scale_at,reach)*(1.-pocket))
	if theft<.73:return
	item.hide()
	stealing=-1
	stage+=1
	host.checkpoint(stage)
	if stage==3:
		chime=2.64
		if queued=="" and ui.speech_left<.667:_queue("clock",.04)
	elif booking<=.0:_queue(PICKUPS[stage-1],.17)
	ui.notice(["Tips recovered","Cash in the bag","Clock ticking"][stage-1],T.MINT,1.28)

func pressure_rate()->float:
	return (1.36 if running else 1.)*lerpf(1.24,1.,g.preparation())*(.7 if g.wallet.has_kit("laundry") else 1.)

func _pressure_clock(dt:float)->void:
	pressure+=dt*pressure_rate()/portion
	if pressure>=1.:_burst(true)
	elif warning>0 and pressure>1.-.133*warning:
		host.sound("growl",-16. if warning==2 else -12.,.87 if warning==2 else 1.183)
		warning-=1
	if stage!=3:return
	chime-=dt
	if chime>.0:return
	chime=4.19
	host.sound("cuckoo",-6.)
	var caller:=_noise(pos,5.67,false)
	if not heard_bird:
		if queued=="":_queue("bird",.59)
		heard_bird=true
	elif caller>=0:ui.notice("They heard the bird.",T.SUN,1.33)

func _walk(dt:float)->void:
	var was:=pos
	var direction:Vector2=host.direction()
	running=g.prepare_sprint(direction if stealing<0 else Vector2.ZERO,dt)
	if stealing>=0:
		_snatch(dt)
	else:
		var velocity:=direction*(4.02 if running else 2.371)
		speed=speed.move_toward(velocity,(17.9 if velocity.length_squared()>.01 else 25.8)*dt)
		if speed.length_squared()>.03:
			heading=rotate_toward(heading,atan2(-speed.x,-speed.y),dt*11.8)
			moved=true
		pos=map.slide(pos,speed*dt)
	var displacement:=House.floor_at(pos-was,.0)
	if running:host.sprint(displacement.length(),dt)
	g.runner.resolve(House.floor_at(speed*dt,.0),displacement,.0,dt)
	if g.runner.contact:
		var hard:=pos.x<-2.6
		var take:int=posmod(g.runner.footfalls*5,6)
		host.effect(g.footstep_audio.sounds[(24 if hard else 0)+take],-21.5 if running else -28.,.97 if g.runner.left else .92)

func _place(dt:float)->void:
	g.player.global_position=to_global(House.floor_at(pos,.022))
	g.player.rotation=Vector3(.0,heading,.0)
	hero.heading=heading
	hero.turn=.0
	hero.clock+=dt
	hero.stride=g.runner.phase
	hero.speed=move_toward(hero.speed,g.runner.speed/g.runner.RUN,dt*3.4)
	var kick:=smoothstep(.67,1.1,gas_left)*(1.-smoothstep(1.1,1.24,gas_left))
	hero._pose(kick)
	var sneaking:=1.-smoothstep(.19,.51,hero.speed)
	var reach:=smoothstep(.0,.244,theft)*(1.-smoothstep(.53,.73,theft)) if stealing>=0 else .0
	hero.body.rotation.x-=.141*sneaking+.125*reach
	hero.head.rotation.x+=.162*sneaking-.24*reach
	hero.body.rotation.z+=.118*flinch
	hero.head.rotation.y+=sin(time*4.37)*.184*sneaking
	hero._waist()
	for i in 2:
		if reach>.0:
			var goal:=Vector3(-.131 if i==0 else .131,.23,-.564)
			hero._guard(i,float(i*2-1),reach,.0,.0,.0,.0,goal)
		elif sneaking>.0:
			hero.elbows[i].rotation.x+=.291*sneaking
		hero._bend(hero.sleeves[i],hero.elbows[i])
	house.paint(self)

func _camera(dt:float,snap:=false)->void:
	var overview:bool=g.pressed(KEY_SPACE,JOY_BUTTON_A)
	survey=move_toward(survey,1. if overview else .0,dt*2.76)
	var focus:=Vector2(pos.x*.741,pos.y*.718)+speed*.138
	if alarm>=0:focus=pos.lerp(people[alarm].at,.389)
	if time>.55 or moved:intro=move_toward(intro,.0,dt*(1.27 if moved else .662))
	var amount:=smoothstep(.0,1.,maxf(intro,survey))
	focus=focus.lerp(Vector2(.0,1.08 if ui.speech_left>.0 else .502),amount)
	var ease:=1. if snap else 1.-exp(-dt*6.32)
	lens=lens.lerp(focus,ease)
	var at:=to_global(House.floor_at(lens,.52))
	var tilt:=lerpf(51.5,68.,amount)-flinch*11.
	var zoom:=lerpf(12.57,21.6,amount)-flinch*4.8
	g.camera.global_position=at+Vector3(.0,sin(deg_to_rad(tilt)),cos(deg_to_rad(tilt)))*zoom
	g.camera.look_at(at)

func _caught(number:int)->void:
	alarm=number
	queued=""
	counts.z+=1
	host.full_run=false
	g.campaign.logbook.loss("heist")
	ui.cue_left=.0
	host.sound("busted",-11.)
	var key:="caught_r" if number==0 else "caught_e"
	var response:="caught_bird" if stage==3 else key+str((int(g.campaign.logbook.failed.get("heist",1))-1)%2)
	if ui.speech_left>.0:
		# If we interrupt a joke, let its last beat land. Drop the response
		# when a longer thought is still playing. The visual cue is instant.
		if ui.speech_left<.984:_queue(response,.17)
	else:host.line(response,true)
	busted=maxf(3.42,ui.speech_left+.34)

func step(dt:float)->void:
	time+=dt
	gas_left=maxf(.0,gas_left-dt)
	wave=maxf(.0,wave-dt)
	grace=maxf(.0,grace-dt)
	if busted>.0:
		if queued!="":
			_dialog(dt)
			if queued=="":busted=maxf(busted,ui.speech_left+.34)
		busted-=dt
		flinch=move_toward(flinch,1.,dt*2.72)
		if busted<=.0:
			host.retry()
			return
	else:
		_walk(dt)
		_pressure_clock(dt)
		_dialog(dt)
		for person in people:
			if person.tick(dt,pos,grace>.0,running):
				_caught(person.number)
				break
			if person.glancing:host.sound("tension",-15.,1.-.11*person.number)
	_place(dt)
	_camera(dt)
	_prompts()

func celebrate(dt:float,elapsed:float)->void:
	time+=dt
	if not moving_lips and elapsed>.29 and elapsed<2.22 and ui.speech_left<=.0:
		moving_lips=host.line("exit")
	gas_left=maxf(.0,gas_left-dt)
	wave=maxf(.0,wave-dt)
	var old:=pos
	var path:=smoothstep(.0,2.29,elapsed)
	pos.x=doorway.x*(1.-smoothstep(.0,.73,elapsed))
	pos.y=lerpf(doorway.y,8.156,path)
	var delta:=House.floor_at(pos-old,.0)
	g.runner.resolve(delta,delta,.0,dt)
	heading=rotate_toward(heading,PI-2.279*smoothstep(1.88,3.664,elapsed),dt*9.)
	for person in people:person.tick(dt,pos,true,false)
	_place(dt)
	if elapsed>=House.EXIT_CALL and elapsed-dt<House.EXIT_CALL:host.sound("cuckoo",-9.,1.13)
	var look_back:=smoothstep(2.36,3.38,elapsed)
	hero.head.rotation.y+=look_back*1.113
	hero.body.rotation.y+=look_back*.168
	hero._waist()
	hero.performer.sync()
	house.pack.global_transform=hero.body.global_transform
	var at:Vector3=g.player.global_position+Vector3.UP*(1.147+.166*look_back)
	var eye:=at+Vector3(-1.272+.155*look_back,1.49-1.072*look_back,3.417-1.543*look_back)
	var frame:=Transform3D(Basis.IDENTITY,eye).looking_at(at)
	g.camera.global_transform=pulled_from.interpolate_with(frame,smoothstep(.0,1.52,elapsed))

func _prompts()->void:
	var pad:bool=g.using_pad
	var grab:="[Y]" if pad else "[E]"
	var fart:="[RB]" if pad else "[F]"
	var hint:="Stick   Move      L3   Sprint      Hold A   View house" if pad else "WASD   Move      Shift   Sprint      Hold Space   View house"
	var danger:=maxf(people[0].suspicion,people[1].suspicion)
	var near:=_can_reach()
	ui.prompt=fart+"   Fart early to lure them away"
	ui.hint=hint
	if moved and time>5.:
		ui.hint="Blue circles mask farts. Stay outside the orange cones."
	if stage==3:
		ui.hint="The bird gives you away every four seconds. Keep moving."
	if _cover()>=0:ui.prompt=fart+"   Let it out under cover"
	if pressure>.746 and _cover()<0:ui.prompt="About to blow!  Find a blue circle or keep moving."
	if near:ui.prompt=grab+"   "+MOVES[stage]
	if stealing>=0:ui.prompt="Easy does it…"
	if danger>.19:ui.prompt="Break their line of sight!"
	if busted>.0:
		ui.prompt="Caught by "+people[alarm].personal.capitalize()+"   •   "+("[A]" if pad else "[Enter]")+"  Retry"
		ui.hint="Your last haul is safe." if stage else "Try luring them toward the kitchen island."
	elif survey>.45:
		ui.prompt="Use the washer or TV to cover a fart"
		ui.hint="Release "+("A" if pad else "Space")+" to zoom back in."
	if near and danger>.19:ui.hint=grab+"   "+MOVES[stage]

func _point(at:Vector2,h:float)->Vector3:
	return to_global(House.floor_at(at,h))

func overlay(deck:HUD)->void:
	var near:=_can_reach()
	for person in people:
		var p:=deck.point(_point(person.at,2.08))
		if person.suspicion>.01 or person.interest>.0:
			var c:=T.CORAL if person.seeing else T.SUN
			var active:=person.suspicion>.0
			var glyph:="!" if active else "?"
			deck.draw_circle(p,17.,T.INK,true,-1.,true)
			deck.draw_arc(p,14.,-PI*.5,TAU*maxf(.01,person.suspicion)-PI*.5 if active else PI*1.5,32,c,3.4,true)
			deck.centre(p+Vector2(0,7),glyph,25.,20,c,T.HEAD)
	if busted<=.0:
		var above:float=[1.61,1.34,2.48,.34][stage]
		if stealing<0:deck.marker(_point(Plan.TARGETS[stage],above),("[Y] " if g.using_pad else "[E] ")+THINGS[stage] if near else THINGS[stage],T.SUN,near)
		for i in 2:
			var p:=deck.point(_point(Plan.COVER[i],1.52))
			if p.x>59 and p.x<1220 and p.y>135 and p.y<532 and (time<9. or survey>.18 or _cover()==i):
				deck.box(Rect2(p-Vector2(39,13),Vector2(78,26)),HUD.BASE,8)
				deck.centre(p+Vector2(0,5),"WASHER" if i==0 else "TV",70,16,HUD.COOL,T.NARROW)
	deck.goal(MOVES[stage],stage,4)
	var timer:=(1.-pressure)*portion/pressure_rate()
	var tint:=HUD.COOL if _cover()>=0 else T.CORAL if pressure>.72 else T.MINT
	var at:=Vector2(962,24)
	deck.box(Rect2(at+Vector2(0,3),Vector2(295,86)),HUD.DIM,13)
	deck.box(Rect2(at,Vector2(295,86)),HUD.BASE,13)
	deck.word(at+Vector2(16,25),"BEAN PRESSURE" if _cover()<0 else "SOUND COVER",164,17,tint,T.NARROW)
	deck.word(at+Vector2(181,25),"GAS %d%%"%int(g.gas),94,17,T.SUN if g.gas<g.READY_GAS else T.MINT,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	deck.word(at+Vector2(17,57),"Next fart",179,29,T.PAPER,T.HEAD)
	deck.word(at+Vector2(174,56),"%.1f s"%maxf(.0,timer),101,32,tint,T.HEAD,HORIZONTAL_ALIGNMENT_RIGHT)
	deck.meter(at+Vector2(21,72),263.,8.,pressure,tint)
	if stage==3:
		deck.box(Rect2(1069,117,188,33),HUD.BASE,8)
		deck.centre(Vector2(1163,139),"CUCKOO   /   %.1f s"%chime,163,18,T.SUN,T.NARROW)
	var suspicion:=maxf(people[0].suspicion,people[1].suspicion)
	if busted<=.0 and suspicion>.126 and deck.cue_left<=.0:
		deck.box(Rect2(525,28,230,53),HUD.BASE,10)
		var who:Watch=people[0] if people[0].suspicion>=people[1].suspicion else people[1]
		var colour:=T.CORAL if who.seeing else T.MINT
		deck.centre(Vector2(640,52),who.personal+" SEES YOU" if who.seeing else "LOSING "+who.personal,196,18,colour,T.NARROW)
		deck.meter(Vector2(545,68),196.,7.,suspicion,colour)
	if busted>.0:
		deck.box(Rect2(485,215,310,77),HUD.BASE,13)
		deck.centre(Vector2(640,270),"BUSTED",271.,59,T.CORAL,T.HEAD)
