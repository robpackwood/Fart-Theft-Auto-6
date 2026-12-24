extends "res://scripts/chassis_response.gd"

# Roadside cars have a path or collision impulse instead of a drivetrain.
# Observe that motion without feeding suspension travel back into steering.
const Rig:=preload("res://scripts/vehicle_suspension.gd")
var axle:=Rig.new()
var idle:=.0
var heading:=.0
var previous:=Vector3.INF
var velocity:=Vector3.ZERO
var acceleration:=Vector2.ZERO
var side_speed:=.0
var still:=false
var kicked:=false

func mount(car:Node3D)->void:
	axle.mount(car)
	tune(axle.design)
	heading=car.rotation.y
	steer_angle=axle.wheels[0].rotation.y if axle.hubs[0].z<.0 else .0

func apply_impulse(car:Node3D,kick:Vector3)->void:
	var local:=car.basis.inverse()*kick
	# The bumper moves first. The body pitches back during a rear
	# shunt and settles toward the side away from a door impact.
	pitch_rate=clampf(pitch_rate-.073*local.z,-1.24,1.24)
	bank_rate=clampf(bank_rate+.087*local.x,-1.28,1.28)
	lift_rate=maxf(lift_rate,minf(.47,kick.length()*.029))
	kicked=true
	still=false

func move(car:Node3D,city:Node3D,distance:float,turn:float,dt:float)->void:
	if dt<=.0:return
	idle=.0
	var yaw:=car.rotation.y
	var change:=angle_difference(heading,yaw)
	var shifted:=car.position-previous
	var missing:=not previous.is_finite() or shifted.length_squared()>pow(1.81+absf(distance)+dt*13.,2.) or absf(change)>1. or dt>.229
	var next:Vector3=shifted/dt if not missing else -car.basis.z*distance/dt
	next.y=.0
	next=next.limit_length(80.)
	if missing:
		if not kicked:reset_load()
		acceleration=Vector2.ZERO
		velocity=next
		change=.0
		still=false
	var forward:=-car.basis.z
	var lateral:=car.basis.x
	var measured:=(next-velocity)/dt
	var observed:=Vector2(measured.dot(forward),-measured.dot(lateral)).limit_length(21.)
	velocity=next
	heading=yaw
	previous=car.position
	speed=velocity.dot(forward)
	side_speed=velocity.dot(lateral)
	travel=distance
	turn_distance=change
	# Steering while rolling follows actual path curvature. At parking
	# speed, keep the planned lock without dividing by a tiny distance.
	var target:=clampf(turn,-1.,1.)*.458
	if absf(distance)>dt*.6 and absf(change)>.00001:
		var radius_angle:=atan(axle.span*change/distance)
		target=lerpf(target,clampf(radius_angle,-.487,.487),smoothstep(.6,3.1,absf(speed)))
	if still and next.is_zero_approx() and not kicked and absf(change)<.00001 and is_equal_approx(steer_angle,target):return
	steer_angle=move_toward(steer_angle,target,dt*3.68)
	var step_count:=maxi(1,ceili(minf(dt,.2)*120.))
	var h:=minf(dt,.2)/step_count
	for i in step_count:
		acceleration=acceleration.lerp(observed,1.-exp(-h*22.))
		transfer(h,acceleration.x,acceleration.y)
	axle.pose(car,city,self,dt,null,null,false)
	kicked=false
	still=next.is_zero_approx() and acceleration.length_squared()<.00001 and absf(pitch)+absf(bank)+absf(lift)<.00002 and (absf(pitch_rate)+absf(bank_rate)+absf(lift_rate)<.0002) and axle.support.velocity.length_squared()<.00000004

func handover(driver:RefCounted)->void:
	driver.tune(design)
	driver.pitch=pitch
	driver.pitch_rate=pitch_rate
	driver.bank=bank
	driver.bank_rate=bank_rate
	driver.lift=lift
	driver.lift_rate=lift_rate
	driver.steer_angle=steer_angle
