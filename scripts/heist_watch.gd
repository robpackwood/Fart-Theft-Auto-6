extends RefCounted

# Hearing sends a resident to the *old* sound position. They can't track
# a moving player by ear. Only a clear, sustained view raises the alarm.
const FloorPlan:=preload("res://scripts/heist_floor.gd")
const HALF_ARC:=.673
const RANGE:=4.49
const PERSONAL_SPACE:=.83
const WALK:=1.04
enum { PATROL, FOLLOW, CHECK, LOOK }
var map:FloorPlan
var number:=0
var at:=Vector2.ZERO
var facing:=.0
var towards:=Vector2.ZERO
var last_heard:=Vector2.ZERO
var route:=PackedVector2Array()
var stage:=PATROL
var waypoint:=0
var pause_left:=.0
var interest:=.0
var suspicion:=.0
var seeing:=false
var base_angle:=.0
var speed:=.0
var glancing:=false
var investigation:=.0
var personal:=""
var poses:=PackedVector2Array()

func _init(layout:FloorPlan,id:int)->void:
	map=layout
	number=id
	personal=["RITA","ED"][id]
	reset()

func reset()->void:
	var points:Array=FloorPlan.PATROLS[number]
	at=points[0]
	waypoint=1
	towards=points[waypoint]
	facing=(towards-at).angle()
	base_angle=facing
	route=map.route(at,towards)
	stage=PATROL
	pause_left=1.+.95*number
	suspicion=.0
	speed=.0
	interest=.0
	investigation=.0
	seeing=false
	glancing=false
	last_heard=at

func hear(p:Vector2,radius:float)->bool:
	if seeing or not map.audible(at,p,radius):return false
	last_heard=p
	pause_left=.31
	interest=1.76
	stage=FOLLOW
	towards=p
	route=map.route(at,p)
	investigation=7.
	return true

func look_at(p:Vector2,dt:float,rate:float)->void:
	if p.distance_squared_to(at)>.001:
		facing=rotate_toward(facing,(p-at).angle(),dt*rate)

func can_see(p:Vector2)->bool:
	var d:=p-at
	var r:=d.length()
	if r>RANGE:return false
	var within:=r<PERSONAL_SPACE or Vector2.from_angle(facing).dot(d)>=cos(HALF_ARC)*r
	return within and map.reach(at,d)>=.9999

func _resume()->void:
	stage=PATROL
	towards=FloorPlan.PATROLS[number][waypoint]
	route=map.route(at,towards)
	pause_left=.0
	interest=.0

func _arrived()->void:
	base_angle=facing
	if stage==FOLLOW:
		stage=CHECK
		pause_left=2.37
		interest=1.37
	else:
		var points:Array=FloorPlan.PATROLS[number]
		waypoint=posmod(waypoint+1,points.size())
		stage=LOOK
		pause_left=.65+.28*posmod(waypoint,3)

func _move(dt:float)->void:
	if stage==FOLLOW:
		investigation-=dt
		if investigation<=.0:_resume()
	if pause_left>.0:
		pause_left-=dt
		match stage:
			FOLLOW:look_at(towards,dt,4.)
			LOOK,CHECK:
				var sweep:=1.11*sin(pause_left*3.14)
				facing=rotate_toward(facing,base_angle+sweep,dt*2.1)
				if pause_left<=.0:_resume()
		return
	if route.is_empty():
		_arrived()
		return
	var next:=route[0]
	look_at(next,dt,3.8 if stage==FOLLOW else 2.41)
	var heading:=(next-at).normalized()
	var pace:=1.86 if stage==FOLLOW else WALK
	var advance:=maxf(.0,Vector2.from_angle(facing).dot(heading))
	var moved:=at.move_toward(next,dt*pace*advance)
	speed=(moved-at).length()/maxf(dt,.001)
	at=moved
	if at.distance_squared_to(next)<.000001:route.remove_at(0)

func tick(dt:float,player:Vector2,safe:bool,sprint:bool)->bool:
	interest=maxf(.0,interest-dt)
	speed=.0
	glancing=false
	var old:=seeing
	seeing=not safe and can_see(player)
	if seeing:
		# Don't snap around when a player slips past behind a shoulder.
		if suspicion>.31:look_at(player,dt,2.95)
		var distance:=at.distance_to(player)
		var near:=1.-smoothstep(.52,3.2,distance)
		var intensity:=.354+.676*near+(.174+.136*near if sprint else .0)
		if distance<.52:intensity+=1.04
		suspicion=minf(1.,suspicion+dt*intensity)
		glancing=not old
	else:
		suspicion=maxf(.0,suspicion-dt*.67)
		_move(dt)
	return suspicion>=1.

# The cone shares the exact occluders and range used by can_see(). Add
# rays either side of each corner so a sliver of a doorway reads clearly.
func sight()->PackedVector2Array:
	var angles:=PackedFloat32Array()
	for i in 25:angles.append(lerpf(-HALF_ARC,HALF_ARC,i/24.))
	for rect in map.cover:
		if at.distance_squared_to(at.clamp(rect.position,rect.end))>RANGE*RANGE:continue
		for corner in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]:
			var a:=angle_difference(facing,(corner-at).angle())
			if absf(a)<HALF_ARC-.0007:
				angles.append(a-.0005)
				angles.append(a+.0005)
	angles.sort()
	poses.clear()
	for angle in angles:
		var d:=Vector2.from_angle(facing+angle)*RANGE
		var q:=(at+d*map.reach(at,d))
		var offset:=q-at
		var f:=1.
		for axis in 2:
			if q[axis]<FloorPlan.EDGE.position[axis]:
				f=minf(f,(FloorPlan.EDGE.position[axis]-at[axis])/offset[axis])
			if q[axis]>FloorPlan.EDGE.end[axis]:
				f=minf(f,(FloorPlan.EDGE.end[axis]-at[axis])/offset[axis])
		var p:=at+offset*f
		if poses.is_empty() or poses[-1].distance_squared_to(p)>.0000001:poses.append(p)
	return poses
