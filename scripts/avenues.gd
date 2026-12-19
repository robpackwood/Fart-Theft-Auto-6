extends RefCounted

# Keep cross streets and the original approaches to bridges intact. Each
# connector is tangent to its two east-west streets. Coefficients are shared
# with the terrain shader through the one vector array below.
const ROUTES:=[
	Vector4(161.,230.,115.,92.), Vector4(161.,276.,-161.,-138.),
	Vector4(-161.,-276.,161.,138.), Vector4(-161.,-230.,-115.,-92.)]
const NAMES:=["Tailwind Drive","Gale Pass","Brass Bend","Crosswind Way"]

static func route(p:Vector2)->int:
	return (2 if p.x<0 else 0)+(1 if p.y<0 else 0)

static func at(id:int,u:float)->Vector2:
	var r:Vector4=ROUTES[id]
	return Vector2(r.x+r.y*u,r.z+r.w*smoothstep(0.,1.,u))

static func distance_to_road(p:Vector2)->float:
	var r:Vector4=ROUTES[route(p)]
	var t:float=clampf((p.x-r.x)/r.y,0.,1.)
	var slope:=6.*t*(1.-t)*r.w/r.y
	return Vector2(p.x-r.x-r.y*t,(p.y-r.z-r.w*t*t*(3.-2.*t))/sqrt(1.+slope*slope)).length()

static func distance_to_grid(p:Vector2)->float:
	return minf(absf(fposmod(p.x,46.)-23.),absf(fposmod(p.y,46.)-23.))

static func draw(map:Control,offset:Vector2,scale:float,color:Color,width:float) -> void:
	for id in ROUTES.size():
		var bounds:=Rect2(offset+at(id,0.)*scale,(at(id,1.)-at(id,0.))*scale).abs().grow(width)
		if not bounds.intersects(Rect2(Vector2.ZERO,map.size)):continue
		var pts:=PackedVector2Array()
		for j in 49:
			pts.append(offset+at(id,j/48.)*scale)
		map.draw_polyline(pts,color,width,true)
