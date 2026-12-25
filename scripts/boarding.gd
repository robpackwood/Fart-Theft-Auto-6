extends Node3D

# Vehicle ownership, witnesses and the radio change on the button press.
# This director handles only the short physical handoff. It never holds
# an AI slot, changes the exit chosen by collision checks or owns a timer
# that could fire after a checkpoint reload.
const Door:=preload("res://scripts/coach_door.gd")
const Actor:=preload("res://scripts/access_pose.gd")
const TRAVEL:=1.682
const Relief:=preload("res://scripts/relief.gd")
var door:=Door.new()
var lighting:=preload("res://scripts/cabin_lights.gd").new()
var pose:=Actor.new()
var vehicle:Node3D
var active:=false
var entering:=false
var started:=false
var side:=1.
var clock:=.0
var duration:=.0
var approach:=.0
var outside:=Vector3.ZERO
var stand:=Vector3.ZERO
var waypoints:=PackedVector3Array()
var walk_length:=.0
var facing:=.0
var u:=.0
var swing:=.0
var clicked:=false
var closed:=false
var previous_view:=Transform3D.IDENTITY
var previous_fov:=.0
var cutting:=false
var start_origin:=Vector3.ZERO
var camera_offset:=Vector3.ZERO
var rise:=.0
var g:Node3D

func _ready()->void:
	name="Curbside"
	g=get_parent()
	add_child(door)
	add_child(lighting)

func begin(car:Node3D,from:Vector3,board:bool)->bool:
	if active:finish()
	if not car.has_meta("cabin_glass") or not car.has_node("Cockpit") or car.has_meta("burning"):return false
	vehicle=car
	entering=board
	active=true
	started=false
	clock=.0
	clicked=false
	closed=false
	swing=.0
	u=.0 if entering else 1.
	start_origin=car.position
	outside=car.to_local(from)
	outside.y=.0
	facing=wrapf(g.player.rotation.y-car.rotation.y,-PI,PI)
	var size:=Door.Cutter.sizes(Door.model(car))
	side=-1. if outside.x<=.0 else 1.
	if absf(outside.x)<.566:
		for j in [-1.,1.]:
			if g.city.clear_car_access(car.position,car.transform*Vector3(1.86*j,0,.16),g.vehicle_obstacles,car):
				side=j
				break
	stand=Vector3(side*(size.width+.426),0,size.end+.14)
	door.travel=1.107
	for radius in [2.081,1.796,1.561]:
		var edge:Vector3=car.transform*Vector3(radius*side,0,size.front+.588)
		if g.city.clear_car_access(car.position,edge,g.vehicle_obstacles,car):break
		door.travel-=.132
	# Go around a fender when summoned from the nose or tail.
	waypoints=PackedVector3Array([outside])
	if absf(outside.z)>1.22 and absf(outside.x)<1.309:
		var tip:=signf(outside.z)
		waypoints.append(Vector3(1.382*side,0,tip*minf(absf(outside.z),2.79)))
	waypoints.append(stand)
	walk_length=.0
	for i in range(1,waypoints.size()):walk_length+=waypoints[i-1].distance_to(waypoints[i])
	approach=clampf(walk_length/2.788,.123,1.326)
	door.predict(car,car.to_global(stand))
	duration=TRAVEL+approach
	return true

func valid()->bool:
	if not is_instance_valid(vehicle) or not vehicle.visible:return false
	if entering and g.current_car!=vehicle or not entering and g.current_car:return false
	if g.stores.inside or g.immersion.active or g.wrecks.dead or not g.running:return false
	if g.metro.ride.active or g.midway.trip.active or g.campaign.tank.active:return false
	if g.campaign.finale.active or g.campaign.race.active or g.rollovers.is_active(vehicle):return false
	if g.jump_time>.0 or vehicle.has_meta("burning"):return false
	var delta:=vehicle.position-start_origin
	delta.y=.0
	if delta.length_squared()>2.25:return false
	if not entering:
		var offset:=vehicle.to_local(g.player.position)-outside
		if Vector2(offset.x,offset.z).length_squared()>1.12:return false
	return true

func locking()->bool:
	return active and ((entering and u<.841) or (not entering and u>.016))

func restore_camera()->void:
	if not cutting:return
	g.camera.global_transform=previous_view
	g.camera.fov=previous_fov
	cutting=false

func prepare()->void:
	door.collect()
	if not active:return
	restore_camera()
	if not valid():finish()

func _path(distance:float)->Vector3:
	for i in range(1,waypoints.size()):
		var a:=waypoints[i-1]
		var b:=waypoints[i]
		var length:=a.distance_to(b)
		if distance<=length:return a.lerp(b,clampf(distance/maxf(length,.001),.0,1.))
		distance-=length
	return stand

func _approach(t:float)->void:
	var progress:=lerpf(t,smoothstep(.0,1.,t),.447)
	var meters:=walk_length*progress
	var at:=_path(meters)
	var vector:=_path(meters+.218)-_path(meters-.218)
	if not entering:vector=-vector
	var yaw:=atan2(-vector.x,-vector.z) if vector.length_squared()>.00001 else facing
	if entering:yaw=lerp_angle(facing,yaw,smoothstep(.0,.286,t))
	yaw=lerp_angle(yaw,side*1.223,smoothstep(.597,1.,t))
	var position_world:=vehicle.to_global(at)
	position_world.y=Relief.ground(position_world)+pose.step_height(position_world)
	var pace:=minf(.492,.174*walk_length/maxf(approach,.01))*sin(t*PI)
	pose.walk(Transform3D(Basis(Vector3.UP,vehicle.rotation.y+yaw),position_world),meters if entering else walk_length-meters,pace)
	if not entering:g.player.rotation.y=vehicle.rotation.y+yaw

func _sound(cue:StringName)->void:
	var gain:float=-12.4 if cue==&"close" else -13.1
	var rate:=.912 if Door.model(vehicle) in [5,6,7,9,10] else 1.071 if Door.model(vehicle) in [1,2] else 1.
	g.sound.collisions.cue(cue,door.knob(),gain,rate)

func advance(dt:float)->void:
	if not active:return
	if not valid():
		finish()
		return
	if not started:
		started=true
		door.open(vehicle,side)
		_choose_shot()
		pose.take(g)
		pose.rig.reset_physics_interpolation()
	clock=minf(duration,clock+minf(dt,.119))
	if clock>=duration:
		finish()
		return
	var elapsed:=clock if entering else duration-clock
	u=clampf((elapsed-approach)/TRAVEL,.0,1.)
	swing=smoothstep(.126,.425,u)*(1.-smoothstep(.721,.971,u))
	door.move(swing)
	if not clicked and swing>.003:
		clicked=true
		_sound(&"open")
	if clicked and not closed and swing<.044 and ((entering and u>.85) or (not entering and u<.25)):
		closed=true
		_sound(&"close")
	if elapsed<approach:_approach(elapsed/approach)
	else:pose.car_pose(door,u,not entering)
	_shot()

func _blocked(focus:Vector3,eye:Vector3)->bool:
	for person:Node3D in g.people:
		if not person.visible or person.position.distance_squared_to(focus)>30.:continue
		var head:=person.position+Vector3.UP*1.54
		var closest:=Geometry3D.get_closest_point_to_segment(head,focus,eye)
		var gap:=head-closest
		if gap.y>-.492 and Vector2(gap.x,gap.z).length_squared()<.372:return true
	return false

func _choose_shot()->void:
	rise=.0
	var focus:=vehicle.to_global(Vector3(1.03*side,1.066,.0))
	var best:=-INF
	for offset:Vector3 in [Vector3(3.617,1.437,2.09),Vector3(3.598,1.466,1.241),
			Vector3(3.741,1.698,.038),Vector3(2.89,1.749,2.383),Vector3(2.903,2.836,1.377)]:
		offset.x*=side
		var target:=vehicle.to_global(offset)
		var possible:Vector3=g.city.camera_clearance(focus,target,g.vehicle_obstacles,vehicle)
		var grade:float=-possible.distance_to(target)-(5. if _blocked(focus,possible) else 0.)
		if grade>best:
			camera_offset=offset
			best=grade
			if best>=-.03:return

func _shot()->void:
	var camera:Camera3D=g.camera
	previous_view=camera.global_transform
	previous_fov=camera.fov
	cutting=true
	var weight:=smoothstep(.0,minf(.39,duration*.211),clock)*(1.-smoothstep(duration-.413,duration,clock))
	var focus:=vehicle.to_global(Vector3(.865*side,1.004,-.116))
	focus=focus.lerp(pose.rig.body.global_position+Vector3.UP*.272,.497)
	var desired:=vehicle.to_global(camera_offset+Vector3(-side*.14*swing,.337*u,-.24*swing))
	if _blocked(focus,desired):rise=minf(.967,rise+.063)
	desired.y+=rise
	var eye:Vector3=g.city.camera_clearance(focus,desired,g.vehicle_obstacles,vehicle)
	if eye.distance_squared_to(focus)<2.94:
		var raised:=vehicle.to_global(Vector3(side*2.467,2.354,3.916))
		var alternative:Vector3=g.city.camera_clearance(focus,raised,g.vehicle_obstacles,vehicle)
		if alternative.distance_squared_to(focus)>eye.distance_squared_to(focus):eye=alternative
	if eye.distance_squared_to(focus)<.493:return
	var from:=previous_view.origin-focus
	var to:=eye-focus
	var current:=previous_view.origin.lerp(eye,weight)
	if from.length_squared()>1. and absf(from.normalized().dot(to.normalized()))<.991:
		current=focus+from.slerp(to,weight)
	current=g.city.camera_clearance(focus,current,g.vehicle_obstacles,vehicle)
	var look:=previous_view.origin-previous_view.basis.z*from.length()
	var aim:=look.lerp(focus,weight)
	if current.distance_squared_to(aim)<.01 or absf(current.direction_to(aim).y)>.999:return
	camera.global_transform=Transform3D(Basis.IDENTITY,current).looking_at(aim)
	camera.fov=lerpf(previous_fov,56.,weight)

func finish()->void:
	if not active:return
	restore_camera()
	if started:
		pose.release()
		door.release()
	if not g.stores.inside:g.player.visible=g.current_car==null
	active=false
	started=false
	vehicle=null
