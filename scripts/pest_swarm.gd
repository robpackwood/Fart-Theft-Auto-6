extends RefCounted

# Space is the floor plan in metres. A roach is evicted only when the moving
# gas front reaches it. All escape paths pass through actual door openings.
const Plan:=preload("res://scripts/heist_floor.gd")
const ROOMS:=["Laundry","Kitchen","Lounge"]
const FOOD:=[Vector2(-5.14,2.55),Vector2(-4.91,-2.78),Vector2(4.94,3.23)]
const HIDEOUTS:=[Vector2(5.43,-2.17),Vector2(.16,-4.18),Vector2(.06,2.52)]
const EXITS:=[Vector2(0,5.20),Vector2(0,6.28)]
const PER_ROOM:=21
const TOTAL:=PER_ROOM*3

class Roach:
	var pos:Vector2
	var home:Vector2
	var angle:=.0
	var phase:=.0
	var size:=1.
	var pace:=1.
	var room:=0
	var lane:=.0
	var path:=PackedVector2Array()
	var next:=0
	var gone:=false
	var fleeing:=false

	func dash(dt:float,speed:float)->void:
		var budget:=dt*speed
		while next<path.size() and budget>.0:
			var toward:=path[next]-pos
			var d:=toward.length()
			if d>.001:angle=rotate_toward(angle,toward.angle(),dt*17.)
			pos=pos.move_toward(path[next],budget)
			budget-=d
			if d<.0001 or pos==path[next]:next+=1
		if next==path.size() and fleeing:gone=true

var map:=Plan.new()
var brood:Array[Roach]=[]
var queen:Roach
var left:=PackedInt32Array()
var mask:=0
var phase:=0
var last_cloud:=-1
var time:=.0
var feet:=Vector2.INF

func reset(rooms:int,stage:int)->void:
	feet=Vector2.INF
	brood.clear()
	mask=rooms
	phase=maxi(0,stage-3)
	last_cloud=-1
	time=.0
	left=PackedInt32Array([0,0,0])
	for area in FOOD.size():
		if mask & (1<<area):continue
		for i in PER_ROOM:
			var bug:=Roach.new()
			bug.room=area
			bug.lane=(float(i%3)-1.)*.486+.032*sin(3.1*i)
			bug.phase=(i+area*PER_ROOM)*2.39996
			bug.size=.79+.42*absf(sin(bug.phase*7.11))
			bug.pace=.83+.65*absf(sin(bug.phase*3.09))
			var spread:=Vector2(1.56,.78) if area==2 else Vector2(1.48,.99)
			bug.home=FOOD[area]+Vector2.from_angle(bug.phase)*spread*sqrt((i+.5)/PER_ROOM)
			bug.pos=bug.home
			bug.angle=bug.phase
			left[area]+=1
			brood.append(bug)
	queen=Roach.new()
	queen.size=2.58
	queen.home=HIDEOUTS[phase]
	queen.pos=queen.home
	queen.angle=PI*.56
	queen.phase=1.27

func _run_out(bug:Roach)->void:
	bug.fleeing=true
	var side:=1. if sin(bug.phase)>.0 else -1.
	var lane:=bug.lane if bug!=queen else .047*side
	bug.path=map.route(bug.pos,EXITS[0]+Vector2.RIGHT*lane)
	bug.next=0
	# Move interior corners into the door opening where there is space.
	# Keep both adjoining segments clear, even on the route from the stove.
	var prev:=bug.pos
	for i in bug.path.size()-1:
		var at:=bug.path[i]
		var flow:=prev.direction_to(bug.path[i+1])
		var delta:=flow.orthogonal()*lane
		for factor:float in [1.,.49,-.53]:
			var next:=at+delta*factor
			if map.free_point(next) and map.straight(prev,next) and map.straight(next,bug.path[i+1]):
				bug.path[i]=next
				break
		prev=bug.path[i]
	bug.path.append(EXITS[1]+Vector2.RIGHT*lane)
	bug.path.append(Vector2(lane*1.26,8.34))
	# Do not take the diagonal shortcut through the fence and gateposts.
	bug.path.append(Vector2(lane*1.22+side*.117,10.678))
	bug.path.append(Vector2(2.52*side,11.68))

func _evacuate(bug:Roach,dt:float)->void:
	var forward:=bug.pos.direction_to(bug.path[bug.next])
	var side:=forward.orthogonal()
	var pace:=bug.pace*3.58
	var free:=1.
	var evade:=.0
	for other:Roach in brood:
		if other==bug or other.gone or not other.fleeing:continue
		var delta:=other.pos-bug.pos
		if delta.length_squared()>.781:continue
		var ahead:=forward.dot(delta)
		var lateral:=side.dot(delta)
		var width:=.205*(bug.size+other.size)
		if ahead<-.12 or absf(lateral)>=width:continue
		var share:=1.-absf(lateral)/width
		evade+=(-1. if lateral>.0 else 1.)*share*(1.-smoothstep(.17,.56,ahead))
		# Yield to the body ahead. A minimum pace breaks ties at corners.
		if ahead>.0:
			var speed:=3.58*other.pace
			free=minf(free,lerpf(.486,1.,smoothstep(width-.11,width+.17,ahead))*minf(1.,speed/pace)+.43*(1.-share))
	if absf(evade)>.01 and bug.pos.y<10.58 and bug.pos.distance_squared_to(bug.path[bug.next])>.039:
		var at:=bug.pos+side*clampf(evade,-1.,1.)*dt*minf(pace*.64,2.68)
		var safe:=absf(at.x)<.58 if at.y>=5.19 and bug.pos.y>=5.19 else map.free_point(at) and map.straight(at,bug.path[bug.next])
		if safe:bug.pos=at
	bug.dash(dt,pace*maxf(.47,free))

func _skitter(bug:Roach,dt:float,big:=false)->void:
	var t:=time*bug.pace+bug.phase
	var motion:=Vector2(sin(t*2.81)+.48*sin(t*6.26),cos(t*3.07))
	var target:=bug.home+motion*(.156 if big else .29)
	# Scurry aside as the player steps into the swarm. Keep the queen
	# visible beside the player's feet, even right on the hiding spot.
	var space:=1.08 if big else .49
	if feet.distance_squared_to(target)<space*space:
		var away:=bug.pos-feet
		if away.length_squared()<.0001:away=Vector2.from_angle(bug.phase)
		target=feet+away.normalized()*space
	var v:=target-bug.pos
	if v.length_squared()>.0001:
		bug.angle=rotate_toward(bug.angle,v.angle(),dt*9.)
		bug.pos=map.slide(bug.pos,v.limit_length(dt*(3.3 if feet.distance_to(bug.pos)<space else (.42 if big else 1.15))))

func tick(dt:float)->void:
	time+=dt
	for bug in brood:
		if bug.gone:continue
		if bug.fleeing:_evacuate(bug,dt)
		else:_skitter(bug,dt)
	if mask!=7 or queen.gone:return
	if queen.next<queen.path.size():queen.dash(dt,3.82)
	else:_skitter(queen,dt,true)

func exposed(source:Vector2,target:Vector2,radius:float)->bool:
	return source.distance_squared_to(target)<=radius*radius and map.reach(source,target-source)>=.9999

# Each cloud gets one hit on the queen. While she changes rooms the
# player can follow her, but a cloud left in the previous room cannot score.
func fumigate(source:Vector2,radius:float,cloud:int)->int:
	if mask==7:
		if queen.fleeing or queen.next<queen.path.size() or cloud==last_cloud:return 0
		if not exposed(source,queen.pos,radius):return 0
		last_cloud=cloud
		phase+=1
		if phase==HIDEOUTS.size():_run_out(queen)
		else:
			queen.home=HIDEOUTS[phase]
			queen.path=map.route(queen.pos,queen.home)
			queen.next=0
		return 1
	var hits:=0
	for bug in brood:
		if bug.fleeing or not exposed(source,bug.pos,radius):continue
		_run_out(bug)
		hits+=1
		left[bug.room]-=1
		if left[bug.room]==0:mask|=1<<bug.room
	if mask==7:last_cloud=cloud
	return hits

func nearest(p:Vector2)->Roach:
	if mask==7:return queen
	var near:Roach
	var best:=INF
	for bug in brood:
		if bug.fleeing:continue
		var d:=bug.pos.distance_squared_to(p)
		if d<best:
			best=d
			near=bug
	return near
