extends RefCounted

const Units := preload("res://scripts/units.gd")

const T:=preload("res://scripts/air_type.gd")
const Line:=preload("res://scripts/metro_line.gd")
const Fog:=preload("res://scripts/cabin_fog.gd")
const START:=3
const HEAR:=["I think that was my stop.","The windows don’t open. I checked.","I’m getting off. We’re over water. I don’t care."]
const TARGETS:=[.545,.657,.443]
const WIDTH:=[.487,.401,.357]
var g:Node3D
var ride:Node
var active:=false
var panel:Panel
var progress:Label
var clock:Label
var subtitle:Label
var gauge:Panel
var safe:Panel
var pin:Panel
var car:=0
var hits:=0
var misses:=0
var phase:=.0
var total:=.0
var budget:=.0
var victory:=.0
var retries:=0
var clouds:Array[Fog]=[]
var source:Node3D

func setup(host:Node)->void:
	ride=host
	g=ride.g
	panel=T.frame(ride.hud,Rect2(28,147,384,132),Color("0a0f20ef"),17,1,Color("819ebd77"))
	progress=T.label(panel,"",Rect2(19,10,244,28),19,T.PAPER,T.BOLD)
	clock=T.label(panel,"",Rect2(263,9,101,30),19,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	subtitle=T.label(panel,"",Rect2(19,39,346,36),23,T.PAPER,T.BOLD)
	gauge=T.frame(panel,Rect2(20,86,344,22),Color("35415f"),10)
	safe=T.frame(gauge,Rect2(105,0,133,22),T.MINT,10)
	pin=T.frame(gauge,Rect2(0,-7,10,36),T.PAPER,5,2,T.INK)
	panel.hide()

func address()->Vector3:
	return ride.network.tracks[0].stations[START].step

func begin(checkpoint:int)->void:
	active=true
	victory=.0
	total=.0
	retries=0
	_goal(clampi(checkpoint,0,2))
	ride.begin(ride.network.tracks[0].stations[START])
	panel.show()
	var intro:="I’ll be on the platform. Upwind."
	g.sound.voices.say(intro)
	ride.hud.alert("BARRY    /    "+intro,3.2)

func _goal(index:int)->void:
	car=index
	hits=0
	misses=0
	phase=.0
	budget=22.+index*4.+minf(retries*4.,16.)
	var width:float=minf(WIDTH[car]+.04*retries,.56)
	safe.position.x=(TARGETS[car]-width*.5)*344.
	safe.size.x=width*344.

func _attach()->void:
	var parent:Node3D=ride.line.car if ride.aboard else ride.network
	if clouds.is_empty():
		for i in 3:
			var fog:=Fog.new()
			fog.fill()
			parent.add_child(fog)
			clouds.append(fog)
	if source!=parent:
		source=parent
		for i in 3:
			clouds[i].clear()
			if clouds[i].get_parent()!=source:clouds[i].reparent(source,false)
			clouds[i].position=Vector3(.0,1.182,(i-1)*Line.LENGTH)

func puff(paid:bool)->void:
	_attach()
	var spot:int=ride.coach()
	var cloud:=clouds[spot]
	if not ride.aboard:cloud.global_position=g.player.global_position+Vector3.UP*1.087
	cloud.burst()
	if ride.aboard:
		if not active and not paid:
			g.sound.voices.say(HEAR[spot])
			ride.hud.alert(HEAR[spot])
		ride.network.react(ride.line.id,spot)

func board()->void:
	_attach()
	# Face along the train, including when a player boards the wrong end.
	ride.yaw=PI if ride.local.z<=(car-1)*Line.LENGTH+.21 else .0
	ride.eye_dist=1.871
	ride.hud.alert("Wait for the doors to shut. Fart in the green.",2.94)

func ready()->bool:
	return ride.aboard and not ride.crossing and ride.line.running and in_car()

func in_car()->bool:
	return absf(ride.local.z-(car-1)*Line.LENGTH)<4.696

func on_beat()->bool:
	var x:=phase*344.
	return x>safe.position.x-1. and x<safe.position.x+safe.size.x+1.

func toot()->void:
	if victory>.0:return
	if not ride.aboard:
		ride.hud.alert("Save it for the train.",1.7)
		return
	if not in_car():
		ride.hud.alert("Wrong car. Look for number %d."%(car+1))
		return
	if not ride.line.running:
		ride.hud.alert("Open doors let it out. Wait for the train to move.",1.62)
		return
	g.sound.let_rip(g,false)
	ride.cooldown=.59
	puff(true)
	if not on_beat():
		misses+=1
		if misses>=3:
			_fail(true)
			return
		ride.hud.alert("Fan on!   %d / 3 blowbacks. Wait for green."%misses,1.51)
		return
	hits+=1
	ride.network.audio[ride.line.id].cue(&"seal",-21.,.962+.088*hits)
	phase=.0
	if hits<=car:
		ride.hud.alert("Filter clogging   •   %d more"%(car+1-hits),1.044)
		return
	ride.hud.alert(HEAR[car],maxf(g.sound.voices.say(HEAR[car]),2.86))
	if car<2:
		retries=0
		_goal(car+1)
		g.campaign.checkpoint("brown",car)
	else:
		victory=3.157

func _fail(blowback:bool)->void:
	ride.hud.hide()
	g.campaign.logbook.loss("brown")
	var title:="RETURN TO SENDER" if blowback else "END OF THE LINE"
	var line:="Three fans blew it all back at you. The coroner wants a window seat." if blowback else "Your last breath was 98% recycled chili."
	g.wrecks.fail(title,line,_retry,"TRY AGAIN   /   CAR %d   •   A WIDER GREEN ZONE"%(car+1))

func _retry()->void:
	retries+=1
	_goal(car)
	ride.cooldown=.0
	ride.local=Vector3(0,0,(car-1)*Line.LENGTH)
	ride.yaw=PI if car<2 else 0.
	ride.pitch=-.068
	ride.hud.show()
	ride.hud.alert("Car %d   /   Take a breath. We changed the filter."%(car+1))
	g.runner.reset()
	g.game_interface.gameplay.hide()
	g.player.position=ride.line.car.transform*ride.local
	for cloud in clouds:cloud.clear()

func _pay()->void:
	g.campaign.finish("brown",roundi(total*1000.))
	retire()
	g.campaign.resume_streets()
	g.message("THE BROWN LINE   /   Sorry for the smell. And the delay.",3.5)

func retire()->void:
	active=false
	victory=.0
	panel.hide()
	ride.leave()

func clear()->void:
	for cloud in clouds:cloud.clear()
	source=null

func tick(dt:float)->void:
	if not clouds.is_empty():
		if source!=(ride.line.car if ride.aboard else ride.network):_attach()
		for i in 3:
			var amount:=.0
			if active and ride.aboard:
				if i<car or victory>.0:amount=.717
				elif i==car:amount=.482*hits/(car+1.)
			clouds[i].drift(dt,g.camera,amount)
	if not active or not ride.aboard or ride.crossing:return
	if victory>.0:
		victory-=dt
		if victory<=.0:_pay()
		elif victory<.52:
			ride.hud.wipe.show()
			ride.hud.wipe.modulate.a=1.-smoothstep(.046,.52,victory)
		return
	total+=dt
	if ride.line.running:
		budget=maxf(.0,budget-dt)
		if budget<=.0:
			_fail(false)
			return
		if in_car():
			phase=fposmod(phase+dt/(2.86-.21*car),1.)
	else:phase=.0

func show_status()->void:
	var h:Control=ride.hud
	var pad:bool=g.using_pad
	var key:="[RB]" if pad else "[F]"
	progress.text="THE BROWN LINE    /    %d of 3"%(car+1)
	clock.text="%ds"%ceili(budget) if ride.aboard and ride.line.running else ("AT STOP" if ride.aboard else "READY")
	panel.size.y=132. if ready() and victory<=.0 else 86.
	clock.add_theme_color_override("font_color",T.SUN if budget>5. else T.CORAL)
	gauge.visible=ready() and victory<=.0
	if victory>.0:
		clock.text="3 / 3"
		subtitle.text="All filters clogged"
		h.action.text="Service suspended due to a rear-end issue"
		h.control.text="Replacement bus on the way"
		return
	if not ride.aboard:
		subtitle.text="Board the Windward train"
		h.control.text=("[B]" if pad else "[G]")+"  Leave job   •   Walk between cars once aboard"
		return
	h.control.text=("[B]" if pad else "[G]")+"  Leave job     •     "+("[R3]" if pad else "[C]")+"  View     •     %d / 3 blowbacks"%misses
	if not in_car():
		var dist:float=(car-1)*Line.LENGTH-ride.local.z
		var move:=Vector2(0,dist).rotated(ride.yaw)
		var go:="forward" if move.y<.0 else "back"
		if absf(move.x)>absf(move.y):go="left" if move.x<.0 else "right"
		subtitle.text="Go to car %d   •   %s"%[car+1,Units.remaining(absf(dist)-4.69)]
		h.action.text="Walk "+go+" through the gangway to car %d"%(car+1)
	elif not ride.line.running:
		subtitle.text="Doors open   /   Hold it in"
		h.action.text="Wait for the train to move. The timer has stopped."
	else:
		clock.text="%ds"%ceili(budget)
		pin.position.x=phase*344.-5.
		subtitle.text="Car 1   •   One fart" if car==0 else "Car %d   •   %d of %d farts"%[car+1,hits,car+1]
		h.action.text=key+"  FART NOW   /   Fan off" if on_beat() else "Fan running    •    Press "+key+" when the white line hits green"
