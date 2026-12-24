extends RefCounted

# Vertical movement of a rigid chassis over four independently sampled
# tire contacts. The root, vehicle heading and steering stay in the road
# plane. X is toward the passenger side. Forward is local -Z.
const Load:=preload("res://scripts/chassis_response.gd")
const STEP:=1./150.
const UP:=Vector4.ONE
# Static clearances minus a margin for the lip, tire shoulders and the
# changing angle of the chassis. See tests/wheel_travel.gd.
const STROKE:=[.042,.042,.042,.047,.047,.059,.059,.059,.042,.059,.032,.041,.040,.057,.040]
var travel:=.042
var lateral:=Vector4.ZERO
var forward:=Vector4.ZERO
var roll_arm:=Vector4.ZERO
var pitch_arm:=Vector4.ZERO
var contact:=Vector4.ZERO
var compression:=Vector4.ZERO
var velocity:=Vector3.ZERO
var road:=Vector3.ZERO
var pose:=Vector3.ZERO
var ready:=false

func fit(id:int,centers:Array[Vector3])->void:
	travel=STROKE[id]
	for i in 4:
		forward[i]=-centers[i].z
		lateral[i]=centers[i].x
	# Project the four forces into lift, pitch and roll. Use the contact
	# centres, which can be offset from the steering pivots.
	pitch_arm=forward/forward.length_squared()
	roll_arm=lateral/lateral.length_squared()
	ready=false

func _orient(ground:Vector4)->Vector3:
	return Vector3(ground.dot(UP)*.25,ground.dot(pitch_arm),ground.dot(roll_arm))

func _corners(plane:Vector3)->Vector4:
	return UP*plane.x+forward*plane.y+lateral*plane.z

func reset(ground:Vector4)->void:
	contact=ground
	road=_orient(ground)
	velocity=Vector3.ZERO
	ready=true

func advance(ground:Vector4,chassis:Load,dt:float,displaced:=false)->void:
	if not ready or displaced or dt>.21:
		reset(ground)
	elif dt>0.:
		# Limit damper speed over a sharp lip. Each tire comes up on a
		# different part of the curb and may unload its diagonal partner.
		var speed:=((ground-contact)/dt).clamp(-UP*.78,UP*.78)
		var count:=maxi(1,ceili(dt/STEP))
		var step:=dt/float(count)
		var omega:=TAU*chassis.tuning.x
		var damping:=2.*chassis.tuning.y*omega
		for j in count:
			var points:=contact.lerp(ground,float(j+1)/count)
			var stroke:=points-_corners(road)
			var change:=speed-_corners(velocity)
			# Two-stage rubber stops progressively stiffen compression.
			# The return stroke is damped more than compression.
			var rubber:=(stroke-UP*(travel*.64)).max(Vector4.ZERO)
			var restoring:=(stroke+rubber*1.81)*omega*omega
			var damping_force:=(change+change.min(Vector4.ZERO)*.24)*damping
			var response:=_orient(restoring+damping_force)
			velocity+=response*step
			road+=velocity*step
		contact=ground
	# Collision impulse and road displacement are independent of engine
	# load transfer. Combine once, then enforce the travel at each wheel.
	pose=road+Vector3(chassis.lift,chassis.pitch,chassis.bank)
	pose.y=clampf(pose.y,-.091,.084)
	pose.z=clampf(pose.z,-.115,.115)
	_limit_travel(ground)

func _limit_travel(ground:Vector4)->void:
	var limit:=ground-UP*travel
	# Distribute a hard stop over all three axes. This avoids kicking
	# the entire shell upward when only one front wheel hits the curb.
	for pass_index in 4:
		var error:=limit-_corners(pose)
		var i:=error.max_axis_index()
		if error[i]<=.00001:break
		var shift:=error[i]/3.
		pose.x+=shift
		pose.y=clampf(pose.y+shift/forward[i],-.091,.084)
		pose.z=clampf(pose.z+shift/lateral[i],-.115,.115)
	compression=ground-_corners(pose)
	var remaining:=maxf(.0,compression[compression.max_axis_index()]-travel)
	pose.x+=remaining
	compression-=UP*remaining
