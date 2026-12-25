extends RefCounted

# Track the car in its horizontal frame. Damping the camera's world
# position added the distance driven during the filter delay to the boom.
# At cruise that used to add nearly three metres and shrink the car.
class Spring:
	var value:=Vector4.ZERO
	var rate:=Vector4.ZERO
	var target:=Vector4.ZERO

	# Exact critically damped response to a linearly moving target over
	# this interval. All four channels share a frequency in radians/s.
	func advance(next:Vector4,frequency:float,dt:float,cut:bool)->void:
		if cut:
			value=next
			rate=Vector4.ZERO
		elif dt>0.:
			var s:=frequency*dt
			var decay:=exp(-s)
			var displacement:=value-target
			var step:=next-target
			var follow:=1.-(1.+s)*decay
			var ramp:=1.+decay-2.*(1.-decay)/s
			value+=rate*(dt*decay)-displacement*follow+step*ramp
			rate=rate*((1.-s)*decay)-displacement*(frequency*s*decay)+step*(follow/dt)
		target=next

	# Keep the previous target on the same revolution as the new angle.
	func unwrap(next:float)->void:
		var wrap:=roundf((next-target.x)/TAU)*TAU
		value.x+=wrap
		target.x+=wrap

var arm:=Spring.new()       # heading, distance, height, forward look
var lens:=Spring.new()      # field of view, lateral look, focus height, bank
var orbit:=Spring.new()     # mouse or stick azimuth and elevation
var subject:Node3D
var previous:=Vector3.INF
var correction:=Vector3.ZERO
var cut:=true
var boom:=Vector3.ZERO
var aim:=Vector3.ZERO
var bank:=.0

func release()->void:
	subject=null
	previous=Vector3.INF
	correction=Vector3.ZERO

func track(car:Node3D,anchor:Vector3,close:bool,yaw:float,tilt:float,boost:float,crash:float,dt:float)->void:
	var speed:=float(car.get_meta("speed",.0))
	var pace:=absf(speed)
	# Detect a restart, race cut, car change or relocation. Normal driving
	# still follows the suspension and heading through collisions.
	cut=subject!=car or dt>=.25 or previous.distance_squared_to(anchor)>pow(3.5+dt*maxf(48.,pace),2.)
	subject=car
	previous=anchor
	var rear:=car.global_basis.z
	var heading:=atan2(rear.x,rear.z)
	var turn:=clampf(float(car.get_meta("yaw_rate",.0)),-2.25,2.25)
	var slip:=clampf(float(car.get_meta("side_speed",.0)),-9.,9.)
	var pitch:=clampf(float(car.get_meta("body_pitch",.0)),-.05,.045)
	var roll:=clampf(float(car.get_meta("body_roll",.0)),-.08,.08)
	var running:=smoothstep(1.,8.,pace)
	var forward:=smoothstep(.0,6.,speed)
	var reversing:=smoothstep(.0,6.,-speed)
	var fast:=smoothstep(.0,31.,pace)
	var wheel_load:=clampf(-speed*turn,-14.,14.)

	orbit.unwrap(yaw)
	orbit.advance(Vector4(yaw,tilt,0.,0.),42.,dt,cut)
	var look:=orbit.value.x
	# Fade lead and horizon bank on a side view. Leave the player's orbit
	# in control during a slide, even when the wheels face across the road.
	var chase:=smoothstep(.05,.94,cos(look))*(1.-.66*crash)
	var slide:=atan2(slip,maxf(pace,6.))
	var anticipated:=heading+clampf(.08*turn-.32*slide,-.26,.26)*running*chase
	var distance:=(6.91+.77*fast if close else 12.+.54*fast)+.57*boost+pitch*6.7
	var height:=(2.84+.46*fast if close else 7.+.29*fast)+.54*reversing-pitch*2.6
	var lead:=(minf(2.18,speed*.089)*forward-.66*reversing)*chase
	arm.unwrap(anticipated)
	arm.advance(Vector4(anticipated,distance,height,lead),11.5,dt,cut)

	# Read the road ahead inside the turn, with a smaller displacement
	# toward the direction of travel when grip breaks away.
	var lateral:=clampf(wheel_load*.099+slip*.158,-1.16,1.16)*running*chase
	var focus:=(1.39+.185*fast if close else 1.58)+pitch*.66
	var fov:=(58. if close else 65.)+(6.9 if close else 5.8)*fast+7.35*boost+7.*crash
	var lean:=clampf(roll*.26+wheel_load*.0013,-.032,.032)*running*chase
	lens.advance(Vector4(fov,lateral,focus,lean),10.,dt,cut)
	bank=lens.value.w
	boom=Vector3(0,arm.value.z,arm.value.y).rotated(Vector3.UP,arm.value.x)
	aim=Vector3(lens.value.y,0,-arm.value.w).rotated(Vector3.UP,arm.value.x)

# Apply an obstruction immediately. Decay only the displacement caused
# by the obstruction, leaving straight-line motion and steering unfiltered.
func recover(ideal:Vector3,clear:Vector3,focus:Vector3,dt:float,snap:bool)->Vector3:
	if snap or cut:
		correction=Vector3.ZERO
		return clear
	var request:=clear-ideal
	var blocked:=request.length_squared()>.0001
	var step:=1.-exp(-dt*(17. if blocked else 7.4))
	var candidate:=ideal+correction.lerp(request,step)
	if blocked and candidate.distance_squared_to(focus)>clear.distance_squared_to(focus):
		return clear
	return candidate
