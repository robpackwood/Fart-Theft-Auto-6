extends RefCounted

# A shared distance scale keeps the turning line, checkpoint order, HUD
# and wrong-way checks consistent on both the grid and the curving avenues.
const Routes:=preload("res://scripts/race_routes.gd")
const STEP:=105.
const REACH:=7.8
const RADIUS:=6.
var main:=PackedVector2Array()
var directions:=PackedVector2Array()
var distances:=PackedFloat32Array()
var gate:=PackedFloat32Array()
var turn:=PackedInt32Array()
var corners:=PackedFloat32Array()
var length:=.0

static func flat(p:Vector3)->Vector2:
	return Vector2(p.x,p.z)

static func street(p:Vector2)->Vector3:
	return Vector3(p.x,.0,p.y)

static func right(d:Vector2)->Vector2:
	return Vector2(-d.y,d.x)

static func heading(d:Vector2)->float:
	return atan2(-d.x,-d.y)

func build(path:PackedVector2Array)->void:
	main=PackedVector2Array()
	for p in path:
		if main.is_empty() or main[-1].distance_squared_to(p)>.0001:main.append(p)
	distances.resize(main.size())
	directions.resize(main.size()-1)
	gate.clear()
	turn.clear()
	corners.clear()
	length=.0
	for i in directions.size():
		directions[i]=main[i].direction_to(main[i+1])
		distances[i]=length
		length+=main[i].distance_to(main[i+1])
	distances[-1]=length
	var from:=0.
	for i in range(1,main.size()):
		var finish:=i==main.size()-1
		var k:=.0 if finish else directions[i-1].cross(directions[i])
		if not finish and absf(k)<.32:continue
		var here:=distances[i]
		var count:=maxi(1,ceili((here-from)/STEP))
		for j in range(1,count):
			gate.append(lerpf(from,here,float(j)/count))
			turn.append(0)
		gate.append(here)
		turn.append(signi(roundi(k)))
		if not finish:corners.append(here)
		from=here

func set_event(id:String)->void:
	build(Routes.course(id))

func segment(m:float)->int:
	return clampi(distances.bsearch(m,false)-1,0,directions.size()-1)

func direction(m:float)->Vector2:
	return directions[segment(m)]

func point(m:float,lane:=0.)->Vector2:
	var i:=segment(m)
	var d:=directions[i]
	var p:=main[i]+d*(m-distances[i])
	if lane==0.:return p
	# Intersect the adjacent parallel lane lines, including at a right
	# angle. No sideways jump across the lane at a gate.
	var offset:=right(d)
	if i>0 and m<distances[i]+6.:
		var prev:=directions[i-1]
		offset+=d*prev.cross(d)/(1.+prev.dot(d))*(1.-smoothstep(distances[i],distances[i]+6.,m))
	if i+1<directions.size() and m>distances[i+1]-6.:
		var next:=directions[i+1]
		offset-=d*d.cross(next)/(1.+d.dot(next))*smoothstep(distances[i+1]-6.,distances[i+1],m)
	return p+offset*lane

func nearest(p:Vector2,low:float,high:float)->float:
	var first:=segment(low)
	var last:=segment(high)
	var best:=INF
	var result:=low
	for i in range(first,last+1):
		var along:=clampf(distances[i]+(p-main[i]).dot(directions[i]),low if i==first else distances[i],high if i==last else distances[i+1])
		var gap:=p.distance_squared_to(main[i]+directions[i]*(along-distances[i]))
		if gap<best:
			best=gap
			result=along
	return result

func previous(n:int)->float:
	return gate[n-1] if n else .0

func progress(p:Vector2,n:int)->float:
	if n>=gate.size():return length
	return nearest(p,previous(n)-REACH if n else -84.,gate[n])

func through(before:Vector2,after:Vector2,n:int)->bool:
	if n<0 or n>=gate.size():return false
	var m:=gate[n]
	var where:=point(m)
	if turn[n]!=0:
		# Let drivers cut the inside of an intersection, but never skip the
		# corner by driving down the neighbouring street.
		var near:=Geometry2D.get_closest_point_to_segment(where,before,after)
		return near.distance_squared_to(where)<=REACH*REACH
	var d:=direction(m)
	var a:=(before-where).dot(d)
	var b:=(after-where).dot(d)
	if a>.0 or b<.0 or b<=a:return false
	var cross:=before.lerp(after,-a/(b-a))
	return cross.distance_squared_to(where)<=RADIUS*RADIUS

func turn_at(m:float)->float:
	var i:=corners.bsearch(m)
	return corners[i] if i<corners.size() else INF

func smooth_point(m:float,lane:=0.)->Vector2:
	var c:=turn_at(m-6.75)
	if c>m+6.75:return point(m,lane)
	var u:=clampf((m-c+6.75)/13.5,.0,1.)
	var a:=point(c-6.75,lane)
	var b:=point(c,lane)
	var end:=point(c+6.75,lane)
	return a.bezier_interpolate(a.lerp(b,.74),end.lerp(b,.74),end,u)
