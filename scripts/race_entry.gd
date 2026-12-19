extends RefCounted
const Line:=preload("res://scripts/race_line.gd")
const Pilot:=preload("res://scripts/race_pilot.gd")
const Motor:=preload("res://scripts/driving_dynamics.gd")
const Spring:=preload("res://scripts/vehicle_suspension.gd")

var line:Line
var car:Node3D
var pilot:Pilot
var drive:Motor
var springs:Spring
var slot:=0
var name:=""
var home:=.0
var cap:=.0
var start:=.0
var previous:=Vector2.ZERO
var clock:=.0
var gate:=0
var done:=false
var progress:=.0
var stamp:=.0
var last_clear:=.0
var recent:=.0
var parked:=.0
var turning:=false
var delay:=.0
var resets:=0
var change:=.0
var checking:=.0
var warning:=.0
var drive_time:=.0
var passed:=PackedFloat32Array()
var before_gate:=false
var cabin:Node3D

func setup(g:Node3D,route:Line,vehicle:Node3D,index:int,spec:Dictionary)->void:
	line=route
	car=vehicle
	slot=index
	name="MARTY" if not slot else spec.rivals[slot-1]
	cap=.0 if not slot else spec.cap[slot-1]
	home=-1.5 if index==1 else 1.5
	if car not in g.vehicle_obstacles:g.vehicle_obstacles.append(car)
	car.show()
	car.set_meta("occupied",false)
	car.set_meta("stolen",true)
	car.set_meta("on_grid",true)
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.vehicle_effects.release_driver(car)
	g.vehicle_effects._finish_jolt(car)
	g.bodywork.restore(car)
	if slot!=0:
		cabin=car.get_node_or_null("Cockpit")
		pilot=Pilot.new()
		springs=Spring.new()
		springs.mount(car)

func reset(g:Node3D,m:float,lane:float)->void:
	g.wrecks.release(car)
	car.remove_meta("wreck_contact")
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.vehicle_effects._finish_jolt(car)
	g.vehicle_effects.release_driver(car)
	car.position=Line.street(line.point(m,lane))
	car.rotation=Vector3(0,Line.heading(line.direction(m)),0)
	car.set_meta("speed",.0)
	car.set_meta("road_speed",.0)
	car.remove_meta("tire_sample")
	previous=Line.flat(car.position)
	progress=line.progress(previous,gate)
	last_clear=progress
	recent=.0
	parked=.0
	warning=.0
	change=.0
	checking=.0
	delay=clampf(-m*.014,.0,.24)
	if slot==0:
		g.current_car=car
		g.player.position=car.position
		g.player.hide()
		g.passenger=false
		g.cabin=.0
		g.camera_subject=null
		g._center_view()
		g.update_camera(1.)
	else:
		drive=Motor.new()
		drive.competitor=true
		car.set_meta("race_drive",drive)
		pilot.attach(line,car,lane,cap)
		pilot.home=home

func retire(g:Node3D)->void:
	car.remove_meta("on_grid")
	car.remove_meta("race_drive")
	car.set_meta("wake_velocity",Vector3.ZERO)
	g.vehicle_effects.brake_lamps(car,false)
	if slot==0:return
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.vehicle_effects._finish_jolt(car)
	springs.settle(car)
	car.hide()
	g.vehicle_obstacles.erase(car)

func measure(dt:float)->bool:
	if done:return false
	var at:=Line.flat(car.position)
	var moved:=line.through(previous,at,gate)
	if moved:
		before_gate=true
		var fraction:=1.
		if line.turn[gate]==0:
			var d:=line.direction(line.gate[gate])
			var delta:=(at-previous).dot(d)
			if delta>.00001:
				fraction=clampf((line.point(line.gate[gate])-previous).dot(d)/delta,.0,1.)
		stamp=clock+fraction*dt
		passed.append(stamp)
		gate+=1
		done=gate>=line.gate.size()
	clock+=dt
	if absf(car.get_meta("speed",.0))<4. and clock>2.:parked+=dt
	else:parked=.0
	previous=at
	progress=line.progress(at,gate)
	if progress>last_clear+1.5 or moved:
		last_clear=progress
		recent=.0
	else:recent+=dt
	return moved

# Forecast the lateral overlap at the meeting point on each lane. When
# there is a safe passing gap the rival has to steer into it, never warp.
func _scan(g:Node3D,dt:float)->void:
	checking-=dt
	change=maxf(.0,change-dt)
	if checking>.0:return
	checking=.124
	var d:=line.direction(progress)
	var side:=Line.right(d)
	var basis:=line.point(progress)
	var v:=maxf(0.,drive.speed)
	var ahead:=clampf(10.+v*1.16,18.,54.)
	var left:=INF
	var right:=INF
	var left_speed:=.0
	var right_speed:=.0
	var close_left:=false
	var close_right:=false
	for other:Node3D in g.vehicle_obstacles:
		if other==car or not other.visible:continue
		if other.position.distance_squared_to(car.position)>ahead*ahead:continue
		var delta:=Line.flat(other.position)-basis
		var gap:=delta.dot(d)
		if gap< -5.5:continue
		var velocity:Vector3=other.get_meta("wake_velocity",Vector3.ZERO)
		var across:=Line.flat(velocity).dot(side)
		var speed:=Line.flat(velocity).dot(d)
		if gap>6. and speed>=cap and speed>v+.3:continue
		var t:=clampf((gap-4.0)/maxf(5.,v-speed),.0,1.26)
		var lateral:=delta.dot(side)+across*t
		if absf(lateral)>4.:continue
		var on_left:=absf(lateral+1.5)<2.25
		var on_right:=absf(lateral-1.5)<2.25
		if gap<4.65:
			close_left=close_left or on_left
			close_right=close_right or on_right
		if gap<.65:continue
		if on_left and gap<left:
			left=gap
			left_speed=speed
		if on_right and gap<right:
			right=gap
			right_speed=speed
	var lane_left:=pilot.desired_lane<.0
	var room:=left if lane_left else right
	var alt:=right if lane_left else left
	var other_speed:=left_speed if lane_left else right_speed
	var side_occupied:bool=close_right if lane_left else close_left
	var corner:=line.turn_at(progress-7.)-progress
	pilot.limit=INF
	if change<=.0 and not side_occupied and corner>15.:
		var gain:=room<.97*ahead and alt>room+4.7 and other_speed<cap-.75
		var clear:=room==INF and alt==INF and signf(pilot.desired_lane)!=signf(home)
		if gain or clear:
			pilot.desired_lane=1.5 if lane_left else -1.5
			change=1.87
			return
	if room<INF and room<corner+3.:
		# Match a rolling obstruction. Allow a slow crawl behind a stationary
		# car, so the solver can back out of a jam and take the other lane.
		pilot.limit=maxf(.0,other_speed)+sqrt(maxf(0.,(room-5.9)*34.))
		if room<5.8 and other_speed<2.:pilot.limit=1.3

func move(g:Node3D,dt:float)->void:
	if not pilot:return
	if g.rollovers.is_active(car):
		delay=.56
		return
	if delay>.0:
		delay-=dt
		return
	if done:
		drive.steering=.0
		drive.throttle=.0
		drive.brake=.0
		drive.handbrake=true
	else:
		_scan(g,dt)
		pilot.plan(dt,gate,g.city.road_grip())
		drive.steering=pilot.steering
		drive.throttle=maxf(.0,pilot.pedal)
		drive.brake=maxf(.0,-pilot.pedal)
		drive.handbrake=pilot.handbrake
	var reach:=5.+absf(drive.speed)*dt
	var walkers:Array[Node3D]=g.city._nearby(car.position,g.people,reach)
	var before:=car.position
	drive.drive(g,car,walkers,dt)
	car.set_meta("wake_velocity",drive.velocity)
	car.set_meta("road_speed",drive.speed)
	var close:=car.position.distance_squared_to(g.player.position)<105.*105.
	if close:
		if cabin:cabin.race_pose(drive.steer_angle*1.8,drive.brake,drive.impact,dt)
		springs.pose(car,g.city,drive,dt,null,null,false)
		g.vehicle_effects.brake_lamps(car,drive.handbrake or drive.brake>.21)
		g.vehicle_effects.reverse_lamps(car,drive.speed<-.25,g.city.night)
		g.vehicle_effects.running_lamps(car,g.city.night,true)
		g.vehicle_effects.update_trail(car,before,car.position,g.city.wet,drive.tire_slip>.55,g.camera,absf(drive.speed))
