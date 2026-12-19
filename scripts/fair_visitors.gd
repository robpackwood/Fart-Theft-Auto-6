extends RefCounted

# One reusable cast. Six vendors stay inside the booths. Locals on the
# boardwalk return to the same friends and queues after the commotion.
const Fair:=preload("res://scripts/fairground.gd")
const COATS:=[Color("a32842"),Color("138b91"),Color("ffac3c"),Color("3674be"),Color("d7d1bd"),Color("55486b"),
	Color("cf643d"),Color("812d73"),Color("316756"),Color("69372b"),Color("b3cb43"),Color("40465a")]
const GUESTS:=22
const SEEDS:=[846,805,821,856,778,897,702,535,929,935,766,713,858,824,767,814,819,932,761,847,861,744,797,856,792,885,917,839]
const TABLES:=6
const TAKES:=[
	"That chili’s won four ribbons and a restraining order.",
	"Go easy on the cheese. It’s aged. So is the spoon.",
	"The dog is all beef. The whistle is a side effect.",
	"Shake it first. Then please stand over there.",
	"Butter on both ends. You’ll see it again tomorrow.",
	"We count the beans. The city counts the aftershocks."
]
var game:Node3D
var park:Node3D
var staff:Array[Node3D]=[]
var locals:Array[Node3D]=[]
var homes:Array[Vector3]=[]
var timers:=PackedFloat32Array()
var fleeing:=PackedFloat32Array()
var seek:=PackedVector3Array()
var loopers:=PackedByteArray()
var shown:=false
var counter:=-1
var sale:=.0
var time:=.0
var frame:=0
var delay:=.0
var booked:=false
var dish:=""
var spent:=.0

func setup(location:Node3D)->void:
	park=location
	game=park.g
	for i in TABLES:
		for j in [-1.,1.]:
			homes.append(park.booths[i]+Vector3(-.12 if i>=3 else .12,0,j*.918))
	for point:Vector2 in [Vector2(-2.31,-6.64),Vector2(-2.59,-5.64),Vector2(2.71,.15),Vector2(2.03,-.595),Vector2(-2.548,3.87),Vector2(-1.766,3.14)]:
		homes.append(park.SITE+Vector3(point.x,0,point.y))
	for point:Vector2 in [Vector2(1.18,7.47),Vector2(1.18,-2.96),Vector2(-1.18,-7.571),Vector2(-1.18,.199)]:
		homes.append(park.SITE+Vector3(point.x,0,point.y))
	timers.resize(GUESTS)
	fleeing.resize(GUESTS)
	seek.resize(GUESTS)
	loopers.resize(GUESTS)

func _cast(n:int)->void:
	var clerk:=n<TABLES
	var actor:=Node3D.new()
	var id:int=SEEDS[n]
	var dye:Color=Fair.DYES[n] if clerk else COATS[(n*7+n/2)%COATS.size()]
	actor.name="Vendor"+str(n) if clerk else "Visitor"+str(n-TABLES)
	actor.set_meta("index",id)
	actor.set_meta("flee",.0)
	actor.set_meta("fair",n-TABLES)
	actor.set_meta("flinch",.0)
	actor.set_meta("walk_velocity",Vector3.ZERO)
	actor.set_meta("deferred_move",.0)
	game.add_child(actor)
	game.art.person(actor,dye,id)
	var shirt:ShaderMaterial=actor.get_meta("clothing")
	if clerk:
		shirt.set_shader_parameter("stall",1)
		shirt.set_shader_parameter("visitor_badge",false)
		staff.append(actor)
		actor.position=park.stalls[n].to_global(Vector3(.14,.154,.155))
		actor.rotation.y=park.stalls[n].rotation.y+PI
		shirt.set_shader_parameter("outfit",1)
		shirt.set_shader_parameter("transfer_id",5+n)
	else:
		var i:=n-TABLES
		if i in [18,19,15]:
			var team:=[18,19,15].find(i)
			shirt.set_shader_parameter("stall",2+team)
			shirt.set_shader_parameter("jacket",[Color("df1d37"),Color("0598cc"),Color("ffaf14")][team])
			shirt.set_shader_parameter("transfer_id",-1)
			shirt.set_shader_parameter("visitor_badge",false)
		locals.append(actor)
		game.art.contact_shadow(actor,Vector2(.474,.438))
		actor.position=homes[i]
		actor.rotation.y=_face(i)
		if i>=18:loopers[i]=0 if i<20 else 2
		timers[i]=.13*i
	game.art.animate(actor,.0)
	actor.visible=shown
	actor.get_meta("animation").active=shown

func _face(i:int)->float:
	if i<12:return PI*.5 if i<6 else -PI*.5
	var look:=homes[i^1]-homes[i]
	return atan2(-look.x,-look.z)

func complete()->void:
	while staff.size()+locals.size()<TABLES+GUESTS:_cast(staff.size()+locals.size())
	set_shown(true)

func set_shown(value:bool)->void:
	if shown==value:return
	shown=value
	for list in [staff,locals]:
		for actor:Node3D in list:
			actor.visible=value
			actor.get_meta("animation").active=value
			actor.process_mode=Node.PROCESS_MODE_INHERIT if value else Node.PROCESS_MODE_DISABLED
	if not value:counter=-1

func _warmup(d:float)->void:
	if d>132.*132.:
		if not booked:set_shown(false)
		return
	set_shown(true)
	var batch:=TABLES+GUESTS if d<24.*24. else 2
	for k in batch:
		var n:=staff.size()+locals.size()
		if n>=TABLES+GUESTS:break
		_cast(n)

func at_counter()->int:
	if not shown or game.current_car or game.runner.flight or not game.campaign.live or game.boxing.rival:return -1
	var distance:=2.04*2.04
	var answer:=-1
	for i in staff.size():
		var p:Vector3=park.stalls[i].to_local(game.player.position)
		if p.z<1.42 or absf(p.x)>1.883:continue
		var d:float=game.player.position.distance_squared_to(park.booths[i])
		if d<distance:
			answer=i
			distance=d
	return answer

func prompt()->String:
	if booked or not shown or park.fight.active:return ""
	if sale>.0:return dish
	if counter<0:return ""
	return "%s   /   %s   $2     •     +32 gas"%["[X]" if game.using_pad else "[Q]",Fair.DISH[counter]]

func eat()->bool:
	var id:=at_counter()
	if id<0 or booked:return false
	if spent>.0:return true
	spent=.59
	sale=2.6
	if game.gas>99.99:
		game.sound.cue(false)
		dish="Full tank. Take a lap before seconds."
	elif not game.wallet.order(2,0,Fair.DISH[id]):
		game.sound.cue(false)
		dish="Two bucks a plate. Check your phone for a job." if game.wallet.error=="" else "Couldn’t save. No charge."
	else:
		game.gas=minf(100.,game.gas+32.)
		game.sound.refill()
		dish=TAKES[id]
	return true

func _path(point:int)->Vector3:
	const WALK:=[Vector3(1.265,0,-7.482),Vector3(-1.319,0,-7.489),Vector3(-1.232,0,8.009),Vector3(1.22,0,8.04)]
	return park.SITE+WALK[point]

func _amble(i:int,dt:float)->void:
	var person:=locals[i]
	var at:=person.position
	var move:=.0
	var offset:=.0
	if fleeing[i]>.0:
		fleeing[i]=maxf(.0,fleeing[i]-dt)
		person.set_meta("flee",minf(3.,fleeing[i]))
		if fleeing[i]>1.:
			move=go(person,seek[i],4.47,dt)
		else:game.art.animate(person,.0)
		return
	if i>=18:
		var spot:=_path(loopers[i])
		if at.distance_squared_to(spot)<.38:loopers[i]=(loopers[i]+1)%4
		move=go(person,spot,1.066+.083*(i-18),dt)
		return
	timers[i]-=dt
	if timers[i]>.0:return
	timers[i]=.197
	if at.distance_squared_to(homes[i])>.279:
		timers[i]=.0
		go(person,homes[i],1.52,dt)
	else:
		offset=.271*sin(time*.868+i*3.082)+.103*sin(time*1.97+i)
		person.rotation.y=lerp_angle(person.rotation.y,_face(i)+offset,.53)
		game.art.animate(person,move)

func go(person:Node3D,goal:Vector3,pace:float,dt:float)->float:
	var old:=person.position
	var delta:=goal-old
	delta.y=.0
	var d:=delta.length()
	if d>.11:
		person.rotation.y=rotate_toward(person.rotation.y,atan2(-delta.x,-delta.z),dt*8.71)
		person.position=game._pedestrian_step(old,delta.limit_length(dt*pace),person)
	var rate:=old.distance_to(person.position)/maxf(dt,.0001)
	game.art.animate(person,.95 if rate>3.69 else .839 if rate>2.22 else .46 if rate>.09 else .0,rate)
	return rate

func spook(i:int,spot:Vector3,hold:=3.)->void:
	var actor:=locals[i]
	fleeing[i]=hold
	seek[i]=spot
	actor.set_meta("flee",3.)
	game.art.react(actor,i)

func update(dt:float)->void:
	var d:float=game.player.position.distance_squared_to(park.SITE)
	if not game.campaign.live or game.metro.ride.active and not shown:return
	_warmup(d)
	sale=maxf(.0,sale-dt)
	spent=maxf(.0,spent-dt)
	if not shown:return
	frame+=1
	counter=at_counter() if d<12.*12. else -1
	delay+=dt
	if d>45.*45. and delay<.173:return
	dt=delay
	delay=.0
	time+=dt
	for j in staff.size():
		var clerk:=staff[j]
		if (frame+j)%5!=0 and dt<.1:continue
		var aim:float=park.stalls[j].rotation.y+PI
		var delta:Vector3=game.player.position-clerk.position
		if counter==j:aim=atan2(-delta.x,-delta.z)
		else:aim+=.151*sin(time*1.97+j*1.3)
		clerk.rotation.y=lerp_angle(clerk.rotation.y,aim,.474)
		game.art.animate(clerk,.0)
	if booked:return
	for i in locals.size():
		var person:=locals[i]
		if person==game.boxing.rival:continue
		_amble(i,dt)

func blocks(walker:Node3D,at:Vector3,to:Vector3)->bool:
	if not shown or absf(to.x-park.SITE.x)>16. or absf(to.z-park.SITE.z)>18.:return false
	for visitor:Node3D in locals:
		if game._crowd_blocks(visitor,walker,at,to):return true
	return false
