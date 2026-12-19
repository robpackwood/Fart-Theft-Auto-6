extends RefCounted

# A riot can start during a job or spontaneously while exploring.
# The regular street combat resolver owns every player hit and guard.
const Food:=preload("res://scripts/fair_food.gd")
const Crowd:=preload("res://scripts/fair_visitors.gd")
const Book:=preload("res://scripts/episodes.gd")
const T:=preload("res://scripts/air_type.gd")
const LINES:=[
	"Judge! Taste the chili. If you like it, give us a toot.",
	"That was a boo! He booed us with his butt!",
	"Two dips. First the chip. Now your face.",
	"There’s no crying in hot dogs! That’s what the onions are for.",
	"We have a winner! Could somebody wipe the trophy off?"
]
const NAMES:=["","SIR LOIN","DOUBLE DIP","MUSTARD GAS"]
const PICKS:=[-1,18,19,15]
const PAIRS:=[0,1,4,5,8,9,12,13]
const POINTS:=[Vector2(-3.,5.83),Vector2(-3.285,-4.96),Vector2(3.13,.47),Vector2(2.9,-5.25)]
const TASTES:=[0,3,5]
var park:Node3D
var g:Node3D
var crowd:Crowd
var food:Food
var active:=false
var stage:=0
var flavour:=0
var phase:=.0
var time:=.0
var walkout:=.0
var opponent:Node3D
var cap:=0
var started:=false
var delay:=.0
var celebration:=.0
var retries:=0
var credit:=false
var caption:Panel
var words:Label
var stamp:Label
var advice:Panel
var advice_text:Label
var spoken:=.0
var route:=Vector3.INF
var cheers:=0
var injuries:=0
var take_time:=.0

func setup(fair:Node3D)->void:
	park=fair
	g=park.g
	crowd=park.crowd

func _build()->void:
	food=Food.new()
	food.build(park)
	var host:Control=g.game_interface.gameplay
	caption=T.frame(host,Rect2(270,539,740,54),Color("10142bec"),13,1,Color("8295afa4"))
	host.move_child(caption,g.destination_map.get_index())
	stamp=T.label(caption,"DOT",Rect2(8,1,142,51),20,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	words=T.label(caption,"",Rect2(153,0,577,54),19,T.PAPER,T.BODY)
	advice=T.frame(host,Rect2(457,24,365,49),Color("14142eea"),16,2,T.SUN)
	host.move_child(advice,g.destination_map.get_index())
	advice_text=T.label(advice,"",Rect2(9,0,347,47),20,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	caption.hide()
	advice.hide()

func _say(n:int)->void:
	stamp.text="DOT" if n==0 or n==4 else NAMES[n]
	words.text=LINES[n]
	T.fit(words,20,570.)
	spoken=maxf(3.47,g.sound.voices.say(LINES[n]))
	if g.game_interface.local_call:g.game_interface.local_call.hide()
	caption.show()

func _inside()->bool:
	var p:Vector3=g.player.position-park.SITE
	return absf(p.x)<4.956 and p.z> -9.66 and p.z<11.71

func begin(checkpoint:int,spontaneous:=false)->void:
	if not food:_build()
	active=true
	retries=0
	time=.0
	cheers=0
	flavour=g.campaign.logbook.tasters
	crowd.complete()
	_reset(checkpoint,spontaneous)

func _reset(checkpoint:int,spontaneous:=false)->void:
	g.boxing.reset()
	g.pranks.clear()
	g.street_guide.cancel()
	g.pursuit.reset(g)
	g.heat=.0
	g.arrest_timer=.0
	g.camera_subject=null
	g.camera_shake=.0
	g.banner.hide()
	g.message_time=.0
	g.wedding.ui.last_stage=-1
	if not spontaneous:
		g.reset_jump()
		g.player.position=park.MOUTH+Vector3.FORWARD*2.78
		g.player.rotation=Vector3.ZERO
		g.player.show()
		g._center_view()
		g.gas=maxf(78.,g.gas)
		g.fart_cooldown=.0
		g.clear_clouds()
	take_time=.0
	celebration=.0
	walkout=.0
	started=false
	stage=checkpoint
	spoken=.0
	crowd.booked=stage>0
	crowd.sale=.0
	food.clear()
	for i in crowd.locals.size():
		var actor:=crowd.locals[i]
		_release(actor)
		if not spontaneous:
			actor.position=crowd.homes[i]
			actor.rotation.y=crowd._face(i)
			crowd.fleeing[i]=.0
			actor.set_meta("flee",.0)
			g.art.animate(actor,.0)
	if stage==0:
		if not spontaneous:_say(0)
	else:
		g.player.position=park.SITE+Vector3.BACK*1.43
		_riot(stage)
	_route()
	g.update_camera(1.)

func recover()->void:
	retries+=1
	g.campaign.logbook.loss("riot")
	_reset(stage)

func sample()->void:
	if stage!=0 or take_time>.0:return
	var booth:=crowd.at_counter()
	var want:int=TASTES[mini(flavour,2)]
	if flavour>=3:
		g.message("You’ve tasted everything. Give them your verdict!",1.7)
		return
	if booth!=want:
		g.message("Sample the "+park.Ground.DISH[want].to_lower()+" first",1.38)
		return
	take_time=.36
	flavour+=1
	g.campaign.logbook.tasters=flavour
	g.campaign.logbook.store()
	g.gas=minf(100.,g.gas+23.)
	g.sound.refill()
	g.wedding.tour.audio.ding(flavour-1)
	g.message(["First sample   /   1 score boost","Two samples   /   Extra strength","Full tasting   /   Second Wind every round"][flavour-1],1.67)
	_route()

func toot()->void:
	if not g.campaign.live or g.current_car or not _inside():return
	if not active:
		var c:Node=g.campaign
		if c.logbook.active!="" or g.heat>0. or g.pursuit.active or g.boxing.rival or g.replay_delivery>=0:return
		if not Book.unlocked("riot",c.logbook.done) or g.lunch.active or g.air_miles.fare_car or g.fragile_air.delivery_car:return
		c.replay_here("riot")
		if c.logbook.active!="riot":return
		begin(c.logbook.step_for("riot"),true)
	if stage==0:
		_riot(1)
		_route()

func _release(person:Node3D)->void:
	if person.has_meta("spar_pose"):person.get_meta("spar_pose").influence=.0
	if person.has_meta("reaction"):
		var reaction:SkeletonModifier3D=person.get_meta("reaction")
		reaction.influence=.0
		reaction.queue_free()
		person.remove_meta("reaction")
	g.clear_reaction(person)
	person.get_meta("clothing").set_shader_parameter("shock",.0)

func _riot(round_id:int)->void:
	crowd.booked=true
	g.banner.hide()
	g.message_time=.0
	for i in crowd.locals.size():
		var actor:=crowd.locals[i]
		if i in PAIRS:
			g.boxing.stance(actor)
			actor.set_meta("flee",.0)
		elif i not in PICKS or i in PICKS.slice(1,round_id):
			var lane:float=3.36 if i%2 else -3.36
			var away:Vector3=park.SITE+Vector3(lane,0,9.33+.91*(i%5))
			crowd.spook(i,away,3.3+.07*(i%5))
	food.spray(g.player.position,7)
	g.camera_shake=.176
	_call(round_id)

func _call(n:int)->void:
	stage=n
	phase=.0
	started=false
	delay=.0
	opponent=crowd.locals[PICKS[n]]
	opponent.set_meta("flee",.0)
	crowd.fleeing[PICKS[n]]=.0
	_release(opponent)
	g.boxing.stance(opponent)
	cap=[0,4,6,7][n]
	if flavour>=2 or retries>1:cap=maxi(3,cap-1)
	injuries=g.boxing.losses
	credit=flavour>=3 or retries>0
	g.gas=maxf(g.gas,32.)
	g.campaign.checkpoint("riot",stage)
	_say(n)
	food.danger=.455+minf(.96,retries*.31)

func introduce()->void:
	var b:RefCounted=g.boxing
	started=true
	b.name_tag=NAMES[stage]
	b.strength=cap
	b.limit=cap
	b.waiting=1.32+minf(.5,retries*.18)

func next_delay(count:int)->float:
	var beat:=1.38
	match stage:
		1:beat=1.42
		2:beat=.571 if count%2 else 1.46
		3:beat=.786 if count%3 else 1.31
	return beat+minf(.52,retries*.169)

func second_wind()->bool:
	if not credit:return false
	credit=false
	g.sound.refill()
	return true

func shielding()->bool:
	return stage==3 and food.watch>.0 and opponent!=null

func landed(gas:bool,perfect:bool,heavy:bool)->void:
	if gas or heavy or perfect:
		g.boxing.reeling=.313
		g.boxing.heel=1.86
		g.boxing.stagger=.429
	if heavy or perfect:food.spray(opponent.position,3)
	if perfect:cheers+=1

func splat(at:Vector3)->void:
	if not opponent or not g.boxing.festival:return
	var b:RefCounted=g.boxing
	if at.distance_squared_to(g.player.position)>1.071 or b.duck>.043 or b.block or g.jump_height>.16:
		b.counter=.87
		b._pop(g,g.player.position,"HOT RETURN!",T.MINT)
		cheers+=1
		return
	g.camera_shake=.113
	b.hurt=maxf(.275,b.hurt)
	b.streak=0
	b.combo=.0
	b._pop(g,g.player.position,"SPLAT!",food.tint)
	g.gas=maxf(8.,g.gas-8.)
	g.sound.street.cue(&"slap",-9.,.73)

func victory(gas:bool)->void:
	var i:int=opponent.get_meta("fair")
	cheers+=int(gas)
	food.spray(opponent.position,5 if gas else 3)
	food.watch=.0
	crowd.spook(i,park.SITE+Vector3(3.22 if stage%2 else -3.22,0,10.7),3.7)
	opponent=null
	started=false
	if stage<3:
		delay=2.2
		g.campaign.checkpoint("riot",stage+1)
	else:
		celebration=3.9
		food.gold.show()
		g.sound.events.cue(&"ovation",g.player.position,-13.5)
		_say(4)
		g.wedding.tour.audio.ding(2)
	g.score+=125*flavour
	g.wedding.ui.pointer.hide()

func _pairs(i:int,dt:float)->void:
	var a:=crowd.locals[i]
	var index:=PAIRS.find(i)
	var group:=index/2
	var which:=index%2
	var center:Vector2=POINTS[group]
	var spin:=.53*sin(.735*time+group)+.26*group
	var axis:=Vector3.FORWARD.rotated(Vector3.UP,spin)
	var clock:=time*(1.31+.084*group)+group*.79+which
	var phase_a:=fposmod(clock,2.)
	var hit:=smoothstep(.0,.17,phase_a)*(1.-smoothstep(.23,.412,phase_a))
	var pull:=smoothstep(1.65,1.88,phase_a)*(1.-smoothstep(1.88,1.992,phase_a))
	var off:=smoothstep(1.09,1.28,phase_a)*(1.-smoothstep(1.34,1.67,phase_a))
	var spot:Vector3=park.SITE+Vector3(center.x,0,center.y)+axis*(1.-2.*which)*(.54-.123*hit+.23*off)
	if a.position.distance_squared_to(spot)>.035:
		crowd.go(a,spot,2.35,dt)
	else:g.art.animate(a,.0)
	var partner:=crowd.locals[i^1]
	var away:=a.position-partner.position
	a.rotation.y=atan2(away.x,away.z)
	var stance:SkeletonModifier3D=a.get_meta("spar_pose")
	stance.age=time
	stance.off_balance=off
	stance.pull=pull
	stance.throw_arm=hit
	if phase_a<dt*1.21 and away.length_squared()<2.08 and group%2:
		g.sound.street.cue(&"slap",-23.,.86+group*.074)

func _challenge(dt:float)->void:
	if not opponent:return
	var b:RefCounted=g.boxing
	if b.losses>injuries:
		g.wrecks.fail("CREAMED",["Your nose is on the menu. The rest of you is under the table.","A little more duck. A little less pâté.","The mustard won by a nose. Yours."][stage-1],recover,"RETRY THIS ROUND    /    SECOND WIND ADDED")
		return
	if b.rival==opponent:
		return
	var line:Vector3=opponent.position-g.player.position
	var gap:=line.length()
	if started:
		cap=maxi(1,b.strength)
		started=false
	var speed:=2.57 if phase>1.43 else 1.391
	if gap>1.189:
		crowd.go(opponent,g.player.position+line.normalized()*.979,speed,dt)
	else:g.art.animate(opponent,.0)
	opponent.rotation.y=rotate_toward(opponent.rotation.y,atan2(line.x,line.z),dt*12.1)
	var pose:SkeletonModifier3D=g.boxing.stance(opponent)
	pose.age=time
	pose.pull=.26+.23*sin(4.1*time)
	pose.throw_arm=.0
	if phase>1.26 and gap<1.634 and b._close(g,opponent,1.66) and b.tired<=.0:
		b._engage(g,opponent)

# Give the two principals a moving lane through the crowd. Stepping
# sideways works even when the player is right against a counter.
func _step_aside(person:Node3D,dt:float)->bool:
	if not opponent:return false
	var a:=opponent.position
	var b:Vector3=g.player.position
	var ab:=b-a
	var gap:=ab.length()
	if gap<.01:return false
	var lane:=ab/gap
	var at:=person.position-a
	var offset:=clampf(at.dot(lane),-.43,minf(2.68,gap+.571))
	var separation:=at-lane*offset
	if separation.length_squared()>1.16*1.16:return false
	var across:=lane.cross(Vector3.UP)
	if at.dot(across)<.0:across=-across
	var old:=person.position
	var move:Vector3=(across+separation*.62).normalized()*dt*2.747
	var stepped:Vector3=g._pedestrian_step(old,move,person)
	if stepped.distance_to(old)<dt*.5:stepped=g._pedestrian_step(old,move.rotated(Vector3.UP,1.593),person)
	person.position=stepped
	var rate:=old.distance_to(stepped)/maxf(.0001,dt)
	g.art.animate(person,.626 if rate>.21 else .0,rate)
	return true

func _crowd(dt:float)->void:
	for i in crowd.locals.size():
		var person:=crowd.locals[i]
		if person==opponent:continue
		if _step_aside(person,dt):continue
		if i in PAIRS:_pairs(i,dt)
		elif crowd.fleeing[i]>.0:crowd._amble(i,dt)
		elif PICKS.find(i)>stage and celebration<=.0:
			var corner:Vector3=park.SITE+(Vector3(-3.51,0,-1.66) if i==19 else Vector3(3.41,0,5.91))
			if person.position.distance_squared_to(corner)>.42:crowd.go(person,corner,2.67,dt)
			else:
				var look:Vector3=person.position-g.player.position
				person.rotation.y=lerp_angle(person.rotation.y,atan2(look.x,look.z),minf(1.,dt*4.7))
				g.art.animate(person,.0)
		else:
			var aim:Vector3=person.position-g.player.position
			person.rotation.y=lerp_angle(person.rotation.y,atan2(aim.x,aim.z),minf(1.,dt*3.49))
			g.art.animate(person,.0)

func _route()->void:
	var site:=target()
	if route==site:return
	route=site
	var map:Control=g.destination_map
	if map.destination_name!="" and map.destination_name!=map.ACTIVE_MISSION:return
	if site.is_finite():map._set_pin(map.ACTIVE_MISSION,site)

func target()->Vector3:
	if stage==0 and flavour<3:return park.booths[TASTES[flavour]]
	return park.SITE

func step(dt:float)->void:
	if g.wrecks.dead:return
	time+=dt
	phase+=dt
	spoken=maxf(.0,spoken-dt)
	take_time=maxf(.0,take_time-dt)
	caption.visible=spoken>.0
	advice.hide()
	var p:Vector3=g.player.position-park.SITE
	var outside:=absf(p.x)>9.34 or absf(p.z)>14.
	walkout=walkout+dt if outside else .0
	if walkout>3.1 and celebration<=.0:
		g.campaign.hold()
		return
	if stage==0:return
	if g.gas<8.:g.gas=minf(8.,g.gas+dt*4.13)
	_crowd(dt)
	food.advance(self,dt)
	_challenge(dt)
	if celebration>.0:
		celebration=maxf(.0,celebration-dt)
		var aim:Vector3=-g.camera.basis.z
		aim.y=.0
		food.gold.position=g.player.position+Vector3.UP*(2.443+.12*sin(5.*time))+aim*.04
		food.gold.rotation=Vector3(.12*sin(time*2.4),time*2.,.087*sin(time*2.79))
		if celebration<=.0:
			g.campaign.finish("riot",roundi(time*1000.))
			g.score+=cheers*150
			if g.wallet.packets<g.wallet.POCKET_LIMIT:g.wallet.order(0,1,"")
			retire()
			g.message("GOLDEN WIENER    /    %d bonus points"%(cheers*150+flavour*375),2.3)
			g.campaign.resume_streets()
		return
	if delay>.0:
		delay=maxf(.0,delay-dt)
		if delay<=.0:
			retries=0
			_call(stage+1)

func guide()->void:
	var ui:Control=g.wedding.ui
	var pad:bool=g.using_pad
	var b:RefCounted=g.boxing
	var goal:=""
	var punch:="RT" if pad else "X"
	var guard:="LT" if pad else "Z"
	var move:="B" if pad else "C"
	var fart:="RB" if pad else "F"
	var point_at:=Vector3.INF
	var tip:=""
	if walkout>.0:
		goal="Back to the fair!   %.1f s   /   or walk away"%(3.1-walkout)
		point_at=park.SITE
	elif stage==0:
		if flavour<3:
			var dish:int=TASTES[flavour]
			goal="[%s]  Try %s    •    %d of 3"%["X" if pad else "Q",park.Ground.DISH[dish].to_lower(),flavour]
			point_at=target()
			tip="Optional samples   /   [%s] Fart to start"%fart
		else:
			tip="Second Wind   /   One extra life per round"
			goal="Fart for your favorite   [%s]"%fart
		if not _inside() and crowd.at_counter()<0:goal="Enter the fair to judge the chili"
	elif celebration>.0:goal="You won the Golden Wiener!"
	elif not opponent:goal="Round won    /    Next up   "+NAMES[stage+1]
	elif shielding():
		goal="Incoming!   [%s] Guard or [%s] dodge"%[guard,move]
		tip="Dodge the food to counter!"
	elif not b.rival:
		goal="[%s]   Take on %s   /   [%s] Guard"%[punch,NAMES[stage],guard]
		point_at=opponent.position
	elif b.combo>.0 and b.streak>=2 and g.gas>=8.:
		goal="Fart now for the big finish!   [%s]"%fart
	elif b.waiting>.0 and b.waiting<.55:
		goal="Guard [%s] or dodge [%s]"%[guard,move]
	elif stage==2:goal="Block both swings, then counter   [%s]"%punch
	elif stage==3:goal="Guard + punch    /    [%s] + [%s]"%[guard,punch]
	else:goal="Punch twice   [%s]   then fart   [%s]"%[punch,fart]
	ui.header(stage,4,"Wurst Case Scenario",goal)
	ui._point_at(point_at)
	ui.extra.hide()
	advice.visible=tip!=""
	advice_text.text=tip
	if tip!="":T.fit(advice_text,20,339.)

func retire()->void:
	if not active:return
	active=false
	g.sound.voices.dialogue.stop()
	opponent=null
	g.boxing.reset()
	for actor in crowd.locals:_release(actor)
	crowd.booked=false
	food.clear()
	caption.hide()
	advice.hide()
	g.wedding.ui.current.hide()
	g.wedding.ui.pointer.hide()
	g.wedding.ui.last_stage=-1
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:g.destination_map._set_pin("",Vector3.INF)
	route=Vector3.INF
