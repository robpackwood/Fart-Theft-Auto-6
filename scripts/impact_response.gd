extends RefCounted

# A single contact between two cars in the road plane. Return the
# change in the first car's velocity, not a force that depends on dt.
# The other car receives the opposite impulse scaled by the mass ratio.
# The inverse moment here is per unit mass, measured about the centre.
static func inverse_inertia(span:float)->float:
	# Equivalent body length 1.67 times the axle spacing, width 1.96 m.
	return 12./(2.79*span*span+3.84)

static func wheelbase(car:Node3D)->float:
	return 2.58 if car.has_meta("wagon") else 2.636*float(car.get_meta("length_ratio",1.))

static func point_velocity(velocity:Vector3,spin:float,arm:Vector3)->Vector3:
	return velocity+Vector3(spin*arm.z,.0,-spin*arm.x)

static func impulse(normal:Vector3,relative:Vector3,arm:Vector3,other_arm:Vector3,
		inertia_a:float,inertia_b:float,ratio:float,rebound:float,friction:float)->Vector3:
	var approach:=-relative.dot(normal)
	if approach<=.0001:return Vector3.ZERO
	var tangent:=Vector3.UP.cross(normal)
	# The same impulse can change the speed of the contact through
	# rotation as well as translation. Keep the cross term for scrapes.
	var na:=arm.cross(normal).y
	var nb:=other_arm.cross(normal).y
	var ta:=arm.cross(tangent).y
	var tb:=other_arm.cross(tangent).y
	var nn:=1.+inertia_a*na*na+ratio*(1.+inertia_b*nb*nb)
	var tt:=1.+inertia_a*ta*ta+ratio*(1.+inertia_b*tb*tb)
	var nt:=inertia_a*na*ta+ratio*inertia_b*nb*tb
	var stop:=approach*(1.+rebound)
	var slip:=relative.dot(tangent)
	var shear:=(-slip*nn-nt*stop)/(nn*tt-nt*nt)
	var pressure:=(stop-nt*shear)/nn
	# A pair of panels can stick at low slip. Once friction is used
	# up, constrain the sliding response and solve again for pressure.
	if absf(shear)>friction*pressure:
		var edge:=signf(shear)*friction
		pressure=stop/maxf(.25,nn+nt*edge)
		shear=pressure*edge
	return normal*pressure+tangent*shear
