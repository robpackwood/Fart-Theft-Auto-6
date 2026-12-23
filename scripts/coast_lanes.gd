extends RefCounted

# A clockwise and a counter-clockwise lane built once on the existing
# highway. The right-hand offset is in metres perpendicular to the tangent,
# not in polar radius, so both sides stay separated on the deep coves.
const SLOTS := 4
const WIDTH := 1.74
const SAMPLE_COUNT := 768
const Island := preload("res://scripts/island.gd")
var lanes: Array[PackedVector3Array] = []
var active := false
var anchor := 0
var travel := -1
var service := 0.0

func build() -> void:
	var path := PackedVector3Array()
	for i in SAMPLE_COUNT:
		var point := Island.shore(TAU*i/SAMPLE_COUNT,Island.BEACH_ROAD)
		path.append(Vector3(point.x,0.0,point.y))
	for orientation in [1,-1]:
		var lane := PackedVector3Array()
		for i in path.size():
			var j := posmod(i*orientation,path.size())
			var tangent := path[posmod(j-orientation,path.size())].direction_to(path[posmod(j+orientation,path.size())])
			lane.append(path[j]+tangent.cross(Vector3.UP)*WIDTH)
		lanes.append(lane)

func plan(focus: Vector3, motion: Vector3, forward: Vector3) -> void:
	service = 0.0
	if maxf(absf(focus.x),absf(focus.z)) < 360.:
		active = false
		return
	var p := Vector2(focus.x,focus.z)
	var depth := Island.inland(p)
	# Allow the planner time to prepare the lanes on approach. Hysteresis
	# keeps access roads from constantly transferring the same four cars.
	active = depth < (122. if active else 97.)
	if not active:
		return
	anchor = posmod(roundi(p.angle()*SAMPLE_COUNT/TAU),SAMPLE_COUNT)
	var tangent := lanes[0][anchor-1].direction_to(lanes[0][(anchor+1)%SAMPLE_COUNT])
	var along := tangent.dot(motion)
	if absf(along)>1.8:
		travel = 1 if along > 0 else -1
	elif motion.length_squared()<2.0:
		travel = 1 if tangent.dot(forward)>0 else -1

func needs_refresh(dt: float) -> bool:
	if not active:
		return false
	service += dt
	return service >= 0.84

func slot_for(index: int, extra: int) -> int:
	var side := 1 if index%2==0 else -1
	# Alternate the two streams rather than releasing pairs abreast.
	var count := 27 + (index/2)*12 + (index%2)*5 + extra*6
	return posmod((anchor+count*travel)*side,SAMPLE_COUNT)

func stay(car: Node3D, focus: Vector3) -> bool:
	var delta := car.position-focus
	if delta.length_squared()>305.*305.:
		return false
	var tangent := lanes[0][anchor-1].direction_to(lanes[0][(anchor+1)%SAMPLE_COUNT])
	return delta.dot(tangent)*travel > -95.0

static func advance(at: Vector3, route: PackedVector3Array, stop: int) -> int:
	# Unlike a right-angle city corner, passing a sample on a smooth
	# curve never consumes a frame or interrupts wheel rotation.
	for i in 4:
		if (route[stop]-at).dot(route[stop]-route[stop-1])>0.0:
			break
		stop = (stop+1)%route.size()
	return stop

static func steer(at: Vector3, route: PackedVector3Array, stop: int, pace: float) -> Vector3:
	var aim := route[stop]
	var along := route[stop-1].direction_to(aim)
	var preview := clampf(pace*0.52,3.5,7.5)
	var remaining := (aim-at).dot(along)
	if remaining>preview:
		aim -= along*(remaining-preview)
	else:
		aim += aim.direction_to(route[(stop+1)%route.size()])*(preview-remaining)
	return at.direction_to(aim)

# A tap asks nearby road users to signal and ease towards their own
# verge. They keep following the road and checking physical clearance.
# The return is slower and delayed until the player is clear.
const SHOULDER:=1.36
var call_until:=-1.

func ask(g:Node3D)->void:
	if not active or not g.current_car:return
	var p:Vector3=g.current_car.position
	if absf(Island.inland(Vector2(p.x,p.z))-Island.BEACH_ROAD)>8.:return
	call_until=g.game_time+2.75

func give_room(g:Node3D,car:Node3D,dt:float)->float:
	var shift:float=car.get_meta("coast_shift",0.)
	var until:float=car.get_meta("coast_until",-1.)
	if not g.current_car or (shift==0. and g.game_time>call_until):
		if shift==0.:return 0.
	else:
		var d:Vector3=car.position-g.current_car.position
		d.y=0.
		var approach:float=-d.dot(g.current_car.basis.z)
		if (g.game_time<call_until and approach>-.5 and d.length_squared()<74.*74. and absf(car.basis.z.dot(g.current_car.basis.z))>.56) or (shift>.2 and d.length_squared()<9.*9.):
			until=g.game_time+1.2
			car.set_meta("coast_until",until)
	var goal:=SHOULDER if g.game_time<until and g.current_car else 0.
	shift=move_toward(shift,goal,dt*(1.98 if goal>0. else 1.13))
	car.set_meta("coast_shift",shift)
	return shift
