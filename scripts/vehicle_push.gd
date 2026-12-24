extends RefCounted

# A bumper can move a line of cars together. Plan the complete displacement
# before committing it, so the far car cannot tunnel through a wall, a
# pedestrian or another parked car. Vehicles stay on the dry road surface.
const Impact:=preload("res://scripts/impact_response.gd")
const MAX_LINE:=5
var parked:Dictionary[Node3D,bool]={}
var leverage:=1.
var pressing:Node3D
var release:=0.
var line_length:=0

static func mass(car:Node3D)->float:
	if car.has_meta("wagon"):return 1740.
	return preload("res://scripts/fleet.gd").MASS[int(car.get_meta("series",0))]

func reset(car:Node3D)->void:
	if car==pressing:
		pressing=null
		release=0.
	parked.erase(car)
	car.set_meta("collision_kick",Vector3.ZERO)
	car.set_meta("kick_spin",0.)
	car.remove_meta("secondary_contact")
	car.set_meta("wake_velocity",Vector3.ZERO)

func strike(g:Node3D,car:Node3D,kick:Vector3,point:Vector3)->void:
	var previous:Vector3=car.get_meta("collision_kick",Vector3.ZERO)
	var impulse:=previous+kick
	# Repeated substeps against one bumper must not stack the same kick.
	if kick.dot(previous)>0.:impulse=impulse.limit_length(maxf(kick.length(),previous.length()))
	impulse=impulse.limit_length(14.)
	var change:=impulse-previous
	if change.is_zero_approx():return
	car.set_meta("collision_kick",impulse)
	var torque:=(point-car.position).cross(change).y
	var spin:=float(car.get_meta("kick_spin",.0))+torque*Impact.inverse_inertia(Impact.wheelbase(car))
	car.set_meta("kick_spin",clampf(spin,-2.25,2.25))
	g.vehicle_effects.jolt(car,change)
	if (car.has_meta("patrol") or car in g.traffic) and not car.has_meta("stolen") and not car.has_meta("precinct") and not car.has_meta("on_foot"):return
	parked[car]=true

# A struck vehicle can carry momentum into the next row. Use only the
# blocked component of the movement. Never pass extra energy back into
# the original collision, or through a pedestrian or a wall.
func secondary(g:Node3D,car:Node3D,obstacle:Node3D,motion:Vector3,travel:Vector3,speed:Vector3)->void:
	var blocked:=motion-travel
	if blocked.length_squared()<.000001 or g.game_time<float(car.get_meta("secondary_contact",-1.)):return
	var normal:=blocked.normalized()
	var closing:=speed.dot(normal)
	if closing<3.1:return
	var contact:=car.position+normal*minf(2.2,1.+absf(car.basis.z.dot(normal))*1.2)
	if obstacle:
		if obstacle==g.current_car or obstacle.has_meta("race_drive") or g.rollovers.is_active(obstacle):return
		var approach:Vector3=obstacle.get_meta("wake_velocity",Vector3.ZERO)
		closing-=maxf(0.,approach.dot(normal))
		if closing<3.1:return
		var share:=mass(car)/(mass(car)+mass(obstacle))
		var shift:=normal*closing*minf(.78,share*1.09)
		if (obstacle.position-car.position).dot(normal)<.0:return
		strike(g,obstacle,shift,contact)
		g.bodywork.hit(obstacle,contact,closing*.82)
	car.set_meta("secondary_contact",g.game_time+.26)
	g.bodywork.hit(car,contact,closing*.76)
	var at:=contact+Vector3.UP*(.56+preload("res://scripts/relief.gd").ground(contact))
	g.sound.crash(&"vehicle" if obstacle else &"masonry",at,closing)
	if closing>8.:g.vehicle_effects.spark_shower(at,-normal,g.camera.quaternion)

func step(g:Node3D,dt:float)->void:
	release-=dt
	if release<=0.:
		pressing=null
		line_length=0
	for car:Node3D in parked.keys():
		if not car.visible or g.current_car==car or g.rollovers.is_active(car):
			parked.erase(car)
			continue
		var walkers:Array[Node3D]=g.city._nearby(car.position,g.people,5.+dt*14.)
		if is_same(walkers,g.people):walkers=walkers.duplicate()
		if not g.current_car:walkers.append(g.player)
		walkers.append_array(g.air_miles.waiting_passengers)
		var start:=car.position
		g._carry_impulse(car,walkers,dt)
		var motion:=car.position-start
		g._animate_wheels(car,motion.dot(-car.basis.z),0.,dt)
		var kick:Vector3=car.get_meta("collision_kick",Vector3.ZERO)
		car.set_meta("wake_velocity",motion/maxf(.001,dt))
		if kick.length_squared()<.003:reset(car)

func _walkers(g:Node3D,car:Node3D)->Array[Node3D]:
	var walkers:Array[Node3D]=g.city._nearby(car.position,g.people,4.)
	if is_same(walkers,g.people):walkers=walkers.duplicate()
	for person:Node3D in g.air_miles.waiting_passengers:
		if person.position.distance_squared_to(car.position)<16.:walkers.append(person)
	return walkers

func _plan(g:Node3D,car:Node3D,move:Vector3,plan:Array[Node3D])->bool:
	if plan.size()>=MAX_LINE or g.rollovers.is_active(car):return false
	plan.append(car)
	var actors:Array[Node3D]=g.city._nearby(car.position,g.vehicle_obstacles,6.)
	if is_same(actors,g.vehicle_obstacles):actors=actors.duplicate()
	var walkers:=_walkers(g,car)
	# Earlier members translate with us and keep their separation.
	for member:Node3D in plan:actors.erase(member)
	var hit:={}
	while not g.city.car_fits(car.position+move,car.rotation.y,actors,car,car.position,walkers,hit):
		var blocker:Node3D=hit.get("vehicle")
		if not blocker or blocker==g.current_car or blocker in plan:return false
		if not _plan(g,blocker,move,plan):return false
		for member:Node3D in plan:actors.erase(member)
		hit.clear()
	return true

# Returns the share of engine speed retained on contact. A parked vehicle
# offers higher resistance across its tires than along its wheelbase.
func press(g:Node3D,driver:Node3D,target:Node3D,remaining:Vector3,normal:Vector3,pace:float,dt:float,overlap:float)->float:
	var along:=maxf(0.,-remaining.dot(normal))
	if along<.000001:return 0.
	var straight:=absf(normal.dot(target.basis.z))
	var push_dir:=-normal
	# Transfer a little tangential motion so a glancing hit can nudge a
	# car out of a parking slot without locking the two bumpers together.
	var side:=remaining.slide(normal).limit_length(.31*along)
	var motion:=push_dir*along+side
	# Existing overlap (for example after rotating in a queue) is resolved
	# separately from forward travel and can never accelerate the player.
	var separate:=push_dir*(overlap+.00035)
	var plan:Array[Node3D]=[driver]
	if not _plan(g,target,motion+separate,plan):return 0.
	plan.pop_front()
	var weight:=0.
	for member:Node3D in plan:weight+=mass(member)
	var ratio:=mass(driver)*leverage/(mass(driver)*leverage+weight)
	var max_speed:=lerpf(3.25,6.4,straight)*(.62+.76*ratio)*leverage
	var keep:=minf(1.,max_speed/maxf(.001,pace))
	if pressing!=target:
		keep*=ratio
	else:
		keep*=exp(-(1.-ratio)*(2.9-straight)*dt)
	var shift:=motion*keep+separate
	# Slide the driver only as far as the newly opened space permits.
	# A second obstruction on the other corner can still block a turn.
	var blockers:Array[Node3D]=g.city._nearby(driver.position,g.vehicle_obstacles,6.)
	var driver_goal:=driver.position+remaining*keep
	for member:Node3D in plan:
		member.position+=shift
	if not g.city.car_fits(driver_goal,driver.rotation.y,blockers,driver,driver.position,_walkers(g,driver)):
		for member:Node3D in plan:member.position-=shift
		return 0.
	driver.position=driver_goal
	for member:Node3D in plan:
		if member in parked:reset(member)
		member.set_meta("road_speed",0.)
		member.set_meta("wake_velocity",Vector3.ZERO)
		g._animate_wheels(member,shift.dot(-member.basis.z),0.,dt)
	pressing=target
	release=.16
	line_length=plan.size()
	return keep
