extends RefCounted

# Set down the car and its driver together or reject the whole spot.
static func park(g:Node3D,car:Node3D,at:Vector3,heading:float)->Vector3:
	car.position=at
	car.rotation=Vector3(0,heading,0)
	if not g.city.car_fits(at,heading,g.vehicle_obstacles,car,at,g.people):return Vector3.INF
	return g.city.car_exit_point(car,g.vehicle_obstacles,g.people)

static func tow(g:Node3D,car:Node3D,from:Vector3)->Vector3:
	var original:=car.transform
	var q:=Vector2(from.x,from.z)
	var angle:=q.angle()
	var coast:bool=g.city.island.inland(q)<48.
	if coast:
		for i in 45:
			var theta:=angle+ceili(i*.5)*(.012 if i%2 else -.012)
			for inset:float in [37.35,42.65]:
				var p:Vector2=g.city.island.shore(theta,inset)
				if p.distance_squared_to(q)<25.:continue
				var facing:Vector2=p-g.city.island.shore(theta-.004,inset)
				var foot:=park(g,car,Vector3(p.x,0,p.y),atan2(facing.x,facing.y))
				if foot.is_finite():return foot
	# The closest through avenue on either side of the river is on the
	# same 23 m grid as downtown. Never relocate onto the middle of a span.
	var x:=roundf(q.x/23.)*23.
	if maxf(absf(q.x),absf(q.y))>g.city.LIMIT and absf(q.x)>12.:
		x=roundf((q.x-23.)/46.)*46.+23.
	if absf(x-138.)<.1:x=115. if q.x<g.city.island.river.center(q.y) else 161.
	for i in 40:
		var z:=q.y+ceili(i*.5)*(6. if i%2 else -6.)
		for lane:float in [2.55,-2.55]:
			if Vector2(x+lane,z).distance_squared_to(q)<25.:continue
			var foot:=park(g,car,Vector3(x+lane,0,z),0. if lane>0. else PI)
			if foot.is_finite():return foot
	for i in 48:
		var foot:=park(g,car,Vector3(-20.45-float(i%4)*23.,0,6.*floorf(i*.25)),0.)
		if foot.is_finite():return foot
	car.transform=original
	return Vector3.INF
