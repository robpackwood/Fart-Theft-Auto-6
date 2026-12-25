extends SceneTree
const Stroke:=preload("res://scripts/front_crawl.gd")
const Water:=preload("res://scripts/swim_water.gd")
func trace_error(hz:int)->float:
	var foam:=preload("res://scripts/swim_foam.gd").new()
	var base:=Vector2(286.,-791.)
	var v:=Vector2(-1.4,-4.76)
	for i in (hz*2+1):
		var t:=float(i)/hz
		foam.track(0,base+v*t,t,1.)
	if foam.cursor!=floori(2./foam.INTERVAL):return INF
	var drift:=.0
	for i in foam.cursor:
		var item:=foam.marks[i]
		drift=maxf(drift,item.at.distance_to(base+v*(i+1)*foam.INTERVAL))
	foam.track(0,base,2.01,1.)
	foam.track(0,base,2.1,1.)
	if foam.cursor!=floori(2./foam.INTERVAL):return INF
	return drift

func _initialize()->void:
	for hz:int in [30,60,144]:
		var drift:=trace_error(hz)
		print("Foam path at ",hz," Hz error ",drift)
		if drift>.001:
			quit(1)
			return
	var min_dot:=1.
	var error:=.0
	var highest:=.0
	var lowest:=.0
	for side:float in [-1.,1.]:
		var prev:=Basis.IDENTITY
		for i in 361:
			var point:=Stroke.sample(Stroke.HAND,i/360.)
			var bend:=Stroke.sample(Stroke.POLE,i/360.)
			point.x*=side
			bend.x*=side
			var arm:=Stroke.arm_frame(point,bend)
			var angle:=acos(clampf((point.length_squared()-.289*.289-.237*.237)/(2.*.289*.237),-.9999,.9999))
			var wrist:=arm*(Vector3.DOWN*.289+Basis(Vector3.RIGHT,angle)*Vector3.DOWN*.237)
			error=maxf(error,point.distance_to(wrist))
			highest=maxf(highest,wrist.z)
			lowest=minf(lowest,wrist.z)
			if i>0:min_dot=minf(min_dot,prev.x.dot(arm.x))
			prev=arm
	print("SCENE wrist error ",error," greatest turn ",rad_to_deg(acos(min_dot))," swing ",highest-lowest)
	if error>.002 or min_dot<.967 or highest-lowest<.527:
		quit(1)
		return
	var water:=Water.new()
	water.shore=preload("res://scripts/island.gd").new()
	var worst:=.0
	for i in 3840:
		var angle:=TAU*i/3840.
		var edge:Vector2=water.shore.shore(angle)
		var axis:=Vector2.from_angle(angle)
		axis/=700.*(axis/Water.BOUNDS).length()
		for d:float in [-1.,.0,6.51,29.,45.]:
			worst=maxf(worst,absf(water.depth(edge+axis*d)-d))
	water.free()
	print("Maximum depth error within surf ",worst)
	if worst>.0015:
		quit(1)
		return
	print("PASS swim_stroke")
	quit()
