extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

# Exercise the real player joints at fixed intervals through the stride
# without instantiating the whole island or reading any player settings.
const Hero := preload("res://scripts/cartoon_hero.gd")
const Stride := preload("res://scripts/stride.gd")
class Street extends Node3D:
	var jump_height := 0.
	var running := false
	var current_car: Node3D
	var nitrous := {"power":0.}
	var impact_cooldown := 0.
	var wet := true
	var backlot := {"carrying":false}
	var curb := false
	var boxing := preload("res://scripts/wind_boxing.gd").new()
	var city: Node3D = self
	var runner := preload("res://scripts/runner.gd").new()
	var Relief: Node3D = self
	func wet_footstep_height(at: Vector3) -> float:
		return .115 if curb and at.x>0. else .023
	func clear_at(_point: Vector3,_radius: float) -> bool: return true
	func ground(_at: Vector3) -> float: return 0.

var hero := Hero.new()
var street := Street.new()
var actor := Node3D.new()
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if ok:
		print("OK ",what)
	else:
		failed += 1
		push_error(what)

func pace(speed: float) -> void:
	var length := Stride.length_at(speed)
	var slip := 0.
	var hip_rate := 0.
	var flat := 0
	var low := INF
	var touch := INF
	var last_position := Vector3.ZERO
	var hip := 0.
	hero.speed = speed/Stride.SPRINT
	for k in range(-1,241):
		var u := k/120.
		actor.position.z = -u*length
		hero.stride = PI*u
		hero._pose(0.)
		var foot: Transform3D = hero.feet[0].global_transform
		var ball := foot*Vector3(0,-.09,-.126)
		var heel := foot*Vector3(0,-.09,.055)
		var sole := minf(ball.y,heel.y)
		for p in [Vector3(0,-.087,.074),Vector3(0,-.084,-.174),Vector3(0,-.076,-.197),Vector3(0,-.074,-.207)]:
			sole = minf(sole,(foot*p).y)
		if k>=0:
			hip_rate = maxf(hip_rate,absf(hip-hero.pelvis.position.y)*speed*120./length)
			low = minf(low,sole)
			if k==0: touch = sole
			if sole<.019 and absf(heel.y-ball.y)<.009 and k>0:
				slip += absf(ball.z-last_position.z)
				flat += 1
		hip = hero.pelvis.position.y
		last_position = ball
	print("Motion %.2f m/s, slide %.2f mm, lowest %.3f, landing %.3f, hip speed %.2f" % [speed,1000.*slip,low,touch,hip_rate])
	check(slip<.001 and flat>20 and low>.004 and touch<.012 and hip_rate<2.6,"Continuous ground contact at %.2f m/s" % speed)

const Fingers := preload("res://tests/hand_samples.gd")

func fitted_waist() -> void:
	# The inseams are duplicated across articulated legs. Reconstruct
	# the full-weight belt transform used by the player material.
	var cut:=Hero.Denim
	var edge:=[]
	for piece in hero.trousers:
		var panel:=PackedVector3Array()
		var xyz:PackedVector3Array=piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for k in range(0,xyz.size(),cut.COUNT+1):
			if xyz[k].y<cut.JOIN-.0001:continue
			panel.append(xyz[k])
			panel.append(xyz[k+cut.COUNT])
		edge.append(panel)
	var gap:=.0
	for j in 65:
		hero.speed=1.
		hero.stride=TAU*j/64.
		if j==64:hero.ride_pose(.016,.36,.05,.0,.0)
		else:hero._pose(.5 if j>=32 else .0)
		var target:=[]
		for i in 2:
			var q:Vector4=ObjectValues.read(hero.trousers[i], "belt_rotation")
			var origin:Vector3=ObjectValues.read(hero.trousers[i], "waist")
			var local:=Transform3D(Basis(Quaternion(q.x,q.y,q.z,q.w)),origin)
			target.append(hero.legs[i].transform*local*edge[i])
		for k in target[0].size():
			# The mirrored panel winds in the opposite direction.
			gap=maxf(gap,target[0][k].distance_to(target[1][k^1]))
	check(edge[0].size()>24 and gap<.00001,"Centre seam holds in stride, on a kick and on the ride")
	hero.speed=0.
	hero._pose(0.)

func hand_swing() -> void:
	var time := hero.clock
	var closest := INF
	var count := 0
	for speed: float in [0.,.12,.22,.36,.48,.62,.71,.81,.9,1.]:
		hero.speed = speed
		hero._pose(0.)
		var shapes := [Fingers.held_points(hero.palms[0],hero.grip),Fingers.held_points(hero.palms[1],hero.grip)]
		for steer: float in [-.37,0.,.37]:
			hero.turn = steer
			for j in 36:
				hero.stride = TAU*j/36.
				hero.clock = hero.stride+1.
				for kick: float in [0.,.5,.75,1.]:
					hero._pose(kick)
					for i in 2:
						var wrist := hero.body.transform*hero.arms[i].transform*hero.elbows[i].transform*hero.wrists[i].transform
						var to_leg := hero.legs[i].transform.affine_inverse()*wrist
						var points: PackedVector3Array = shapes[i]
						# Sample the skin against the upper leg in the leg's own frame.
						for k in range(0,points.size(),27):
							var p := to_leg*points[k]
							if p.y>.06 or p.y<-.35:continue
							var taper := smoothstep(.09,.34,-p.y)
							var r := Vector2(p.x/(.095-.021*taper),(p.z-.005)/(.113-.031*taper))
							closest = minf(closest,r.length_squared())
					count += 1
	print(count," arm positions, minimum normalized radius ",sqrt(closest))
	check(closest>1. and closest<2., "Thumb and fingertips clear the thigh on straight and turning strides")
	hero.speed = 0.
	hero.turn = 0.
	hero.clock = time
	hero._pose(0.)
	check(hero.grip==0. and hero.palms[0].mesh==hero.palms[1].mesh and
		hero.palms[0].basis.determinant()*hero.palms[1].basis.determinant()<0., "Shared mirrored relaxed hands")
	street.boxing.ready = .41
	hero._pose(0.)
	check(hero.grip>.25 and hero.grip<.75,"Fingers start closing as the player raises their hands")
	street.boxing.ready = 1.
	hero._pose(0.)
	check(hero.grip==1.,"Fists close in guard")
	street.boxing.block = true
	hero._pose(0.)
	for i in 2:
		var fist := hero.wrists[i].to_global(Vector3(0,-.066,0))
		check(fist.y>hero.head.global_position.y and fist.z<-.225,"Guard covers cheek "+str(i))
	street.boxing.block = false
	street.boxing.glove = 1.
	for i in 2:
		street.boxing.left = i==0
		hero._pose(0.)
		var fist := hero.wrists[i].to_global(Vector3(0,-.066,0))
		check(absf(fist.x)<.092 and fist.z<-.762 and fist.y>1.327,"Strike crosses the center "+str(i))
	street.boxing.glove = 0.
	street.boxing.ready = 0.

func expressions() -> void:
	hero.speed = 1.
	for i in 60:hero.perform(1./60.,0.)
	check(hero.mood.x>.95 and hero.mood.w==0.,"Runner breathes under exertion")
	hero.speed = 0.
	for i in 7:hero.perform(1./60.,1.)
	check(hero.mood.w>.96 and hero.mood.z==0.,"Squeeze before release")
	for i in 29:hero.perform(1./60.,0.)
	check(hero.mood.w==0. and hero.mood.z>.9,"Delayed laugh")
	for i in 180:hero.perform(1./60.,0.)
	check(hero.mood==Vector4.ZERO,"Relax after recovery")
	street.boxing.ready = 1.
	street.boxing.hurt = .4
	for i in 20:hero.perform(1./60.,0.)
	check(hero.mood.y>.95 and hero.mood.w>.96,"Brace and wince during a bout")
	street.boxing.ready = 0.
	street.boxing.hurt = 0.
	street.current_car = Node3D.new()
	street.add_child(street.current_car)
	street.current_car.set_meta("yaw_rate",1.)
	street.nitrous.power = 1.
	for i in 60:hero.perform(1./60.,0.)
	var shape:Vector4 = hero.face.finish.get_shader_parameter("effort")
	var eyes:Vector2 = hero.face.finish.get_shader_parameter("attention")
	check(eyes.x>.002 and shape.z>.6 and shape==hero.mood,"Seated driver looks into the turn and grins on boost")
	street.impact_cooldown = 1.1
	for i in 8:hero.perform(1./60.,0.)
	check(hero.mood.w>.95,"Impact reaches the driver")
	street.current_car = null

func run() -> void:
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.clock = .8
	for speed:float in [.9,1.55,2.7,4.92,6.3,8.05]:
		pace(speed)
	hero.speed = 0.
	street.curb = true
	actor.position = Vector3.ZERO
	hero._pose(0.)
	check(absf(hero.feet[0].global_position.y-Stride.ANKLE)<.002 and absf(hero.feet[1].global_position.y-Stride.ANKLE-.092)<.002, "Both feet planted on opposite sides of a curb")
	var rain := preload("res://scripts/wet_footsteps.gd").new()
	street.add_child(rain)
	rain.contact(actor,street,true,0.,4.92,.02)
	rain.contact(actor,street,false,0.,4.92,PI+.1)
	check(rain.prints.size()==2 and rain.prints.slots[0].g<0. and rain.prints.slots[1].g>0.,"Wet strikes alternate soles")
	rain.contact(actor,street,true,2.,4.92,0.)
	check(rain.prints.size()==4,"Landing creates two splashes")
	rain.advance(.83,true)
	check(rain.prints.size()==0,"All splashes retire")
	street.curb = false
	hand_swing()
	expressions()
	for i in 24:hero.ride_pose(.016,.3,.0,.2,.0)
	check(absf(hero.knees[0].global_position.y-hero.pelvis.global_position.y)<.04 and hero.feet[0].global_position.y>.43,"Seated thighs stay level and feet clear the basket floor")
	hero._pose(.0)
	check(absf(hero.feet[1].global_position.y-Stride.ANKLE)<.008 and absf(hero.arms[0].position.x+.198)<.01,"Stance and shoulder pivots after the ride")
	for id in [1,2]:
		hero.choose_lead(id)
		fitted_waist()
		hand_swing()
	street.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if not failed: print("PASS footwork")
	quit(failed)
