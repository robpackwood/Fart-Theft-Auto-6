extends SceneTree

const Pilot:=preload("res://scripts/race_pilot.gd")
const Line:=preload("res://scripts/race_line.gd")
class Driver extends "res://tests/test_driver.gd":
	var pilot:Pilot
	func axis(id:JoyAxis)->float:
		if pilot:
			match id:
				JOY_AXIS_LEFT_X:return pilot.steering
				JOY_AXIS_TRIGGER_RIGHT:return maxf(.0,pilot.pedal)
				JOY_AXIS_TRIGGER_LEFT:return maxf(.0,-pilot.pedal)
		return .0
const Log:=preload("res://scripts/story_log.gd")
var g:Node3D
var job:Node3D
var lens:Control
var c:Node
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		push_error("FAIL "+words+"    "+str(g.player.position))
		failures+=1

func input(code:int,pad:=false)->void:
	for on in [true,false]:
		var e:InputEvent
		if pad:
			e=InputEventJoypadButton.new()
			e.button_index=code
			e.device=0
		else:
			e=InputEventKey.new()
			e.keycode=code
		e.pressed=on
		root.push_input(e,true)

func sim(t:float,keys:Array=[])->void:
	g.keys=keys
	for i in roundi(t*60.):g._process(1./60.)
	g.keys=[]

func read()->RefCounted:
	var result:=Log.new()
	result.read()
	return result

func drive_to_deli()->bool:
	var map:=Line.new()
	map.build(PackedVector2Array([Vector2(34,0),Vector2(92,0),Vector2(92,115),Vector2(105,115)]))
	var pilot:=Pilot.new()
	var car:Node3D=g.current_car
	pilot.attach(map,car,1.44,18.)
	g.pilot=pilot
	var n:=0
	for f in 990:
		var dt:=1./30.
		var before:=Line.flat(car.position)
		pilot.limit=sqrt(maxf(.0,26.*(job._range()-4.)))
		pilot.plan(dt,n,g.city.road_grip())
		g.keys=[KEY_SPACE] if job._range()<5. or pilot.handbrake else []
		g._process(dt)
		if map.through(before,Line.flat(car.position),n):n+=1
		if job._range()<9. and absf(float(car.get_meta("speed",.0)))<1.:break
		if f%30==0:await process_frame
	g.pilot=null
	g.keys=[]
	return job._range()<10. and absf(float(car.get_meta("speed",.0)))<3.

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	var book:=Log.new()
	book.start()
	book.begin("buns")
	book.complete("buns")
	book.track("copies")
	seed(2373)
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	c=g.campaign
	job=c.copies
	lens=job.lens
	c.play()
	sim(.12)
	check(job.visible and not job.active and c.gps=="copies","First meter is present on the route before joining")
	c.join("copies")
	sim(.2)
	check(job.active and g.mission==13 and job.index==0 and not g.current_car,"Arrive at Puff Street in range on foot")
	check(g.cars[0]==g.nearby_car(),"The loan car is in reach")
	input(KEY_H)
	check(not job.printed,"The first meter needs a real fart")
	input(KEY_F)
	sim(.86)
	check(job.printed and job.stands[0].paper.visible and g.sound.last_riff==&"tape","The meter prints and plays the evidence")
	sim(.95)
	check(lens.visible and g.clouds.size()>0 and not g.clouds[0].visible,"The gas cloud cannot obscure the bill")
	check(lens.visible and c.frozen() and not g.game_interface.visible,"Camera opens on the live receipt")
	var t:float=g.game_time
	input(KEY_ENTER)
	sim(.16)
	check(not lens.taken and g.game_time==t and lens.miss>0.,"An incomplete frame cannot be sent")
	input(KEY_ESCAPE)
	check(not lens.visible and g.game_interface.visible and g.player.visible and g.cars[0].visible,"Cancel restores the street and loan car")
	input(KEY_P)
	sim(.28)
	check(lens.visible and not g.photo_mode.active,"Reopen the job camera without invoking photo mode")
	sim(.38,[KEY_A])
	sim(.18,[KEY_S])
	sim(.24)
	check(lens.ready_to_send(),"Fine keyboard aim lets the camera focus")
	input(KEY_ENTER)
	sim(1.75)
	check(not lens.visible and job.index==1 and read().step_for("copies")==1 and g.mission==13,"First receipt saved and stage two restored")
	input(KEY_E)
	sim(.14)
	check(g.current_car==g.cars[0] and g.heat==0. and g.destination_map.destination.z>105.,"Get in your car without triggering a chase and set the next waypoint")
	input(KEY_H)
	sim(.2)
	check(not job.printed,"Horn away from the meter does nothing")
	c.hold()
	check(not job.visible and not g.wedding.ui.current.visible and read().active=="","Release the street and keep the first photo")
	c.join("copies")
	sim(.22)
	check(g.current_car and job.index==1 and job._range()>100.,"Resuming the drive still requires the trip")
	var made_it:bool=await drive_to_deli()
	check(made_it,"Drive the route through city traffic and stop with the brake")
	sim(.13)
	check(read().step_for("copies")==2,"Arrival at the deli earns the next checkpoint")
	c.hold()
	c.join("copies")
	sim(.12)
	check(g.current_car and job.index==1 and job._range()<=10.,"Reload at the deli in a car")
	input(JOY_BUTTON_RIGHT_SHOULDER,true)
	sim(.12)
	check(not job.printed,"The second meter needs a horn")
	input(JOY_BUTTON_LEFT_STICK,true)
	sim(1.83)
	check(lens.visible and g.sound.last_riff==&"tape","The horn plays the same fart and opens the camera")
	input(JOY_BUTTON_RIGHT_STICK,true)
	sim(.28)
	check(lens.ready_to_send() and lens.assisted,"Controller auto-frame assists the second capture")
	input(JOY_BUTTON_A,true)
	sim(1.55)
	var disk:=read()
	check(not job.active and not lens.visible and not job.visible and disk.done.has("copies") and disk.tracked=="","Receipt pair saved and meters retired with GPS clear")
	check(g.current_car and g.current_car.visible and not g.player.visible and g.game_interface.visible and g.camera.current,"After the photo the driver is back in control")
	check(g.wallet.balance>=240,"Photography pays real garage cash")
	var first:Node3D=job.stands[0]
	for i in 5:
		c.join("copies")
		sim(.16)
		c.hold()
		sim(.1)
	check(job.stands[0]==first and job.stands.size()==2 and not job.active and not job.visible,"Replays reuse one pair of meters")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.27).timeout
	if failures==0:print("PASS copies")
	quit(failures)
