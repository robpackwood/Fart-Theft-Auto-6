extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Grid := preload("res://scripts/street_grid.gd")
const Clearance := preload("res://scripts/road_clearance.gd")
const Island := preload("res://scripts/island.gd")
var fails := 0
var random := RandomNumberGenerator.new()

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("FAIL " + label)
		fails += 1
	else:
		print("OK ",label)

func bins() -> void:
	var grid:=Grid.new()
	var nodes:Array[Node3D]=[]
	for i in 80:
		var actor:=Node3D.new()
		nodes.append(actor)
		actor.position=Vector3((i%8-4)*12.0,0,(i/8-5)*12.0)
	var complete:=true
	for cycle in 6:
		grid.begin(nodes)
		for i in nodes.size():
			var old:=nodes[i].position
			nodes[i].position+=Vector3(14.03,-.01,-12.01)
			grid.moved(nodes[i], old)
			for r:float in [.59,1.71,5.4,6.0,15.0]:
				var point:=nodes[i].position+Vector3(0,0,r)
				var candidates:=grid.around(point,r)
				for other in nodes:
					if other.position.distance_squared_to(point)<=r*r and other not in candidates:
						complete=false
	check(complete,"Live queries keep all nearby actors across positive and negative cell boundaries")
	var maximum:=grid.bins.size()
	for i in 800:
		for actor in nodes:
			actor.position.x += 12.0
		grid.begin(nodes)
	check(maximum==grid.bins.size() and grid.lookup.size()<=80,"Novel blocks reuse the same backing bins")
	nodes.reverse()
	for i in 10:nodes.pop_back().free()
	grid.begin(nodes)
	var unique:={}
	for group in grid.bins:
		for item in group:unique[item]=true
	check(unique.size()==70,"Retiring an actor removes it from all bins")
	for actor in nodes:actor.free()

func bits() -> void:
	var mask:=Clearance.new()
	var found:=true
	for x in [-1024,-992,-65,-33,-32,-31,-1,0,1,30,31,32,33,62,63,64,1023]:
		for z in [-768,-2,3,767]:
			var p:=Vector2(x+.25,z+.25)
			found=found and mask.empty_sweep(p,p,true)
			mask.cover(Rect2(p,Vector2.ZERO))
			found=found and not mask.empty_sweep(p,p,true)
			if x>=-1022:
				found=found and not mask.empty_sweep(p-Vector2(2,0),p,true)
	check(found,"Static occupancy includes word breaks and map edges")
	check(not mask.empty_sweep(Vector2(1500,0),Vector2(1501,1),true),"Out-of-bounds queries use full checks")
	check(not mask.empty_sweep(Vector2(133,0),Vector2(134,3),true),"Bridges and river rails always use full checks")
	check(not mask.empty_sweep(Vector2(0,0),Vector2(23,0),false),"Large jumps retain the full sweep")
	check(mask.blocked.size()*4==384*1024,"Fixed 384 KiB road index")

func parity(g: Node3D) -> void:
	var city:Node3D=g.city
	var mask:Clearance=city.road_clearance
	check(mask.active,"The road index is active in the game")
	var poles:Array=city.island.palms.values()
	var walls:Array=city.island.lots.values()
	var spots:Array=city.obstacles.keys()
	var cars: Array[Node3D]=[]
	var models:={}
	for item:Node3D in g.vehicle_obstacles:
		var id:=int(item.get_meta("series",0))
		if not models.has(id):
			cars.append(item)
			models[id]=true
	var empty:Array[Node3D]=[]
	var walker: Node3D=g.people[0]
	var other: Node3D=g.people[1]
	var compared:=0
	var blocked:=0
	var agreements:=true
	for i in 16000:
		var a:=random.randf_range(-PI,PI)
		var b:=random.randf_range(-PI,PI)
		var p:=Vector2.from_angle(a)*random.randf_range(0.,3.8)
		match i%8:
			0: p+=Vector2(random.randf_range(-115.,115.),random.randf_range(-115.,115.))
			1: p+=poles[random.randi()%poles.size()]
			2: p+=Island.shore(b,random.randf_range(-4.,13.))
			3: p+=Vector2(138.+random.randf_range(-19.,19.),69.*random.randi_range(-3,3)+random.randf_range(-8.,8.))
			4: p+=Vector2(spots[random.randi()%spots.size()])*city.PROP_CELL
			5:
				var wall:Rect2=walls[random.randi()%walls.size()]
				p+=wall.position+Vector2(wall.size.x*.42,0.)
			6: p+=Vector2(23.*random.randi_range(-19,19),random.randf_range(-500.,500.))
			7: p+=Vector2(32.*random.randi_range(-13,13),23.*random.randi_range(-16,16))
		var car:=cars[random.randi()%cars.size()]
		var start:=Vector3(p.x,0,p.y)
		car.position=start
		car.rotation=Vector3(0,b,0)
		var goal:=start
		var angle:=b
		if i%3==0:angle+=random.randf_range(-.19,.19)
		else:goal+=Vector3(sin(a),0,cos(a))*random.randf_range(.01,.73)
		if (i/8)%2==1:
			car.set_meta("driving_into_water",true)
		else:
			car.remove_meta("driving_into_water")
		var pedestrians:=empty
		var traffic:=empty
		if i%10<3:
			walker.position=goal+Vector3(sin(a),0,cos(a))*1.1
			other.position=goal+Vector3(2.2,0,1.5)
			pedestrians=[walker,other]
		elif i%10==3 and cars.size()>1:
			var obstacle:=cars[0] if car!=cars[0] else cars[1]
			obstacle.position=goal+Vector3(1.8,0,-2.)
			traffic=[obstacle]
		elif i%10==4 and cars.size()>1:
			var distant:=cars[0] if car!=cars[0] else cars[1]
			distant.position=goal+Vector3(7.2,0,0)
			walker.position=goal+Vector3(0,0,4.1)
			traffic=[distant,car]
			pedestrians=[walker]
		mask.active=false
		var full:bool=city.car_fits(goal,angle,traffic,car,start,pedestrians)
		mask.active=true
		var fast:bool=city.car_fits(goal,angle,traffic,car,start,pedestrians)
		if not full:blocked+=1
		compared+=1
		if full!=fast:
			agreements=false
			print("Mismatch ", i, " at ", start, " to ", goal, " heading ",angle)
			break
	check(agreements and compared==16000 and blocked>2000 and blocked<15000 and cars.size()>=9,
		"Reference vs indexed clearance across %d models, %d moves and turns, %d obstructions"%[cars.size(),compared,blocked])
	var extra:=Node3D.new()
	g.add_child(extra)
	extra.position=Vector3(-23,0,0)
	extra.rotation.y=.53
	city.obstacle(extra, Vector3.ZERO, Vector2(.5,.8))
	check(not city.car_fits(extra.position,0.,empty,cars[0],extra.position),"A rotated prop registered after baking still blocks the car")

func walking(g: Node3D) -> void:
	var mask: Clearance = g.city.road_clearance
	check(g.city.foot_clearance.active and g.city.foot_clearance.blocked.size()==mask.blocked.size(), "Full island foot index is active")
	var car: Node3D = g.vehicle_obstacles[0]
	var cars: Array[Node3D] = [car]
	var empty: Array[Node3D] = []
	var blocked := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 65842
	for i in 24000:
		var p := Vector3(rng.randf_range(-950,950), .6, rng.randf_range(-710,710))
		if i % 3 == 0:
			p.x = rng.randi_range(-10,10) * g.city.BLOCK + rng.randf_range(-9,9)
		var delta := Vector3(rng.randf_range(-.28,.28), .01, rng.randf_range(-.28,.28))
		if i % 7 == 0:
			delta *= 3.0
		var radius: float = [.35, .42, .93, 1.2][i % 4]
		car.position = p + Vector3(rng.randf_range(-3,3), 0, rng.randf_range(-3,3))
		var nearby := cars if i % 5 < 2 else empty
		mask.active = false
		var expected: Vector3 = g.city.slide(p, delta, radius, nearby)
		mask.active = true
		if expected != g.city.slide(p, delta, radius, nearby):
			check(false, "Walking mismatch at %s motion %s radius %s" % [p, delta, radius])
			return
		if expected == p:
			blocked += 1
	check(blocked > 500 and blocked < 23500, "24,000 identical slides including cars, shore, steps and oversized radii")

func run() -> void:
	if not Driver.isolated_profile():
		quit(1)
		return
	random.seed=817561
	bits()
	bins()
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	parity(g)
	walking(g)
	await g.stop_title_audio()
	g.queue_free()
	await process_frame
	await create_timer(.25).timeout
	if not fails:print("PASS broad_phase")
	quit(fails)
