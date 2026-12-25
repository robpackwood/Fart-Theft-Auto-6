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

func jumps()->bool:
	var sea:=preload("res://scripts/power_course.gd").new()
	sea.add_child(sea.water)
	sea.add_child(sea.spray)
	sea.water.shore=preload("res://scripts/island.gd").new()
	sea.axis=Vector2(.286173,-.958178)
	sea.side=Vector2(-sea.axis.y,sea.axis.x)
	var gravity:=.0
	var speed_error:=.0
	var largest:=.0
	var samples:=0
	var turns:=.0
	for hz:int in [30,60,144]:
		var dt:=1./hz
		for i in 3:
			var path:=preload("res://scripts/breach.gd").new()
			var span:float=[9.353,3.79,7.94][i]
			var pos:=Vector2(165.,-1.2)
			var up:=.0
			for tick in int(span*hz):
				var t:=tick*dt
				sea.water.clock=23.+t
				var pace:=Vector2(5.3,.0)
				if t>1.251 and t<1.63:pace=Vector2(9.71,7.83)
				elif t>1.63 and t<2.:pace=Vector2(-.5,-6.)
				pos+=pace*dt
				var last:=path.position
				var old:=path.y
				var tangent:=path.heading
				path.step(i,t,dt,span,pos,pace,sea)
				var vy:=(path.y-old)/dt
				if tick:
					largest=maxf(largest,last.distance_to(path.position)/dt)
					turns=maxf(turns,absf(tangent.angle_to(path.heading))/dt)
				if absf(path.phase)<.385:
					samples+=1
					gravity=maxf(gravity,absf((vy-up)/dt+9.81))
					var v:=(path.position-last)/dt
					speed_error=maxf(speed_error,v.distance_to(path.heading*path.velocity.length()))
				up=vy
	sea.free()
	print("Breach samples ",samples," gravity error ",gravity," horizontal error ",speed_error," top speed ",largest," turn ",turns)
	return samples>960 and gravity<.0001 and speed_error<.039 and largest<13. and turns<4.3

func _initialize()->void:
	if not jumps():
		quit(1)
		return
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
