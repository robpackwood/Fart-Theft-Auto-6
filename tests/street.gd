extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Runner := preload("res://scripts/runner.gd")
const Street := preload("res://scripts/street_motion.gd")
const Vapor := preload("res://scripts/gas_plume.gd")
const TICK := 1.0 / 60.0
var game: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ", label)
	else:
		failures += 1
		push_error("FAIL " + label)

func stride(body: RefCounted, axis: Vector2, dt: float, grip: float, kick := 0.0) -> Vector3:
	var step: Vector3 = body.travel(axis, true, false, grip, dt, kick)
	body.resolve(step, step, 0.0, dt)
	return step

func run_stop(hz: int, grip: float) -> Vector2:
	var body := Runner.new()
	var dist := Vector2.ZERO
	for i in hz:
		dist.x -= stride(body,Vector2.UP,1.0/hz,grip).z
	for i in hz:
		dist.y -= stride(body,Vector2.ZERO,1.0/hz,grip).z
	return dist

func running() -> void:
	var dry := run_stop(30,1.0)
	var wet := run_stop(30,0.76)
	check(dry.distance_to(run_stop(120,1.0)) < 0.01 and dry.x > 6.0 and dry.y > 0.6, "Ground travel and stopping distances agree to 1 cm at 30 and 120 Hz")
	check(wet.x < dry.x and wet.y > dry.y*1.25, "Wet pavement limits acceleration and increases stopping distance")
	var body := Runner.new()
	var last := false
	var alternate := true
	for i in 120:
		stride(body, Vector2.UP, TICK, 1.0)
		if body.contact:
			if body.footfalls > 1:
				alternate = alternate and body.left != last
			last = body.left
	check(body.footfalls >= 7 and alternate and is_equal_approx(body.velocity.length(), Runner.RUN), "Ground strikes alternate as the runner accelerates")
	var contacts := body.footfalls
	stride(body,Vector2.UP,TICK,1.0,Driver.JUMP_SECONDS)
	for i in 25:
		stride(body,Vector2.DOWN,TICK,1.0)
	check(body.velocity.z < -5.0 and body.height > 1.55 and body.height < 1.71 and body.footfalls == contacts, "Air control retains momentum without playing footsteps over a jump")
	for i in 26:
		stride(body,Vector2.ZERO,TICK,1.0)
	check(not body.flight and body.impact > 7.0 and body.contact and body.footfalls == contacts+1, "A ballistic landing produces exactly one heavy contact")
	stride(body,Vector2.ZERO,TICK,1.0)
	var dip := body.compression
	for i in 60:
		stride(body,Vector2.ZERO,TICK,1.0)
	check(dip > 0.04 and absf(body.compression) < 0.001, "The landing compresses and settles")
	body.velocity = Vector3(6,0,4)
	body.resolve(body.velocity*TICK,Vector3(0,0,4)*TICK,0.0,TICK)
	check(body.velocity == Vector3(0,0,4), "A wall absorbs normal movement and preserves sliding")

func people_and_traffic() -> void:
	var at := Vector3(-7,0,0)
	var curve := false
	var smooth := true
	var prev := Vector3.RIGHT
	for i in 280:
		var heading := Street.route_direction(at, Vector3.ZERO, Vector3.RIGHT, Vector3.BACK)
		if heading.x > 0.5 and heading.z > 0.5:
			curve = true
		smooth = smooth and heading.dot(prev) > 0.991
		prev = heading
		at += heading*3.0*TICK
		if at.z >= Street.RADIUS-0.1:
			break
	check(curve and smooth and absf(at.x) < 0.12 and at.z > 2.95, "AI steers a continuous arc and captures the exit lane")
	var car: Node3D = game.traffic[0]
	var pace := Street.approach(car,7.0,30.0,1.0,TICK)
	car.set_meta("road_speed",5.0)
	var brake := Street.approach(car,7.0,0.25,1.0,TICK)
	car.set_meta("road_speed",0.0)
	check(pace > 0 and pace < 0.1 and brake > 4.5 and brake < 5.0, "Traffic accelerates and anticipates short queues")
	var origin := car.position
	var empty: Array[Node3D] = []
	car.set_meta("collision_kick",Vector3.RIGHT*3.0)
	for i in 36:
		game._carry_impulse(car,empty,TICK)
	check(car.position.x > origin.x+0.35 and car.get_meta("collision_kick").length() < 0.012, "Traffic slides after an impact then comes to rest")
	var passed := false
	for i in 360:
		game.game_time += 1.0/30.0
		game._update_traffic(1.0/30.0)
		if game.traffic_stops.has(2):
			passed = true
			break
	check(passed, "Live traffic negotiates a signalled corner")
	var npc: Node3D = game.people[7]
	var peer: Node3D = game.people[8]
	peer.position = npc.position+Vector3.RIGHT*0.65
	peer.show()
	var pair: Array[Node3D] = [npc,peer]
	var avoid := Street.personal_space(npc,pair,null,Vector3.FORWARD)
	check(avoid.x < -0.25 and avoid.z < 0.0, "Pedestrians steer around a nearby walker")
	game.expose(npc, npc.position + Vector3.RIGHT, true)
	check(npc.get_meta("walk_velocity",Vector3.ZERO).x < -2.5, "A startled pedestrian recoils away from the source")

func clouds_and_cargo() -> void:
	var puff := Vapor.new()
	puff.position = Vector3(0,0,-4)
	puff.release_velocity = Vector3.RIGHT * 2.0
	game.add_child(puff)
	for i in 60:
		puff.drift(TICK,Vector3.FORWARD,game.city,game.camera)
	check(puff.release_velocity.length() < 0.4 and puff.position.x > 0.7 and puff.position.z < -4.7 and puff.lift > 0.3, "The gas jet decays, drifts downwind and rises")
	var frame:=puff.chamber.global_basis.orthonormalized()
	var shear:Vector3=puff.material.get_shader_parameter("shear")
	check(frame.z.dot(Vector3.RIGHT)>.999 and shear.x>.02,"Gas keeps its launch axis while a crosswind bends the top")
	puff.drift(1.75,Vector3.ZERO,game.city,game.camera)
	check(not puff.chamber.visible,"Near-empty gas retires its render pass")
	puff.restart()
	puff.scale=Vector3.ONE*.641
	puff.release_velocity=Vector3.BACK
	puff.drift(.0,Vector3.ZERO,game.city,game.camera)
	check(puff.chamber.visible and is_equal_approx(puff.chamber.global_basis.x.length(),.641*.83) and puff.chamber.global_basis.z.normalized().dot(Vector3.BACK)>.999,"Reuse restores the chamber at the scripted scale and new direction")
	# The direction of the rotation reverses across a passing car.
	var samples:Array[Basis]=[]
	for x:float in [-.8,.8]:
		puff.restart()
		for j in 28:
			puff.slipstream(Vector3(x,.16,.0),Vector3.BACK*10.,.96)
			puff.drift(TICK,Vector3.ZERO,game.city,game.camera,1.,true)
		samples.append(puff.roll)
	var left:=samples[0]
	var right:=samples[1]
	print("Pillar vortices ",left," ",right)
	check(absf(left.y.x)>.052 and absf(left.y.x+right.y.x)<.001 and absf(left.x.z+right.x.z)<.001,"Opposed wake circulation and centreline entrainment")
	var pose:=puff.roll
	puff.drift(.0,Vector3.ZERO,game.city,game.camera,1.,true)
	check(puff.roll.is_equal_approx(pose) and puff.position==Vector3.ZERO,"Air deformation does not change gameplay position and holds at zero delta")
	puff.drift(1.62,Vector3.ZERO,game.city,game.camera,1.,true)
	check(puff.roll==puff.STILL,"Trailing eddy disperses once the vehicle leaves")
	puff.queue_free()
	var w: Node = game.wedding
	w.checkpoint = 2
	w.restore()
	var ride: Node3D = game.cars[0]
	ride.set_meta("speed",10.0)
	var slip: Vector3 = game._traffic_wake_at(ride.position+ride.basis.z*2.6)
	check(slip.dot(-ride.basis.z) > 2.7, "A moving car draws vapor into its wake")
	var track:Vapor=game.acquire_cloud()
	track.position=ride.position+ride.basis.z*2.6+ride.basis.x*.75
	track.visual_only=true
	game.update_clouds(TICK)
	check(track.roll!=track.STILL and track.impulse==track.STILL,"The actual player vehicle feeds one shear impulse per frame")
	game.clear_clouds()
	game.toot()
	w.tour.show_art.tick(0.1,1.0)
	check(game.debris.active.size() == 1, "Boost knocks a cup loose from its roof mount")
	if not game.debris.active.is_empty():
		var item = game.debris.active[0]
		var start_y: float = item.model.position.y
		check(item.velocity.dot(-ride.basis.z) > 8.0 and item.velocity.y > 2.0, "The detached cup inherits forward speed and launch lift")
		for i in 12:
			game.debris.advance(TICK,game.city,Vector3.ZERO)
		check(item.model.position.y > start_y and item.velocity.y < 1.2, "Gravity and drag slow the rising cup")
		for i in 198:
			game.debris.advance(TICK,game.city,Vector3.ZERO)
		check(item.contacts >= 1 and item.velocity.length() < 0.08 and item.angular.length() < 0.1 and item.model.position.y >= item.radius, "Debris bounces, loses spin and rests on the road")
		game.debris.advance(1.0,game.city,Vector3.ZERO)
		check(game.debris.active.is_empty(), "Spent debris expires")
	var rig = w.props
	check(rig.cake.get_child_count()==3 and rig.cake.has_node("FondantTop/FirstDance")
			and rig.cake.get_child(1).mesh.resource_name=="FondantMiddle","Three Blender tiers with the dancing couple fixed to the removable top")
	for tier:MeshInstance3D in rig.cake.get_children():
		check(tier.lod_bias>2. and tier.material_override.get_shader_parameter("ganache")==Color("702e18"),"Chocolate glazing and fine piping on "+tier.name)
	rig.cake.show()
	rig.ribbons.show()
	ride.set_meta("yaw_rate",0.8)
	for i in 20:
		rig.tick(i*TICK,10.0,0.8,TICK)
	var angle := absf(rig.cake.rotation.z)
	var taut := true
	for i in rig.cans.size():
		var length := Vector3(0,-0.34,0.74+(i%2)*0.43).length()
		taut = taut and absf(rig.can_offset[i].length()-length) < 0.015 and rig.can_offset[i].y >= -0.338
	check(rig.cans.size() > 1 and taut and absf(rig.can_offset[0].x) > 0.03, "Cans swing on constrained cords without sinking through the street")
	ride.set_meta("yaw_rate",0.0)
	for i in 125:
		rig.tick(i*TICK,10.0,0.0,TICK)
	check(angle > 0.08 and absf(rig.cake.rotation.z) < 0.005, "Cargo leans through a bend then settles upright")
	w.tiers = 3
	w._lose_tier()
	check(w.tiers == 2 and not rig.cake.get_child(2).visible and game.debris.active.size() == 1, "A falling cake tier detaches into the world")
	check(game.debris.active[0].model.has_node("FirstDance"),"The music-box couple leaves with the top tier")
	w.restore()
	check(game.debris.active.is_empty(), "Checkpoint retry removes loose props")

const Fingers := preload("res://tests/hand_samples.gd")

func arm_clearance() -> void:
	var hero = game.player.get_meta("cartoon_hero")
	var previous := Vector2(hero.speed,hero.stride)
	for pace: float in [0.18,0.39,0.62,0.8,1.0]:
		hero.speed=pace
		var minimum := INF
		hero._pose(0.)
		var hands := [Fingers.held_points(hero.palms[0],hero.grip),Fingers.held_points(hero.palms[1],hero.grip)]
		for tick in 72:
			hero.stride=tick*TAU/72.0
			hero._pose(0.0)
			for i in 2:
				var wrist:Transform3D=hero.arms[i].transform*hero.elbows[i].transform*hero.wrists[i].transform
				# Check the whole hand against a conservative elliptical
				# envelope for the hem, including the heavier ribbed band.
				for point: Vector3 in hands[i]:
					var p:Vector3=wrist*point
					if p.y>=-0.056 and p.y<0.24:
						minimum=minf(minimum,Vector2(p.x/0.204,p.z/0.154).length_squared())
		check(minimum>=1.0 and minimum<INF,"Lead %d hands clear the torso over 72 poses at speed %.2f (min %.3f)"%[hero.lead_id,pace,minimum])
	hero.speed=previous.x
	hero.stride=previous.y
	hero._pose(0.0)

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(1683)
	running()
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_tour()
	for role in [2,1]:
		game.stores.wardrobe.cast_lead(role)
		arm_clearance()
	var count: int = game.runner.footfalls
	var cursor: int = game.footstep_audio.cursor
	for i in 39:
		game._move_on_foot(Vector2.UP,TICK)
	var strikes: int = game.runner.footfalls-count
	check(strikes > 0 and game.footstep_audio.cursor == (cursor+strikes)%4, "Footstep voices follow actual movement contacts")
	people_and_traffic()
	clouds_and_cargo()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures == 0:
		print("PASS street")
	quit(failures)
