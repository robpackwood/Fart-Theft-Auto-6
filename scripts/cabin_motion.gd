extends RefCounted

# A short damped pendulum under the rear view mirror. Use the measured
# change of velocity, including heading change on a steady speed turn.
const GRAVITY := 9.81
const ARM := .078
const MAX_ANGLE := .512
const MAX_STEP := 1./180.
var angles:=Vector3.ZERO
var rates:=Vector3.ZERO
var force:=Vector2.ZERO
var last_velocity:=Vector2.ZERO
var last_position:=Vector3.INF
var last_time:=-INF

func reset()->void:
	angles=Vector3.ZERO
	rates=Vector3.ZERO
	force=Vector2.ZERO
	last_position=Vector3.INF
	last_time=-INF

func advance(dt:float,now:float,position:Vector3,heading:float,speed:float,skid:float,
	pitch:float,bank:float,offset:float)->Vector3:
	if dt<=.0:return angles
	var velocity:=Vector2(skid,-speed).rotated(-heading)
	# When an AI car is next seen after culling or reassignment, drop
	# the stale velocity sample. No impulse from a respawn or pause.
	if now-last_time>.24 or now<last_time or dt>.20 or (
		position.distance_squared_to(last_position)>pow(1.8+maxf(velocity.length(),last_velocity.length())*dt,2)):
		reset()
		last_velocity=velocity
		last_position=position
		last_time=now
		angles.y=offset
		return angles
	var acceleration:=(last_velocity-velocity).rotated(heading)/maxf(.0001,dt)
	last_velocity=velocity
	last_position=position
	last_time=now
	# X points to the passenger door, Z toward the rear bench.
	# Add the component of gravity along the banked cabin floor.
	var target:=(acceleration.limit_length(21.)*.62-Vector2(bank,-pitch)*GRAVITY).limit_length(14.)
	var steps:=maxi(1,ceili(dt/MAX_STEP))
	var h:=dt/float(steps)
	for i in steps:
		force=target+(force-target)*exp(-h*25.)
		var pitch_accel:=(-force.y*cos(angles.x)-GRAVITY*sin(angles.x))/ARM
		var roll_accel:=(force.x*cos(angles.z)-GRAVITY*sin(angles.z))/ARM
		var equilibrium:=offset+.38*angles.z+.21*angles.x
		var torque:=(equilibrium-angles.y)*21.3+1.39*rates.z
		rates+=(Vector3(pitch_accel,torque,roll_accel)-rates*Vector3(5.9,3.32,5.9))*h
		angles+=rates*h
		# Absorb contact before the tag reaches the windshield.
		var swing:=Vector2(angles.x,angles.z)
		if swing.length_squared()>MAX_ANGLE*MAX_ANGLE:
			var normal:=swing.normalized()
			var speed_out:=maxf(.0,Vector2(rates.x,rates.z).dot(normal))
			angles.x=normal.x*MAX_ANGLE
			angles.z=normal.y*MAX_ANGLE
			rates.x-=1.11*speed_out*normal.x
			rates.z-=1.11*speed_out*normal.y
	if rates.length_squared()<.000002 and force.length_squared()<.000001 and (
		angles.distance_squared_to(Vector3(0.,offset,0.))<.000001):
		rates=Vector3.ZERO
		angles=Vector3(0.,offset,0.)
	return angles
