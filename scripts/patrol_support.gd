extends RefCounted

# Only the interceptor can move into a parallel lane. Keep checking the
# full approach, including cars coming the other way. If sight is lost,
# return to the normal search immediately, without following a hidden car.
var direction:=Vector3.ZERO
var line:=.0
var timer:=.0
var active:=false
var merging:=.0
var blinker:=.0
var remaining:=.0
var opening:=.0

func release(g:Node3D,car:Node3D)->void:
	if blinker!=.0:g.vehicle_effects.turn_signal(car,.0,false)
	active=false
	merging=.0
	blinker=.0
	remaining=.0
	opening=.0
	timer=.0

func engaged()->bool:
	return active or merging>.0

func _supported(team:Array,car:Node3D,axis:Vector3)->bool:
	for u in team:
		var partner:Node3D=u.car
		if partner==car or not u.showing or not u.seen or u.quiet or u.arriving or u.cough>.0 or u.officer.visible:continue
		if not partner.visible or partner.has_meta("stolen") or partner.has_meta("burning") or partner.has_meta("rolling"):continue
		var offset:=partner.position-car.position
		if -partner.basis.z.dot(axis)>.86 and offset.length_squared()<39.*39. and (active or merging>.0 or offset.dot(axis)>6.):return true
	return false

func _clear(g:Node3D,car:Node3D,target:Node3D,across:Vector3,start:Vector3,end:Vector3)->bool:
	if not g.city.prop_path_clear(start,end,1.19):return false
	var count:=ceili(start.distance_to(end)/3.)
	for j in count+1:
		var at:=start.lerp(end,float(j)/maxi(1,count))
		if not g.city.clear_at(at,1.24) or g.city.street_floor(at+across*1.18)>.0 or g.city.street_floor(at-across*1.18)>.0:return false
	for other:Node3D in g.city._nearby(car.position,g.vehicle_obstacles,76.):
		if other==car or other==target or not other.visible:continue
		var v:Vector3=other.get_meta("wake_velocity",Vector3.ZERO)
		var dz:=direction.dot(other.position-car.position)
		var dx:=across.dot(other.position-start)
		if dz< -6. and dz+direction.dot(v)*.66< -6.:continue
		if direction.dot(other.position-end)>5. and direction.dot(other.position-end+v*.92)>5.:continue
		var future:=dx+across.dot(v)*.8
		if minf(absf(dx),absf(future))<2.4 or dx*future<.0:return false
	for walker:Node3D in g.city._nearby(car.position,g.people,58.):
		if not walker.visible:continue
		if absf(across.dot(walker.position-start))<2.32 and direction.dot(walker.position-start)> -3. and direction.dot(walker.position-end)<4.:return false
	return true

# A vehicle can enter the lane after a pass starts. If support is still
# beside us, let it run ahead before steering back into the queue.
func _merge(g:Node3D,team:Array,car:Node3D,target:Node3D,across:Vector3,dt:float)->Vector3:
	var move:=across.dot(target.position-car.position)
	merging-=dt
	if absf(move)<.48 or merging<=.0:
		release(g,car)
		timer=1.4
		return Vector3.INF
	blinker=signf(move)
	g.vehicle_effects.turn_signal(car,blinker,fmod(g.game_time,.63)<.33)
	var room:=direction.dot(target.position-car.position)
	opening=maxf(.0,float(target.get_meta("speed",.0)))
	for u in team:
		var other:Node3D=u.car
		if car==other or not u.showing or not other.visible or other.has_meta("stolen"):continue
		var ahead:=direction.dot(other.position-car.position)
		if ahead< -7.2 or ahead>room:continue
		room=ahead
		opening=maxf(.0,float(other.get_meta("road_speed",.0)))
	remaining=room-7.
	if room<5.72:
		var gaining:=opening-float(car.get_meta("road_speed",.0))
		opening=clampf(opening-10.,.0,6.3)
		remaining=opening*.43/sqrt(g.city.road_grip())
		# Start winding on lock while the bumper gap is still opening.
		# Leave time for the front axle to steer before crossing the line.
		if room<1.7 or room+.52*gaining<6.1:return car.position+direction*8.
	# Aim slightly past lane centre to start centring the car sooner
	# on a low-grip surface, where steering settles more slowly.
	var extra:=minf(absf(move)*.28,(1.-g.city.road_grip())*1.44)
	return car.position+direction*maxf(5.1,minf(.315*opening,room))+across*(move+signf(move)*extra)

func line_up(g:Node3D,team:Array,car:Node3D,target:Node3D,dt:float)->Vector3:
	timer=maxf(.0,timer-dt)
	if timer>.0 and not active and merging<=.0:return Vector3.INF
	var heading:=-target.basis.z
	var axis:=Vector3.FORWARD*signf(-heading.z) if absf(heading.z)>absf(heading.x) else Vector3.RIGHT*signf(heading.x)
	var across:=axis.cross(Vector3.UP)
	var speed:=float(target.get_meta("speed",.0))
	var gap:=axis.dot(target.position-car.position)
	var turned:=absf(float(target.get_meta("yaw_rate",.0)))>.25 or heading.dot(axis)<.991
	if turned or speed< -.5 or gap<1. or gap>42. or -car.basis.z.dot(axis)<(.76 if merging>.0 else .87) or not _supported(team,car,axis):
		release(g,car)
		timer=.37
		return Vector3.INF
	if merging>.0 and direction==axis:return _merge(g,team,car,target,across,dt)
	if not active:
		if speed<7. or gap<14.:return Vector3.INF
		direction=axis
		var center:=snappedf(across.dot(target.position),g.city.BLOCK)
		var lane:=across.dot(target.position)-center
		if absf(lane)<.84 or absf(lane)>2.74:return Vector3.INF
		line=center-signf(lane)*1.81
	var shift:=line-across.dot(car.position)
	var side:=line-across.dot(target.position)
	var aim:=target.position+side*across+axis*maxf(1.,speed*.62)
	if direction!=axis or absf(side)<2.55 or absf(shift)>5. or not g.city.prop_path_clear(car.position,aim,1.12,true):
		release(g,car)
		timer=.54
		return Vector3.INF
	if timer<=.0:
		var start:=car.position+shift*across
		if not _clear(g,car,target,across,start,aim+axis*4.2):
			if active and absf(shift)<1.6 and gap>5.:
				active=false
				merging=2.65
				return _merge(g,team,car,target,across,dt)
			release(g,car)
			timer=.43
			return Vector3.INF
		timer=.084
	active=true
	if absf(shift)>.41:blinker=signf(shift)
	elif blinker!=.0:
		g.vehicle_effects.turn_signal(car,.0,false)
		blinker=.0
	if blinker!=.0:g.vehicle_effects.turn_signal(car,blinker,fmod(g.game_time,.63)<.33)
	remaining=gap-3.8
	opening=maxf(.0,speed)
	# Look ahead along the adjacent lane while easing out from behind
	# the support car. Shorter sight lines here would cause a sharp dart.
	return car.position+shift*across+direction*minf(aim.distance_to(car.position),maxf(8.,opening*.75))
