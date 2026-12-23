extends RefCounted

# Metres in plan view. The cutaway caps are waist-high on screen. In the
# simulation a partition stops both sight and sound, a sofa stops sight,
# and a low table or a chair only stops feet.
const EDGE:=Rect2(-7.9,-5.55,15.8,11.1)
const CLEARANCE:=.293
const START:=Vector2(.0,4.8)
const TARGETS:=[Vector2(-7.31,-2.84),Vector2(6.03,-4.16),Vector2(1.14,-5.29),Vector2(.0,5.49)]
const COVER:=[Vector2(-7.25,4.6),Vector2(7.37,2.82)]
const PATROLS:=[
	[Vector2(-5.62,-3.62),Vector2(-3.28,-2.93),Vector2(-3.4,2.22),Vector2(-5.65,3.55),Vector2(-6.49,1.14),Vector2(-6.62,-1.91)],
	[Vector2(3.46,-1.83),Vector2(.12,-2.93),Vector2(.02,-.79),Vector2(.47,1.88),Vector2(4.07,3.22),Vector2(6.76,1.28),Vector2(6.43,-1.71),Vector2(4.93,-3.17)]
]
const WALLS:=[
	Rect2(-2.71,-5.55,.22,1.79),Rect2(-2.71,-2.1,.22,3.21),Rect2(-2.71,2.93,.22,2.62),
	Rect2(2.46,-5.55,.22,2.56),Rect2(2.46,-1.28,.22,3.81),Rect2(2.46,4.29,.22,1.26),
	Rect2(-2.49,-1.72,1.78,.22),Rect2(.94,-1.72,1.52,.22)
]
const FIXTURES:={
	"range":Rect2(-7.9,-5.55,4.68,.98),
	"pantry":Rect2(-7.9,-4.57,.96,3.82),
	"island":Rect2(-6.07,-.64,2.06,1.17),
	"washer":Rect2(-7.9,4.14,2.,1.41),
	"herbs":Rect2(-4.14,4.7,1.43,.85),
	"bed":Rect2(-2.47,-5.55,1.825,2.18),
	"clock":Rect2(.78,-5.55,.72,.47),
	"umbrella":Rect2(-2.49,3.74,.75,1.81),
	"screen":Rect2(1.56,.19,.9,1.71),
	"desk":Rect2(4.74,-4.68,2.56,1.05),
	"stacks":Rect2(3.06,-5.55,1.12,1.01),
	"chest":Rect2(7.23,-2.8,.67,2.51),
	"couch":Rect2(3.91,.64,2.18,1.14),
	"tv":Rect2(7.1,1.94,.8,1.94),
	"fern":Rect2(6.29,4.64,1.61,.91)
}
const LOW:=["herbs","umbrella","fern","bed","clock","stacks"]
var floor_space:=EDGE.grow(-CLEARANCE)
var contacts:Array[Rect2]=[]
var cover:Array[Rect2]=[]
var collision:Array[Rect2]=[]
var graph:=AStar2D.new()
var nodes:=PackedVector2Array()

func _init()->void:
	for wall:Rect2 in WALLS:
		contacts.append(wall)
		cover.append(wall)
	for key in FIXTURES:
		contacts.append(FIXTURES[key])
		if key not in LOW:cover.append(FIXTURES[key])
	for item in contacts:collision.append(item.grow(CLEARANCE))
	# Corners make a compact visibility graph. Only the first and last
	# links change when somebody hears a fart or switches destinations.
	for item in collision:
		var rect:=item.grow(.026)
		for x in [rect.position.x,rect.end.x]:
			for z in [rect.position.y,rect.end.y]:
				var corner:=Vector2(x,z)
				if free_point(corner):
					graph.add_point(nodes.size(),corner)
					nodes.append(corner)
	for i in nodes.size():
		for j in i:
			if straight(nodes[i],nodes[j]):graph.connect_points(i,j)

func free_point(p:Vector2)->bool:
	if not floor_space.grow(.0001).has_point(p):return false
	for area in collision:
		if area.grow(-.0002).has_point(p):return false
	return true

# Return the fraction of the ray at first contact. The tiny offset in
# straight() lets a character travel along the face they are touching.
static func intercept(p:Vector2,d:Vector2,r:Rect2)->float:
	var a:=r.position-p
	var b:=r.end-p
	var lo:=.0
	var hi:=1.
	if absf(d.x)<.000001:
		if a.x>.0 or b.x<.0:return 1.
	else:
		lo=maxf(lo,(a.x if d.x>.0 else b.x)/d.x)
		hi=minf(hi,(b.x if d.x>.0 else a.x)/d.x)
		if lo>hi:return 1.
	if absf(d.y)<.000001:
		if a.y>.0 or b.y<.0:return 1.
	else:
		lo=maxf(lo,(a.y if d.y>.0 else b.y)/d.y)
		hi=minf(hi,(b.y if d.y>.0 else a.y)/d.y)
	return lo if lo<=hi else 1.

func straight(p:Vector2,q:Vector2)->bool:
	for rect in collision:
		if intercept(p,q-p,rect.grow(-.001))<.99999:return false
	return true

func reach(p:Vector2,d:Vector2)->float:
	var f:=1.
	for rect in cover:
		f=minf(f,intercept(p,d,rect))
	return f

func audible(p:Vector2,q:Vector2,range_m:float)->bool:
	var distance:=p.distance_to(q)
	if distance>range_m:return false
	for rect:Rect2 in WALLS:
		if intercept(p,q-p,rect)<1.:distance+=2.55
	return distance<=range_m

func slide(p:Vector2,motion:Vector2)->Vector2:
	# Substeps let the same controller handle held sticks on a slow frame.
	var steps:=maxi(1,ceili(motion.length()/.18))
	var v:=motion/steps
	for i in steps:
		var q:=(p+v).clamp(floor_space.position,floor_space.end)
		for axis in 2:
			var next:=p
			next[axis]=q[axis]
			for rect in collision:
				if rect.grow(-.0001).has_point(next):
					next[axis]=(rect.position if v[axis]>.0 else rect.end)[axis]
			p=next
	return p

func route(p:Vector2,q:Vector2)->PackedVector2Array:
	if straight(p,q):return PackedVector2Array([q])
	var start:=nodes.size()
	graph.add_point(start,p)
	graph.add_point(start+1,q)
	for i in nodes.size():
		if straight(nodes[i],p):graph.connect_points(start,i)
		if straight(nodes[i],q):graph.connect_points(start+1,i)
	var path:=graph.get_point_path(start,start+1)
	graph.remove_point(start)
	graph.remove_point(start+1)
	if not path.is_empty():path.remove_at(0)
	return path
