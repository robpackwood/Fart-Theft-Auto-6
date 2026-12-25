extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const STEP := 1.0/60.0
var g: Node3D
var car: Node3D
var target: Node3D
var drive: RefCounted
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ",label)
	else:
		push_error("FAIL "+label)
		failures += 1

func setup(speed: float, across := true) -> void:
	g.vehicle_effects.release_driver(car)
	g.rollovers.reset(target)
	target.position = Vector3(0,0,-7.0)
	target.rotation = Vector3(0,PI*0.5 if across else 0.0,0)
	target.set_meta("collision_kick",Vector3.ZERO)
	target.set_meta("wake_velocity",Vector3.ZERO)
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	car.set_meta("speed",speed)
	drive = g.vehicle_effects.control(car)

func brush() -> void:
	var empty:Array[Node3D]=[]
	var safe:=true
	var moved:=true
	for direction:float in [-1.,1.]:
		for angle:float in [0.,PI]:
			setup(0.)
			target.position=Vector3(direction*(g.city.vehicle_half_width(target)+g.city.vehicle_half_width(car)-.02),0,1.13)
			target.rotation.y=angle
			var near: Array[Node3D]=[target]
			safe=safe and not g.city.car_fits(car.position,0.,near,car,car.position)
			safe=safe and not g.city.car_fits(car.position+Vector3(direction*.001,0,-.23),0.,near,car,car.position)
			safe=safe and not g.city.car_fits(car.position,.03,near,car,car.position)
			drive.throttle=1.
			for i in 60:drive.drive(g,car,empty,STEP)
			moved=moved and car.position.z< -5. and absf(car.position.x)<.005 and drive.speed>9. and drive.hardest<.01
			drive.throttle=0.
	check(moved,"A shallow side rub releases in both directions without a false crash")
	check(safe,"A rub still blocks a closer squeeze, spawn or rotation")

func vehicles() -> void:
	var empty: Array[Node3D] = []
	setup(9.0)
	drive.drive(g,car,empty,0.54)
	check(not g.rollovers.is_active(target) and target.get_meta("collision_kick").z < -2.0,"At city speeds a T-bone pushes the car along the road")
	setup(21.0,false)
	target.set_meta("wake_velocity",Vector3.FORWARD*17.0)
	drive.drive(g,car,empty,0.18)
	check(not g.rollovers.is_active(target) and drive.hardest < 6.0,"Fast traffic with similar velocities does not flip")
	setup(26.0)
	drive.drive(g,car,empty,0.19)
	check(g.rollovers.is_active(target) and drive.speed > 6.0 and target in g.vehicle_obstacles,"A hard broadside launches the struck car while the driver carries momentum")
	check(g.bodywork.severity(target)>0.85 and g.bodywork.severity(car)>0.85,"Both cars deform at the contact point")
	var initial := target.position
	var pose: Node3D = target.get_meta("cabin_glass")
	var normal := pose.transform
	g._update_traffic(STEP)
	check(target.position == initial,"Traffic steering releases a rolling car")
	g.paused = true
	g._process(0.2)
	g.paused = false
	check(target.position == initial and pose.transform == normal,"Pause freezes bodywork and trajectory")
	var air := 0.0
	var inverted := false
	for i in 240:
		g.rollovers.advance(g,STEP)
		air = maxf(air,pose.position.y-normal.origin.y)
		inverted = inverted or pose.basis.y.normalized().dot(normal.basis.y.normalized()) < -0.88
	check(inverted and air > 1.4 and initial.distance_to(target.position)>3.0,"The shell actually rises, moves and passes through an inverted pose")
	check(not g.rollovers.is_active(target) and pose.transform.is_equal_approx(normal),"Landing returns the body to its undistorted local suspension frame")
	g.city.repair_bay.apply_paint(car,1)
	car.position = g.city.repair_bay.BAY
	car.set_meta("speed",0.0)
	g.city.repair_bay.interact(g,car)
	check(g.bodywork.severity(car)==0.0 and g.bodywork.severity(target)>0.85 and car.get_meta("custom_livery")==1,"Repair clears the driver's damage only and preserves custom paint")
	setup(27.0)
	drive.drive(g,car,empty,0.16)
	g.rollovers.advance(g,0.19)
	g.rollovers.reset(target)
	check(not target.has_meta("rolling") and pose.transform.is_equal_approx(normal),"A mid-roll reset removes the pose and restores control")

func boosted_impact()->void:
	var empty:Array[Node3D]=[]
	setup(99.,false)
	# A third actor enables the spatial broad phase. An obstacle 12 m
	# away used to be rejected by the 10.8 m query on a 100 ms frame.
	var guard:Node3D=g.cars[2]
	guard.position=Vector3(5.,0.,38.)
	g.vehicle_obstacles.append(guard)
	target.position.z=-12.
	var chassis:Node3D=target.get_node("RolloverChassis")
	drive.drive(g,car,empty,.1)
	check(drive.hardest>85. and g.rollovers.is_active(target),"Boost cannot tunnel past a vehicle on a long frame")
	check(chassis==target.get_node("RolloverChassis") and chassis.visible,"Reused chassis is visible while tumbling")
	g.rollovers.reset(target)
	check(not chassis.visible,"Tucked-away chassis leaves the render list on reset")
	g.vehicle_obstacles.erase(guard)
	var truck:Node3D
	var coupe:Node3D
	for parked:Node3D in g.cars:
		if parked.get_meta("series")==7:truck=parked
		if parked.get_meta("series")==2:coupe=parked
	# Compare identical broadside impacts independent of each parking angle.
	g.current_car=coupe
	var attempt:bool=g.rollovers.hit(g,truck,truck.basis.x,truck.position,14.1,truck.basis.x*15.)
	check(not attempt,"A heavy electric SUV needs more than a light coupe's threshold")
	g.rollovers.reset(truck)
	g.current_car=truck
	check(g.rollovers.hit(g,coupe,coupe.basis.x,coupe.position,14.1,coupe.basis.x*15.),"The same impact from a heavier truck rolls a light coupe")
	g.rollovers.reset(coupe)
	g.current_car=car
	g.rollovers._advance_fragments(3.)
	var count:int=g.rollovers.get_child_count()
	for i in 100:g.rollovers._fragments(Vector3.ZERO,Vector3.RIGHT)
	check(g.rollovers.chips.size()==48 and g.rollovers.get_child_count()==count,"Crash fragments stay within their preallocated budget")
	g.rollovers._advance_fragments(3.)
	check(g.rollovers.chips.is_empty() and g.rollovers.spare.size()==48,"All fragments return to the pool")

func pedestrians() -> void:
	setup(24.0)
	var one: Node3D = g.people[0]
	var two: Node3D = g.people[1]
	var near_miss: Node3D = g.people[2]
	one.position = Vector3(-0.46,0,-4.7)
	two.position = Vector3(0.46,0,-4.7)
	near_miss.position = Vector3(1.83,0,-4.7)
	var walkers: Array[Node3D] = [one,two,near_miss]
	target.position = Vector3(0,0,-32)
	var body: Node3D = one.get_meta("actor_model")
	var street: Node3D = one.get_meta("street_view")
	var other_body: Node3D = two.get_meta("actor_model")
	var other_street: Node3D = two.get_meta("street_view")
	var body_rest := body.basis
	var rest := street.basis
	var other_rest := other_street.basis
	var prior: int = g.score
	drive.drive(g,car,walkers,0.18)
	check(g.injuries.is_active(one) and g.injuries.is_active(two) and not g.injuries.is_active(near_miss) and walkers.size()==3,"One sweep can strike two walkers while missing a third just outside the bumper")
	var damage: float = one.get_meta("injury_damage",0.0)
	check(damage>75.0 and one.get_meta("injury_health",100.0)<25.0 and g.score==prior,"Damage tracks impact severity without awarding points")
	var effects: Node3D = g.injuries.effects
	var count: int = effects.drops.size()
	check(count>12 and not g.injuries.hit(g,one,car,Vector3.FORWARD*19.0,one.position) and effects.drops.size()==count,"Blood spray occurs once per person during a continuous hit")
	var first := one.position
	g.update_people(STEP)
	g.paused = true
	g._process(0.2)
	g.paused = false
	check(one.position==first,"Pedestrian AI and pause respect the injury pose")
	var aligned := true
	for i in 85:
		g.injuries.advance(g,STEP)
		var roll := body.basis * body_rest.inverse()
		aligned = aligned and street.position == body.position and street.basis.is_equal_approx(roll * rest)
	check(aligned and absf(street.basis.y.normalized().y)<0.15,
		"The distant body follows the same airborne arc and stays down across the 46 m changeover")
	check(first.distance_to(one.position)>3.0 and effects.drops.size()>count and effects.drops[0].ground,"Knockback and a second spatter at ground contact")
	g.injuries.reset(two)
	check(not g.injuries.is_active(two) and not two.has_meta("injury_damage") and other_street.transform==Transform3D(other_rest,other_body.position),
		"Recycled island pedestrians start upright and uninjured")
	car.position = one.position
	for i in 550:
		g.injuries.advance(g,STEP)
	check(g.injuries.is_active(one),"A pedestrian cannot stand through a parked vehicle")
	car.position = Vector3.ZERO
	for i in 740:
		g.injuries.advance(g,STEP)
	check(street.transform==Transform3D(rest,body.position),"Natural recovery restores the distant pedestrian's stance and scale")
	check(not g.injuries.is_active(one) and not one.has_meta("injured") and not one.has_meta("injury_damage") and effects.drops.is_empty(),"Pedestrians recover and the street clears")
	setup(20.0)
	var single: Array[Node3D] = [one]
	one.position = Vector3(0,0,-8.45)
	drive.drive(g,car,single,0.24)
	check(not g.injuries.is_active(one) and g.rollovers.is_active(target),"An earlier vehicle collision shields the person behind it")
	g.rollovers.reset(target)
	setup(-9.0)
	one.position = Vector3(0,0,4.2)
	drive.drive(g,car,single,0.26)
	check(g.injuries.is_active(one) and one.get_meta("injury_damage",0.0)<damage,"Reverse impacts also work and apply less damage at lower speed")
	g.injuries.reset(one)
	var key := InputEventKey.new()
	key.keycode = KEY_F7
	key.pressed = true
	g._unhandled_input(key)
	check(not effects.blood and effects.drops.is_empty() and effects.batch.visible_instance_count == 0,"Turning off blood clears live effects")
	g.injuries.hit(g,one,car,Vector3.FORWARD*21.0,one.position)
	check(g.injuries.is_active(one) and effects.drops.is_empty(),"Injury and motion still work with blood disabled")
	g.injuries.reset(one)
	g._unhandled_input(key)
	setup(23.0)
	one.position = Vector3(0,0,-9.1)
	var clear: Array[Node3D] = []
	drive.drive(g,car,clear,0.21)
	for i in 16:
		g.rollovers.advance(g,STEP)
	check(g.injuries.is_active(one) and target.position.z < -9.0,"A low tumbling vehicle can knock someone down without stopping in midair")
	g.rollovers.reset(target)
	g.injuries.reset(one)

func plate_after_impact()->void:
	var pose:=preload("res://scripts/vehicle_suspension.gd").new()
	var driver:Node3D=g.player_car
	g.bodywork.restore(driver)
	var plate:Node3D=driver.get_node("LicensePlate")
	var stamped:MeshInstance3D=plate.get_node("Stamp")
	const Stock:=preload("res://scripts/registration.gd")
	var readable:bool=stamped.get_meta("registration")=="BEAN-01"
	var checked:=0
	for vehicle:Node3D in g.vehicle_obstacles:
		var mount:Node=vehicle.get_node_or_null("LicensePlate")
		if not mount:continue
		var sheet:MeshInstance3D=mount.get_node("Stamp")
		var number:String=sheet.get_meta("registration")
		var finish:ShaderMaterial=sheet.material_override
		var a:Vector4=finish.get_shader_parameter("first")
		var b:Vector4=finish.get_shader_parameter("last")
		var printed:=""
		for i in int(finish.get_shader_parameter("count")):
			printed+=Stock.DIES[int(a[i] if i<4 else b[i-4])]
		readable=readable and number==printed and sheet.mesh==stamped.mesh and mount.get_child_count()==1
		checked+=1
	check(readable and checked>=15,"Fleet plates retain their registrations on one shared pressing")
	var rest:=plate.transform
	pose.mount(driver)
	pose._pose(driver,.032,-.044,.059)
	var driving:=plate.transform
	var roll:=driving*rest.affine_inverse()
	var aligned:=true
	var depth:=.0
	for offset:float in [.341,.341,-.392,.89]:
		var hit:=driver.to_global(Vector3(offset,.69,2.5))
		g.bodywork.hit(driver,hit,14. if depth==.0 else 24.)
		var next:Transform3D=pose.pieces[plate.get_instance_id()]
		aligned=aligned and plate.transform.is_equal_approx(roll*next)
		aligned=aligned and is_equal_approx(next.basis.determinant(),1.)
		aligned=aligned and next.origin.z<rest.origin.z and next.origin.z>rest.origin.z-.37
		if depth==.0:depth=rest.origin.z-next.origin.z
		else:aligned=aligned and rest.origin.z-next.origin.z>depth
	check(aligned and depth>.01 and driver.get_meta("crush_zones").size()>=2,
		"Repeated rear hits keep the plate rigid and follow the suspension")
	g.bodywork.restore(driver)
	check(plate.transform.is_equal_approx(driving) and not plate.has_meta("mount_rest"),
		"Repair restores the undamaged registration while pitched")
	pose.settle(driver)
	check(plate.transform.is_equal_approx(rest) and stamped==plate.get_node("Stamp")
		and stamped.get_meta("registration")=="BEAN-01","Plate returns to factory mount after suspension settles")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(413)
	g = Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	plate_after_impact()
	car = g.cars[0]
	g.current_car = car
	target = g.traffic[0]
	for npc: Node3D in g.people:
		npc.position = Vector3(30,0,25)
	var lane: Array[Node3D] = [car,target]
	g.vehicle_obstacles = lane
	brush()
	vehicles()
	pedestrians()
	boosted_impact()
	await g.finish_playback()
	g.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	if failures==0:
		print("PASS impacts")
	quit(failures)
