extends RefCounted
# Two damped masses follow an anchor on the chest. Wind and the inertia
# of the loose edge act in metres. Keeping both velocities in world space
# lets the hem trail the outside shoulder in a turn.
var previous:=Vector3.INF
var velocity:=Vector3.ZERO
var panel:=Vector3.ZERO
var hem:=Vector3.ZERO
var upper_rate:=Vector3.ZERO
var edge_rate:=Vector3.ZERO
var turn:=.0
var facing:=Vector3.ZERO
var twist:=.0

func reset()->void:
	previous=Vector3.INF

func step(anchor:Transform3D,dt:float,damp:float)->Vector4:
	var point:=anchor.origin
	var axis:=anchor.basis.orthonormalized()
	if not previous.is_finite() or dt>.16 or dt<.00001 or previous.distance_squared_to(point)>1.44:
		previous=point
		facing=axis.z
		velocity=Vector3.ZERO
		panel=Vector3.ZERO
		hem=Vector3.ZERO
		upper_rate=Vector3.ZERO
		edge_rate=Vector3.ZERO
		twist=.0
		turn=.0
		return Vector4.ZERO
	var speed:=(point-previous)/dt
	var spin:=facing.cross(axis.z).y/dt
	var accel:=(speed-velocity).limit_length(18.*dt)/dt
	velocity=speed
	previous=point
	facing=axis.z
	var drag:=(-.56*accel-1.08*speed).limit_length(12.)*(1.-.45*damp)
	var count:=maxi(1,ceili(dt*120.))
	var h:=dt/count
	for i in count:
		upper_rate+=(drag-panel*676.-upper_rate*(34.+9.*damp))*h
		panel=(panel+upper_rate*h).limit_length(.014)
		edge_rate+=((panel-hem)*376.-edge_rate*(19.+7.*damp)+drag*.47)*h
		hem=(hem+edge_rate*h).limit_length(.026)
		turn+=(-spin*.63-225.*twist-17.*turn)*h
		twist=clampf(twist+turn*h,-.014,.014)
	var shift:=axis.transposed()*(hem*.84+panel*.16)
	return Vector4(shift.x,shift.y,shift.z,twist)
