extends RefCounted

# PU Pay charges a whole island for the same recorded fart. The player
# carries the tape from the parking lot to a live radio broadcast.
const Props:=preload("res://scripts/tax_props.gd")
const Relief:=preload("res://scripts/relief.gd")
const Roadside:=preload("res://scripts/roadside.gd")
const SAVE:="user://gas-tax.cfg"
const TITLES:=["Pay per poof","Rush hour","The Belch","Taped evidence","Pirate radio","Tax return"]
const PAY:=[130,240,320,410,480,720]
const METER:=Vector3(38.,0,-3.96)
const START:=Vector3(37.,0,-1.81)
const TRUCK:=Vector3(35.,0,1.58)
const GATES:=[Vector3(69,0,0),Vector3(106,0,0),Vector3(182,0,0)]
const LOT:=Vector3(224,0,46)
const RING:=Vector3(228.35,0,38.9)
const DIALS:=[Vector3(59,0,69),Vector3(-58,0,0),Vector3(-211,0,-69)]
const STATION:=Vector3(-417,0,-72.45)
const BUTTON:=STATION+Vector3(0,0,2.53)
const LEN:=0
const FLO:=1
const YOU:=2
const BELCH:=3

var g:Node3D
var props:Node3D
var truck:Node3D
var champ:Node3D
var active:=false
var finished:=false
var checkpoint:=0
var stage:=-1
var index:=0
var target:=Vector3.INF
var point:=Vector3.INF
var plays:=0
var elapsed:=0.
var ending:=0.
var escape_count:=0
var bouts:=0
var losses:=0
var duel:=-1.
var meter:=.0
var green:=false
var armed:=false
var on_mic:=false
var tip:=""
var warnings:Dictionary={}
var lines:Array=[]
var line_time:=0.
var last_line:=""
var sample_due:=-1.
var record:AudioStreamWAV
var intro:=false
var last_dial:StyleBoxFlat
var crossing:=0.
var drift:=0
var duel_win:=false
var read_only:=false
var dial_ready:StyleBoxFlat
var dial_hold:StyleBoxFlat

func setup(host:Node3D)->void:
	g=host
	var file:=ConfigFile.new()
	var err:=file.load(SAVE)
	if err==ERR_FILE_NOT_FOUND:return
	if err!=OK:
		read_only=true
		return
	var ix:Variant=file.get_value("broadcast","stage",0)
	var count:Variant=file.get_value("broadcast","wins",0)
	if typeof(ix)!=TYPE_INT or typeof(count)!=TYPE_INT:
		read_only=true
		return
	checkpoint=clampi(ix,0,TITLES.size()-1)
	plays=maxi(count,0)
	duel_win=file.get_value("broadcast","duel",false)==true

func _save()->void:
	var file:=ConfigFile.new()
	file.set_value("broadcast","stage",checkpoint)
	file.set_value("broadcast","wins",plays)
	file.set_value("broadcast","duel",duel_win)
	if read_only or file.save(SAVE)!=OK:
		g.message("Checkpoint could not be saved. This session can continue.",4.)

func start()->void:
	if g.running:return
	g._start_run(true)
	enter()

func enter()->void:
	active=true
	finished=false
	intro=false
	drift=0
	duel_win=false
	ending=0.
	on_mic=false
	g.mission=11
	g.close_camera=true
	g.boxing.card.position.y=110.
	if not props:_build()
	props.show()
	truck.show()
	if truck not in g.vehicle_obstacles:g.vehicle_obstacles.append(truck)
	if truck not in g.cars:g.cars.append(truck)
	restore()
	if checkpoint>0:g.message("GAS TAX   •   Back on the air. Stage %d of 6."%(checkpoint+1),2.4)

func _build()->void:
	record=g.sound.paid_wind()
	g.sound.street.clips[&"pay"]=record
	g.game_interface.gameplay.show()
	truck=g.make_car(TRUCK,Color("ffab14"),false,9)
	truck.set_meta("stolen",true)
	truck.set_meta("occupied",false)
	g.vehicle_obstacles.append(truck)
	champ=g.make_person(RING,Color("db255b"),206)
	champ.set_meta("belch",true)
	g.people.erase(champ)
	champ.hide()
	props=Props.new()
	g.add_child(props)
	props.build(self)
	dial_ready=g.game_interface.style(Props.MINT,Props.BLACK,1,1)
	dial_hold=g.game_interface.style(Props.GOLD,Props.BLACK,1,1)

func retire()->void:
	active=false
	on_mic=false
	g.sound.voices.dialogue.stop()
	lines.clear()
	line_time=0.
	sample_due=-1.
	g.boxing.reset()
	g.boxing.card.position.y=84.
	_show_champ(false)
	props.hide()
	_pin(Vector3.INF,true)
	g.wedding.ui.finish()
	g.wedding.ui.pointer.hide()
	# The truck stays available to drive once it has been earned.
	if plays<=0 and g.current_car!=truck:
		g.vehicle_obstacles.erase(truck)
		g.cars.erase(truck)
		truck.hide()

func _say(person:int,words:String)->void:
	lines.append([person,words])

func _once(key:String,person:int,words:String)->void:
	if warnings.has(key):return
	warnings[key]=true
	_say(person,words)

func _talk(dt:float)->void:
	line_time=maxf(0.,line_time-dt)
	if line_time>0.:return
	if lines.is_empty():
		g.wedding.ui.clear_call()
		return
	var line:Array=lines.pop_front()
	last_line=line[1]
	var id:int=line[0]
	var avatar:int=g.campaign.logbook.avatar if id==YOU else -1
	line_time=maxf(g.sound.voices.say(last_line,false,avatar),clampf(.89+last_line.length()*.043,2.55,5.2))
	if id==BELCH:
		g.wedding.ui.show_call(2,last_line,g.wedding.ui.TAKES,"BELCH")
		g.wedding.ui.pic.texture=preload("res://assets/pu-pay.svg")
	else:
		g.wedding.ui.show_call(id,last_line,g.wedding.tour.FACES,g.wedding.tour.NAMES[id])

func _script()->void:
	match stage:
		0:
			_say(FLO,"PU Pay put a fart meter outside Slider Palace. Give it a little test toot.")
			_say(YOU,"Can I get a receipt? I’m self-employed.")
		1:
			_say(FLO,"$39.99? That’s my exact bill. Same fart, too. Hear those two squeaks?")
			_say(LEN,"Take my pickup. Boost through their tolls. I’ll trace the signal.")
		2:
			_say(LEN,"All three tolls lead to one tape deck in a Riverside parking lot.")
			_say(FLO,"The guy guarding it calls himself The Belch. Don’t ask him to spell it.")
		3:
			_say(BELCH,"Fine. Take the tape. They play that same fart every time somebody pays.")
			_say(YOU,"Wait. I know those two squeaks.")
			_say(LEN,"Ask me later. PU Pay just reported my truck stolen.")
		4:
			_say(FLO,"Len. Is this your fart?")
			_say(LEN,"I sold it for eight bucks. They said it was for a birthday card.")
			_say(FLO,"Let’s play it for the whole island. Honk at each relay to put us on the air.")
		5:
			_say(LEN,"I’ve cued up the tape. Now we just need someone to hit the big red button.")
			_say(YOU,"With my hand?")
			_say(FLO,"This is radio. Do something they can hear.")

func _pin(at:Vector3,force:=false)->void:
	target=at
	var nav:Control=g.destination_map
	if force or at.is_finite()!=point.is_finite() or (at.is_finite() and point.distance_squared_to(at)>1.):
		point=at
		if at.is_finite():nav._set_pin(nav.ACTIVE_MISSION,at)
		elif nav.destination_name==nav.ACTIVE_MISSION:nav._set_pin("",Vector3.INF)

func _show_champ(show:bool)->void:
	if show:
		if champ not in g.people:g.people.append(champ)
		g.injuries.reset(champ)
		g.panic.reset(champ)
		champ.position=RING
		champ.rotation=Vector3(0,PI,0)
		champ.set_meta("flee",0.)
		champ.show()
		g.boxing.challenger=champ
		g.art.animate(champ,0.)
	else:
		g.boxing.challenger=null
		champ.hide()
		g.people.erase(champ)

func _place(where:Vector3,yaw:float)->void:
	g.rollovers.reset(truck)
	g.pushes.reset(truck)
	g.bodywork.restore(truck)
	g.vehicle_effects.release_driver(truck)
	truck.set_meta("speed",0.)
	truck.set_meta("road_speed",0.)
	truck.remove_meta("tire_sample")
	truck.set_meta("wake_velocity",Vector3.ZERO)
	truck.show()
	for space:float in [0.,-6.,6.,-12.,12.,-18.]:
		var trial:=where+Vector3(space,0,0)
		if Roadside.park(g,truck,trial,yaw).is_finite():return
	Roadside.tow(g,truck,where)

func _seat()->void:
	g.current_car=truck
	g.player.hide()
	g.player.position=truck.position
	g.passenger=false
	truck.set_meta("occupied",false)
	g.cabin=.0
	g.windows_open=false

func restore(reason:="")->void:
	var raised:bool=not g.terrain.planar
	if raised:g.terrain.begin_step()
	if g.current_car:
		g._hide_headlights(g.current_car)
		g.current_car.set_meta("speed",0.)
	g.current_car=null
	g.player.show()
	g.player.rotation=Vector3.ZERO
	g.reset_jump()
	g.gas=100.
	g.heat=0.
	g.combo=0
	g.combo_time=0.
	g.fart_cooldown=0.
	g.horn_cooldown=0.
	g.clear_clouds()
	g.nitrous.cut()
	g.pursuit.reset(g)
	g.boxing.reset()
	g.message_time=0.
	g.banner.hide()
	_show_champ(false)
	match checkpoint:
		0,1:
			_place(TRUCK,-PI*.5)
			g.player.position=START
			g.player.rotation.y=-.53
			if checkpoint==1:_seat()
		2:
			_place(Vector3(213,0,46),-PI*.5)
			_seat()
		3:
			_place(LOT,PI*.5)
			_seat()
		4:
			_place(Vector3(188,0,69),PI*.5)
			_seat()
		5:
			_place(Vector3(-409,0,-67.3),PI*.5)
			g.player.position=BUTTON+Vector3(0,0,3.5)
	g.camera_subject=null
	g._center_view()
	_begin(checkpoint)
	g.update_camera(1.)
	if raised:g.terrain.finish_step(g)
	if reason!="":g.message(reason,2.6)
	g.update_hud()

func _begin(next:int)->void:
	stage=next
	elapsed=.0
	index=0
	armed=false
	green=false
	on_mic=false
	duel=-1.
	crossing=.0
	bouts=g.boxing.wins
	losses=g.boxing.losses
	escape_count=g.pursuit.escapes
	warnings.clear()
	g.sound.voices.dialogue.stop()
	lines.clear()
	line_time=.0
	g.gas=maxf(66.,g.gas)
	if stage==1:g.fart_cooldown=0.
	sample_due=.91 if stage in [1,3] else -1.
	_script()
	props.configure(self)
	if stage==2:_show_champ(true)
	if stage==3 and g.current_car==truck:_alarm()
	_direct()
	_pin(target,true)
	_talk(.0)

func _pay()->void:
	var title:String=TITLES[stage]
	var cash:int=PAY[stage]
	g.wallet.award(title,cash,"tax-"+str(stage))
	g.score+=cash*2
	g.wedding.tour.audio.ding(mini(stage,2))

func _next()->void:
	_pay()
	checkpoint=stage+1
	g.campaign.checkpoint("tax",checkpoint)
	_save()
	_begin(checkpoint)

func _alarm()->void:
	g.pursuit.reset(g)
	g.heat=4.65
	escape_count=g.pursuit.escapes
	armed=true
	g.message("THE TAPE IS IN THE TRUCK   •   Lose the air patrol",2.3)

func _near(a:Vector3,b:Vector3,meters:float)->bool:
	return Vector2(a.x-b.x,a.z-b.z).length_squared()<=meters*meters

func _direct()->void:
	var player:Vector3=g.player.position
	var drive:Node3D=g.current_car
	var enter:="Triangle" if g.using_pad else "E"
	var air:="R1" if g.using_pad else "F"
	var horn_key:="L3" if g.using_pad else "H"
	var jump:="Cross" if g.using_pad else "Space"
	tip=""
	var objective:=Vector3.INF
	if stage in [1,3,4] and drive!=truck:
		objective=truck.position
		objective.y=0.
		tip=enter+"   Get back in the gold pickup" if stage!=1 else enter+"   Get in Len’s gold pickup"
		if drive:tip="Stop and press "+enter+" to get out"
	elif stage==0:
		objective=METER
		tip=air+"   Fart at the meter on foot"
		if drive:tip=enter+"   Get out next to the meter"
	elif stage==1:
		objective=GATES[index]
		tip="Hold "+air+" to boost under toll %d / 3"%(index+1)
		if g.gas<8.:tip="Coast a moment to build up gas"
	elif stage==2:
		objective=LOT if drive else RING
		tip="Park in the Riverside lot  •  "+enter+"  Exit"
		if not drive:
			if not _near(player,RING,4.) and not g.boxing.rival:tip="Meet The Belch below the gold tape"
			elif g.boxing.rival:tip="Win the bout for the tape"
			elif duel>=0.:tip=("NOW!   "+air+"   Beat his toot" if green else "Wait for green, then fart   "+air)+"   %d/3"%index
			elif g.boxing.tired>0.:tip="Catch your breath. You can try again."
			else:tip=("R2" if g.using_pad else "X")+"   Box The Belch    /    "+air+"   Fart duel"
			if g.boxing.rival:objective=g.boxing.rival.position
		elif _near(player,LOT,15.):tip="Stop, then exit the car   "+enter
	elif stage==3:
		tip="Lose the patrols with the tape"
		if g.arrest_timer>0.:tip="Move! You’re about to get caught."
	elif stage==4:
		if index<DIALS.size():
			objective=DIALS[index]
			tip=horn_key+"   Honk at relay %d / 3"%(index+1)
		else:
			objective=BUTTON
			tip="Stop at Port Puff FM with the tape"
			if _near(player,BUTTON,14.):tip="Brake to a stop to load the tape"
	elif stage==5:
		objective=BUTTON
		tip=jump+"   Fart jump off the red button"
		if drive:tip=enter+"   Exit the pickup"
		if on_mic:
			tip="LIVE   •   Keep your ears open"
			objective=Vector3.INF
	if objective.is_finite():objective.y=0.
	_pin(objective)

func _gate(before:Vector3,dt:float)->void:
	if g.current_car!=truck:return
	var next:Vector3=GATES[index]
	var where:=truck.position
	if before.is_finite() and before.distance_squared_to(where)<144. and not before.is_equal_approx(where):
		where=Geometry3D.get_closest_point_to_segment(next,before,where)
	if _near(next,where,5.35):
		crossing=.31
		if not g.nitrous.holding and g.nitrous.power<.08:
			_once("miss",FLO,"Hit the gas button at the toll. You can turn around and try again.")
	if crossing>0. and g.nitrous.power>.08 and absf(truck.get_meta("speed",0.))>1.:
		crossing=0.
		props.signs[index].text=["TOLL BROKEN","SIGNAL FOUND","SOURCE FOUND"][index]
		props.signs[index].modulate=Props.MINT
		index+=1
		g.wedding.tour.audio.ding(index)
		g.wedding.ui.pop(["BEEP!","BRAAAP!","TOLL FREE!"][index-1])
		g.gas=minf(100.,g.gas+11.)
		if index==GATES.size():
			_next()
			return
	crossing=maxf(0.,crossing-dt)

func _bout(dt:float)->void:
	if g.boxing.wins>bouts:
		_won(false)
		return
	if g.boxing.losses>losses:
		losses=g.boxing.losses
		_once("jaw",BELCH,"You can always challenge me to a fart duel. Bring your own air.")
	if g.injuries.is_active(champ) or g.panic.is_active(champ):
		if g.injuries.is_active(champ):
			_once("truck",FLO,"The pickup is not a boxing glove. Give him a second.")
		return
	if not g.boxing.rival:
		if float(champ.get_meta("flee",.0))>0.:
			champ.set_meta("flee",0.)
		if champ.position.distance_squared_to(RING)>.04:
			var step:=champ.position.direction_to(RING)*dt*2.2
			champ.position=g._pedestrian_step(champ.position,step,champ)
			g.art.animate(champ,.4)
		else:g.art.animate(champ,0.)
		var line:Vector3=g.player.position-champ.position
		champ.rotation.y=lerp_angle(champ.rotation.y,atan2(-line.x,-line.z),minf(1.,dt*6.))
	if g.current_car or not _near(g.player.position,champ.position,4.3):
		duel=-1.
		index=0
		return
	if g.boxing.rival:
		duel=-1.
		index=0
		return
	_once("try",BELCH,"Winner gets the tape. Put ’em up. Hands or cheeks, your call.")
	if duel<0.:return
	var previous:=green
	var pace:=2.21+index*.52
	var before:=fposmod(duel*pace,TAU)
	duel+=dt
	var phase:=fposmod(duel*pace,TAU)
	# He plays a short call before the green window on each cycle.
	# Later calls are longer and need a head start as the tempo rises.
	var cue:float=[.91,.68,.41][index]
	if (before<cue or phase<before) and phase>=cue and phase<1.95:
		g.sound.belch_call(index)
	meter=sin(phase-PI*.5)*.5+.5
	green=meter>.735
	if green and not previous:g.wedding.tour.audio.pump(index+1)

func _won(music:bool)->void:
	duel_win=music
	g.boxing.reset()
	_show_champ(false)
	g.wedding.ui.pop("SIDE B!")
	_next()

func toot(jumping:bool)->void:
	if not active or g.current_car:return
	match stage:
		0:
			if not _near(g.player.position,METER,3.):
				_once("closer",FLO,"The yellow meter needs a sample. Move a little closer.")
				return
			var p:Vector3=METER-g.player.position
			g.player.rotation.y=atan2(p.x,p.z)
			g.wedding.ui.pop("$39.99?!")
			_next()
		2:
			if jumping or g.boxing.rival or g.boxing.tired>0. or not _near(g.player.position,champ.position,4.1):return
			if g.injuries.is_active(champ) or g.panic.is_active(champ):return
			g.gas=maxf(42.,g.gas)
			if duel<0.:
				duel=0.
				meter=0.
				green=false
				_once("duel",BELCH,"Three notes in the green. First one to follow through buys new shorts.")
			elif green:
				duel=0.
				meter=0.
				green=false
				index+=1
				g.wedding.tour.audio.ding(index)
				g.wedding.ui.pop(["PIP!","POP!","PFFFFFFT!"][index-1])
				if index==3:_won(true)
			else:
				g.wedding.ui.pop("EARLY WIND!",Props.CORAL)
				_once("early",FLO,"Watch the dial. When it turns green, let one rip.")
		5:
			if not on_mic and jumping and _near(g.player.position,BUTTON,1.42):
				on_mic=true
				sample_due=1.34
				ending=0.
				g.wedding.ui.pop("ON AIR!")
				props.burst(BUTTON)
				props.banner.text="REFUNDS  •  LIVE"
				g.wedding.tour.audio.pop()
				_pay()
				plays+=1
				checkpoint=0
				_save()
				g.sound.voices.dialogue.stop()
				lines.clear()
				line_time=0.
				_say(FLO,"That was Len, May the third. PU Pay has billed 80,000 people for it.")
				_say(LEN,"That second squeak is the chair. I only take credit for the first one.")
				_say(YOU,"The meter just gave me my money back!")
				_say(FLO,"And now a word from our sponsor. Len?")
				_say(LEN,"I don’t work for eight bucks anymore.")

func horn()->void:
	if not active or stage!=4 or g.current_car!=truck or index>=DIALS.size():return
	if not _near(truck.position,DIALS[index],12.5):
		_once("short",LEN,"A little closer to the mast. The receivers are old baby monitors.")
		return
	var flying:=absf(truck.get_meta("speed",0.))>=16.
	if flying:
		drift+=1
		g.score+=125
	index+=1
	g.wedding.tour.audio.ding(index)
	g.wedding.ui.pop("DRIVE-BY  +125" if flying else "LIVE  %d/3"%index)
	if index==3:
		_once("aired",FLO,"All three are live! Bring the tape up to the Port Puff transmitter.")

func _finish()->void:
	g.campaign.finish("tax")
	active=false
	on_mic=false
	finished=true
	g.mission=10
	g.game_interface.gameplay.show()
	g.wedding.ui.finish()
	g.boxing.card.position.y=84.
	_pin(Vector3.INF,true)
	props.ticket.hide()
	props.tape.hide()
	props.banner.text="LIVE  •  97.3 FM"
	props.marker.hide()
	props.shower.hide()
	g.message("GAS TAX   •   ISLAND REFUNDED\n%s   •   %d fast relays   •   The pickup is yours."%["Fart duel champ" if duel_win else "Boxing champ",drift],5.5)
	g.radio.queue_bulletin("PU PAY CLOSES. Former CEO blames the bottom falling out of the market.")

func tick(dt:float,before:Vector3)->void:
	if not active:return
	elapsed+=dt
	if sample_due>=0.:
		sample_due-=dt
		if sample_due<0.:g.sound.street.cue(&"pay",-8.)
	_talk(dt)
	if on_mic:
		ending+=dt
		if ending>=13. and not intro:
			intro=true
			g.sound.street.cue(&"pay",-8.)
		if line_time<=0. and lines.is_empty() and ending>9.:
			_finish()
			return
		props.animate(self,dt)
		_direct()
		return
	# A producer provides a snack between takes so a miss never strands
	# the player away from a refill.
	if g.gas<24. and g.fart_cooldown<=0. and g.nitrous.power<.01:
		g.gas=move_toward(g.gas,24.,dt*7.)
	if stage!=3 or not armed:g.heat=0.
	if stage==1 and g.current_car==truck and not g.nitrous.car and g.fart_cooldown<=0. and g.gas>=8. and g.pressed(KEY_F,JOY_BUTTON_RIGHT_SHOULDER) and not g.pressed(KEY_S) and g.axis(JOY_AXIS_TRIGGER_LEFT)<.1 and float(truck.get_meta("speed",0.))>1.:
		g.toot()
	match stage:
		1:_gate(before,dt)
		2:_bout(dt)
		3:
			if g.current_car==truck:
				if not armed:_alarm()
				elif g.pursuit.escapes>escape_count and not g.pursuit.active:
					_next()
		4:
			if index>=3 and g.current_car==truck and _near(truck.position,BUTTON,10.5) and absf(truck.get_meta("speed",0.))<2.:
				_next()
	if active:
		_direct()
		props.animate(self,dt)

func guide()->void:
	var ui:Control=g.wedding.ui
	ui.header(stage,6,TITLES[stage],tip)
	ui.extra.text=""
	ui.extra.visible=false
	if stage==2 and duel>=0. and not g.boxing.rival:
		ui.extra.visible=true
		var pointer:=clampi(roundi(meter*22.),0,22)
		ui.extra.text="●   LET IT RIP!   ●" if green else "FART DUEL    "+"·".repeat(pointer)+"◆"+"·".repeat(22-pointer)
		var desired:=dial_ready if green else dial_hold
		if last_dial!=desired:
			ui.extra.add_theme_stylebox_override("normal",desired)
			last_dial=desired
	if target.is_finite():
		var raised:=target+Vector3.UP*Relief.ground(target)
		ui._point_at(raised)
		if _near(g.player.position,target,8.) or (stage==1 and _near(g.player.position,target,24.)):ui.pointer.hide()
	else:ui.pointer.hide()
