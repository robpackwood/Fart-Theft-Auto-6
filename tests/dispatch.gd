extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Depot:=preload("res://scripts/motor_pool.gd")
const Relief:=preload("res://scripts/relief.gd")
const DT:=1./30.
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,title:String)->void:
	if ok:print("OK ",title)
	else:
		push_error(title)
		failures+=1

func step(frames:=1)->void:
	for i in frames:
		g.game_time+=DT
		g.update_police(DT)

func reset(at:Vector3)->void:
	g.pursuit.reset(g)
	g.heat=.0
	g.player.position=at
	g.current_car=null
	g.camera.position=at+Vector3(4,3,7)
	g.camera.look_at(at+Vector3.UP)

func driveway(post:Depot.Station)->bool:
	if post.id<g.depot.LOTS.size():return true
	var deck:=post.gate.get_parent().get_node_or_null("Driveway") as MeshInstance3D
	if not deck:return false
	var points:PackedVector3Array=deck.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nearest:=INF
	var farthest:=.0
	for point in points:
		var world:=deck.to_global(point)
		var gap:=world.y-Relief.ground(world)
		if gap<-.1:continue # bevel into the lawn
		if absf(gap)>.009:return false
		var depth:float=(world-post.threshold).dot(post.out)
		nearest=minf(nearest,depth)
		farthest=maxf(farthest,depth)
	return nearest< -7.5 and farthest>3.1

func stations()->void:
	var depot:=g.depot
	var grid:AStarGrid2D=g.city.island.routes()
	var titles:={}
	var corners:={}
	var offices:=0
	for door in g.stores.registry.highlights:
		if door.id==70:offices+=1
	check(depot.posts.size()==offices and offices>=10,"District posts and headquarters appear in the City directory")
	for post in depot.posts:
		reset(post.street+Vector3.UP.cross(post.out)*3.4)
		var desk:=g.stores.registry.find(post.door+post.out*1.26,{})
		var door_clear:bool=desk.get("id",0)==70 and desk.title.ends_with(post.title) and g.city.clear_at(desk.step,.435)
		var footprint:bool=not g.city.clear_at(post.door-post.out,.42)
		var street:bool=not grid.is_point_solid(post.entrance) and grid.get_point_position(post.entrance).distance_to(Vector2(post.street.x,post.street.z))<2.4
		var clear:=true
		for u in g.pursuit.team:
			if not depot.open_drive(post,u.car):clear=false
		check(not titles.has(post.title) and door_clear and footprint and street and clear and driveway(post),"Walk-in office, ground contact and three clear exits at "+post.title)
		titles[post.title]=true
		if post.street.length()>300.:corners[Vector2(signf(post.street.x),signf(post.street.z))]=true
		# Keep the whole driveway in frame. The first visible movement
		# must be the shutter and a car rolling through it, even up close.
		var block:=post.gate.global_position
		g.camera.position=block+post.out*12.+Vector3.UP*2.
		g.camera.look_at(block)
		g.pursuit.report(g,1.4)
		step()
		var u:=g.pursuit.team[0]
		var at:=u.car.position
		var began:bool=g.camera.is_position_in_frustum(block) and u.post==post and post.busy and u.car.has_meta("leaving_garage") and (at-post.threshold).dot(post.out)< -2.6
		step(13)
		var opened:bool=post.opening>.99 and post.gate.scale.y<.04 and not u.seen and at.distance_to(u.car.position)<1.1
		var travelled:=.0
		var continuous:=true
		for i in 40:
			at=u.car.position
			if not u.car.has_meta("leaving_garage"):break
			step()
			var motion:=u.car.position-at
			travelled+=motion.length()
			if motion.length()>9.*DT or motion.dot(post.out)<-.001:continuous=false
		var out:bool=not post.busy and not u.car.has_meta("leaving_garage") and travelled>4.5
		step(21)
		check(began and opened and out and continuous and is_zero_approx(post.opening),"Watched a smooth departure and shutter close at "+post.title)
	check(corners.size()==4,"Coverage in all four quadrants beyond downtown")

func bridge()->void:
	# North desk is closer in a straight line, but the northbound avenue
	# from City precinct is a substantially shorter drive.
	var block:=Vector3(115,0,-253)
	reset(block)
	var north:=g.depot.posts[1]
	var central:=g.depot.posts[2]
	var plan:=g.depot.closest(block,g.police)
	check(north.street.distance_to(block)<central.street.distance_to(block) and plan.station==central and plan.length<285.,"Choose the shortest drive, including the street approach")
	reset(Vector3(253,0,69))
	var u:=g.pursuit.team[0]
	g.pursuit.report(g,1.3)
	step()
	print("Bridge dispatch ",g.pursuit.caption.text," at ",u.car.position)
	check(u.post==g.depot.posts[2] and u.car.position.distance_to(g.player.position)>150. and g.pursuit.caption.text.contains("CITY PRECINCT"),"Dispatch identifies the nearest connected station across the river")
	var crossed:=false
	var road:=true
	var continuous:=true
	var saw:=.0
	var elapsed:=.0
	for i in 900:
		var previous:=u.car.position
		step()
		elapsed+=DT
		var at:=u.car.position
		if not u.car.visible or at.distance_to(previous)>26.*DT:continuous=false
		if absf(at.x-138.)<10.:
			crossed=true
			if not g.city.clear_at(at,1.):road=false
		if saw==.0 and u.seen:saw=elapsed
		if u.officer.visible or g.arrest_timer>.0 or not g.pursuit.active:break
	print("Bridge route sight / arrival ",saw," / ",elapsed)
	check(continuous and crossed and road and saw>6. and elapsed<24. and g.pursuit.active and (u.officer.visible or g.arrest_timer>.0),"A real bridge crossing and warning before arrest")

func wet_bridge()->void:
	reset(Vector3(253,0,115))
	var film:float=g.city.weather.film
	g.city.weather.film=1.
	g.pursuit.report(g,5.14)
	var crossed:=false
	for i in 900:
		step()
		if absf(g.police.position.x-138.)<5. and absf(g.police.position.z-115.)<5.:crossed=true
		if g.pursuit.team[0].seen or not g.pursuit.active:break
	check(crossed and g.pursuit.team[0].seen,"A full-speed response makes the turn onto the wet bridge")
	g.city.weather.film=film

func curbside_pursuit()->void:
	# The driver is visible past the corner post. A pursuit straight
	# along that sightline used to back up and hit the same post forever.
	reset(Vector3(53,0,115))
	var driver:Node3D=g.cars[0]
	var prior:=driver.transform
	driver.position=g.player.position
	driver.rotation.y=PI*.5
	driver.show()
	g.current_car=driver
	g.pursuit.report(g,1.17)
	for i in 540:
		step()
		if g.arrest_timer>.0 or not g.pursuit.active:break
	check(g.pursuit.active and g.arrest_timer>.0 and g.police.position.distance_to(driver.position)<6.,"Steer around a corner post to reach a visible stopped driver")
	g.current_car=null
	driver.transform=prior
	driver.hide()

func witnesses()->void:
	var scene:=Vector3(575,0,-161)
	reset(scene)
	var p:=g.pursuit
	var witness:Node3D=g.people[0]
	witness.position=scene+Vector3(1,0,.0)
	witness.show()
	check(p.incident(g,1.33,scene,"SUSPICIOUS WIND") and p.pending>.0,"A witness starts a call")
	g.player.position=Vector3(-575,.0,161.)
	step(8)
	check(not p.active and not g.police.visible,"No unit appears while the call is pending")
	step(11)
	var station:=p.team[0].post
	check(p.center==scene and p.outside and station==g.depot.posts[9] and g.police.position.distance_to(g.player.position)>1000.,"The report goes to Palm Springs despite the suspect changing coasts")
	witness.hide()
	step(105)
	check(p.count==1 and p.team[0].post==station and p.search>2. and not p.team[0].seen,"A distant unit stays on its assigned road as the suspect leaves the radius")
	step(120)
	check(not p.active and g.heat==.0,"Escape still works before police arrive")

func reinforcements()->void:
	reset(Vector3(575,0,-161))
	var p:=g.pursuit
	p.report(g,5.6)
	var departures:={}
	var continuous:=true
	var initial_gap:=.0
	var previous:={}
	for i in 147:
		step()
		for u in p.team:
			if not u.showing:continue
			if previous.has(u.car):
				if u.car.position.distance_to(previous[u.car])>32.*DT:continuous=false
			elif u.post and u.car.position.distance_to(u.post.threshold)<3. and u.car.has_meta("leaving_garage"):
				departures[u.car]=u.post
				if u.car==g.police:initial_gap=u.car.position.distance_to(g.player.position)
			previous[u.car]=u.car.position
	check(departures.size()==3 and continuous and p.count==3 and p.search==.0,"Lead and backups all roll out from station garages without distant swaps")
	var station:Depot.Station=g.depot.posts[9]
	check(departures.get(g.police)==station and p.team[0].arriving and initial_gap>185.,"Keep the first unit alive on a long response")
	# Keep a nearby hijacked cruiser registered to its new driver.
	g.current_car=g.police
	g.player.position=g.police.position
	g.street_keys.take(g,g.police)
	var held:=g.police.transform
	step(24)
	check(g.police.has_meta("stolen") and g.police.visible and g.police.transform==held and not p.team[0].showing and p.count==2,"No vehicle duplication or teleport after cruiser theft")

func obstructions()->void:
	var depot:=g.depot
	var home:=depot.posts[0]
	var curb:=home.street+Vector3.RIGHT*3.4
	reset(curb)
	var blocker:Node3D=g.cars[0]
	var prior:=blocker.transform
	blocker.show()
	blocker.rotation.y=PI*.5
	blocker.position=home.threshold+home.out*2.81
	var backup:=depot.closest(curb,g.police).station
	g.pursuit.report(g,1.4)
	step()
	check(backup and backup!=home and g.pursuit.team[0].post==backup and not home.busy,"A blocked driveway sends the closest available alternative")
	blocker.transform=prior
	blocker.hide()
	reset(curb)
	var local:Node3D=depot.bays[0].car
	local.set_meta("stolen",true)
	g.pursuit.report(g,1.4)
	step()
	check(g.pursuit.team[0].post==backup and not home.busy,"A headquarters with a missing home cruiser calls the next closest post")
	local.remove_meta("stolen")
	reset(curb)
	for post in depot.posts:post.busy=true
	g.pursuit.report(g,1.4)
	step(9)
	check(g.pursuit.active and not g.police.visible and g.pursuit.count==0,"No free garage means no roadside spawn")
	for post in depot.posts:post.busy=false
	step(10)
	check(g.pursuit.team[0].post==home and g.police.position.distance_to(home.threshold)<3.,"Retry a free nearby garage without losing the caller")
	reset(curb)
	g.pursuit.report(g,1.4)
	step(27)
	var front:=g.police.position
	blocker.show()
	blocker.rotation.y=PI*.5
	blocker.position=home.threshold+home.out*4.6
	step(66)
	check(home.busy and (front-g.police.position).dot(home.out)>.6,"Reverse into the garage if a vehicle blocks the driveway mid-launch")
	step(72)
	check(not home.busy and g.pursuit.team[0].post==backup,"Hand the obstructed call to a staffed station")
	blocker.transform=prior
	blocker.hide()
	reset(Vector3.ZERO)
	var closed:=true
	for post in depot.posts:
		if post.busy or post.opening>.0:closed=false
	check(closed and not g.police.visible and not g.police.has_meta("leaving_garage"),"Reset frees all doors and patrol slots")

func fleet_shortage()->void:
	reset(Vector3.ZERO)
	var p:=g.pursuit
	for i in p.team.size():
		var car:=p.team[i].car
		car.position=Vector3(.0,.0,10.+9.*i)
		car.set_meta("stolen",true)
		car.show()
	p.report(g,5.4)
	step(15)
	check(p.active and p.count==0 and p.team[1].car.position==Vector3(0,0,19),"Never recall a stolen cruiser from a visible street")
	var last:=p.team[2]
	last.car.position=Vector3(368,0,23)
	step(4)
	check(last.showing and last.post and last.car.position.distance_to(last.post.threshold)<3. and p.count==1 and g.police.has_meta("stolen"),"An abandoned slot returns off-screen and starts its next call inside a station")

func retirement()->void:
	reset(Vector3.ZERO)
	g.pursuit.report(g,1.3)
	step(75)
	g.camera.position=g.police.position+Vector3(0,3,8)
	g.camera.look_at(g.police.position)
	g.player.position=Vector3(317,0,23)
	g.heat=.0
	step(2)
	check(g.police.visible and g.pursuit.team[0].quiet and not g.patrol_effects.siren.playing,"Stop the siren without deleting an observed car")
	g.camera.position=g.player.position+Vector3(0,3,8)
	step(2)
	check(not g.police.visible and not g.pursuit.team[0].showing,"Release the slot only beyond the camera")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var fleet:=g.vehicle_obstacles.size()
	for car in g.vehicle_obstacles:
		if not car.has_meta("patrol"):car.hide()
	for person in g.people:person.hide()
	stations()
	bridge()
	wet_bridge()
	curbside_pursuit()
	witnesses()
	reinforcements()
	obstructions()
	fleet_shortage()
	retirement()
	check(g.vehicle_obstacles.size()==fleet and g.pursuit.team.size()==3,"The fleet stays bounded")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failures==0:print("PASS dispatch")
	quit(mini(1,failures))
