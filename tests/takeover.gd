extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0

func _initialize()->void:call_deferred("run")

func expect(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failures+=1
		push_error("FAIL "+label)

func take(car:Node3D)->void:
	g.terrain.begin_step()
	# Both scenarios place the test car at the origin. Clear the space
	# each time: a traffic car can enter it during the first getaway.
	for c in g.vehicle_obstacles:
		if c.position.length()<8.:c.position=Vector3(68.,0.,92.)
	g.player.position=Vector3(-1.72,0.,.1)
	g.player.rotation.y=-PI*.5
	car.position=Vector3.ZERO
	car.rotation=Vector3.ZERO
	car.show()
	car.set_meta("road_speed",6.2)
	g.interact()
	expect(g.current_car==car and car.has_meta("stolen"),"Take control of "+car.get_meta("registration_id"))
	g.terrain.finish_step(g)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.mission=10
	for p in g.people:p.position=Vector3(68.,0.,69.)
	var population:=g.vehicle_obstacles.size()
	var routes:=g.traffic.size()
	var traffic:Node3D=g.traffic[0]
	take(traffic)
	var cockpit:Node3D=traffic.get_node("Cockpit")
	expect(cockpit.driver.visible and not cockpit.passenger.visible and g.street_keys.drivers.size()==1,"Driver leaves the seat and runs into the street")
	g.terrain.begin_step()
	var at:=traffic.position
	for i in 4:g._update_traffic(.02)
	expect(traffic.position==at,"Route AI releases the steering wheel")
	g.terrain.finish_step(g)
	for i in 90:
		if not g.boarding.active:break
		g._process(1./30.)
	expect(not g.boarding.active and cockpit.driver.visible,"Seat restored after player climbs in")
	g.keys=[KEY_W]
	for i in 45:g._process(1./60.)
	g.keys=[]
	expect(g.pursuit.active and traffic.position.z< -1. and g.current_car==traffic,"A moving car drives and gets reported")
	g.terrain.begin_step()
	g.vehicle_effects.release_driver(traffic)
	traffic.set_meta("speed",.0)
	g.interact()
	expect(g.current_car==null and g.nearby_car()==traffic,"Abandoned car remains accessible")
	for i in 40:g._update_traffic(.02)
	expect(traffic.has_meta("stolen"),"A stolen car stays put beside the player")
	g.player.position=Vector3(364.,0.,23.)
	g.camera.position=g.player.position+Vector3(1,3,6)
	for i in 40:g._update_traffic(.02)
	expect(not traffic.has_meta("stolen") and not cockpit.driver.visible and cockpit.passenger.visible,"Distant traffic rejoins its original route with an AI driver")
	g.pursuit.reset(g)
	g.heat=.0
	g.terrain.finish_step(g)
	var patrol:Node3D=g.police
	g.pursuit.team[0].showing=true
	take(patrol)
	for i in 10:g._process(.02)
	expect(g.current_car==patrol and patrol.visible and not g.pursuit.team[0].showing and g.pursuit.count>0,"A different unit responds to cruiser theft")
	expect(g.vehicle_obstacles.size()==population and g.traffic.size()==routes,"No vehicle or route spawned by a theft")
	g.arrest()
	expect(not patrol.visible and not patrol.has_meta("stolen") and g.current_car==null,"Arrest returns the patrol to the pool")
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if failures==0:print("PASS takeover")
	quit(failures)
