extends RefCounted

# Leg targets are expressed on a flat street. The existing curb probes
# and IK solve the final height after each target is placed.
const Stride:=preload("res://scripts/stride.gd")

class Shoe:
	var at:=Vector3.ZERO # ankle X, clearance over the tread, ankle Z
	var yaw:=.0
	var pitch:=.0
	var held:=false
	var correction:=Vector3.ZERO
	var twist:=.0
	var start:=Vector3.ZERO
	var start_yaw:=.0
	var start_pitch:=.0
	var delay:=.0
	var duration:=.19
	var arc:=.0
	var support:=.0

var feet:Array[Shoe]=[Shoe.new(),Shoe.new()]
var live:=false
var fresh:=true
var frame:=Transform3D.IDENTITY
var change:=Transform3D.IDENTITY
var seconds:=.0
var speed:=.0
var elapsed:=.0
var stopping:=false
var active:=false

func reset()->void:
	live=false
	active=false
	stopping=false
	elapsed=.0

func _stop()->void:
	stopping=true
	elapsed=.0
	# Put down the airborne shoe first. The support foot waits for
	# the transfer of weight before taking a shorter step into idle.
	var first:=int(feet[1].at.y>feet[0].at.y)
	if feet[0].held!=feet[1].held:first=int(feet[0].held)
	if not feet[0].held && not feet[1].held:first=1-first
	for i in 2:
		var shoe:=feet[i]
		shoe.start=shoe.at
		shoe.start_yaw=shoe.yaw
		shoe.start_pitch=shoe.pitch
		shoe.delay=.0
		# A sprint may leave the trailing heel far above the street.
		# Allow distance for the follow-through, even after a hard brake.
		var side:=float(2*i-1)
		var reach:=shoe.at.distance_to(Vector3(side*.14,.0,side*.11))
		shoe.duration=clampf(.108+.36*reach,.184,.388)
		shoe.arc=.041 if first==i else .029
		shoe.held=false
	if feet[1-first].at.y<.023:
		feet[1-first].delay=feet[first].duration*.79

func begin(root:Transform3D,dt:float,meters:float)->void:
	if dt<=.00001 or dt>.114 or not root.is_finite():
		reset()
		return
	seconds=dt
	var plane:=Transform3D(Basis(Vector3.UP,root.basis.get_euler().y),root.origin*Vector3(1,0,1))
	change=plane.inverse()*frame
	fresh=not live or change.origin.length()>.024+12.*dt or absf(change.basis.get_euler().y)>.125+17.*dt
	frame=plane
	var braking:=speed-meters>dt*9.
	if fresh:
		stopping=false
		elapsed=.0
	elif stopping:
		if meters>.13 && meters>=speed-.001:
			stopping=false
			elapsed=.0
	elif speed>.075 && (meters<=.075 or (braking && meters<1.9)):
		_stop()
	elif speed<=.075 && meters>.075:
		elapsed=.0
	elapsed+=dt
	speed=meters
	live=true
	active=true

func place(i:int,step:Vector3,lateral:float,yaw:float,phase:float)->Vector3:
	var shoe:=feet[i]
	var side:=float(2*i-1)
	var old:=change*shoe.at
	var old_yaw:=shoe.yaw+change.basis.get_euler().y
	var roll:=Stride.grounded(.0,step.z).x
	var want:=Vector3(side*.092+lateral,maxf(.0,step.y-Stride.ankle_height(step.z)),-step.x+roll)
	var pitch:=step.z
	var unit:=fposmod(phase,TAU)/PI
	var span:=Stride.contact_span(Stride.length_at(speed))
	var landed:=unit<=span && speed>.075
	if fresh:
		shoe.held=false
		shoe.correction=Vector3.ZERO
		shoe.twist=.0
	var flying:=maxf(.0,minf(unit-span,2.-unit))
	shoe.support=1.-smoothstep(.0,.13,flying)
	if stopping:
		shoe.start=change*shoe.start
		shoe.start_yaw+=change.basis.get_euler().y
		var progress:=clampf((elapsed-shoe.delay)/shoe.duration,.0,1.)
		# Finish on the two rest targets even if the current stride is
		# still decelerating through its final fraction of a cycle.
		want.y=.0
		want.z=side*.11
		pitch=.0
		yaw=-side*.26
		var blend:=smoothstep(.0,1.,progress)
		var rise:=sin(PI*progress)
		var reach:=shoe.start.distance_to(want)
		want=shoe.start.lerp(want,blend)
		want.y+=shoe.arc*rise*rise*smoothstep(.014,.104,reach)
		pitch=lerpf(shoe.start_pitch,pitch,blend)
		yaw=lerp_angle(shoe.start_yaw,yaw,blend)
		shoe.support=1.-smoothstep(.001,.025,want.y)
		landed=false
		if i==1 and elapsed>=maxf(feet[0].delay+feet[0].duration,feet[1].delay+feet[1].duration):stopping=false
	elif speed>.075:
		if landed && shoe.held && not fresh:
			# Keep the sole in world space through the flat part. Let
			# extreme cuts release as the leg reaches its safe envelope.
			shoe.correction=(old-want)*Vector3(1.,.0,1.)
			shoe.correction.x=clampf(shoe.correction.x,-.096,.096)
			shoe.correction.z=clampf(shoe.correction.z,-.128,.128)
			shoe.twist=clampf(angle_difference(yaw,old_yaw),-.55,.55)
		elif landed:
			shoe.correction=Vector3.ZERO
			shoe.twist=.0
		# Release the offset as the foot leaves the ground, not at toe-off.
		var carry:=1.-smoothstep(.0,.42,(unit-span)/(2.-span))
		want+=shoe.correction*carry
		yaw+=shoe.twist*carry
		if not fresh && elapsed<.113:
			var amount:=smoothstep(.0,.113,elapsed)
			want=old.lerp(want,amount)
			pitch=lerpf(shoe.pitch,pitch,amount)
			yaw=lerp_angle(old_yaw,yaw,amount)
		if not fresh:
			# The support interval changes quickly during acceleration.
			# Limit recovery speed without moving the gameplay root.
			var max_speed:=4.4+speed*1.83
			want=old.move_toward(want,seconds*max_speed)
			pitch=move_toward(shoe.pitch,pitch,seconds*14.)
	else:
		shoe.support=1.
		landed=false
	want.x=side*clampf(want.x*side,.056,.256)
	want.z=clampf(want.z,-.336,.432+.219*smoothstep(.035,.174,want.y))
	shoe.at=want
	shoe.yaw=yaw
	shoe.pitch=pitch
	shoe.held=landed
	return Vector3(Stride.grounded(-want.z,pitch).x,Stride.ankle_height(pitch)+want.y,pitch)
