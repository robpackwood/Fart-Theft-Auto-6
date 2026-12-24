extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const DT:=1./60.
var g:Driver
var failed:=false

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failed=true
		push_error("FAIL "+label)

func _initialize()->void:call_deferred("run")

func sweep(car:Node3D,hz:int)->Vector3:
	var h:=1./hz
	var effects:=g.vehicle_effects
	effects._finish_jolt(car)
	car.transform=Transform3D(Basis(Vector3.UP,PI-.23),Vector3.ZERO)
	var exact:=true
	var total:=Vector3.ZERO
	for j in hz:
		effects.advance(h)
		car.rotate_y(.94*h)
		car.position-=car.basis.z*9.6*h
		car.set_meta("road_speed",9.6)
		var p:=car.transform
		g._animate_wheels(car,9.6*h,-.95,h)
		if car.transform!=p:exact=false
		var roll:float=car.get_meta("body_roll",.0)
		var pitch:float=car.get_meta("body_pitch",.0)
		total.x=minf(total.x,roll)
		total.y=maxf(total.y,absf(pitch))
		total.z=roll
	print("Constant speed arc ",hz," Hz min roll, pitch magnitude, final roll ",total)
	check(exact and total.x<-.019 and total.z<-.016 and total.y<.012,
		"Measured cornering through the PI wrap leaves the course untouched")
	return total

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.player.position=Vector3.ZERO
	g.camera.position=Vector3(1.,1.,.0)
	var car:=g.make_car(Vector3.ZERO,Color("687d91"),false,7)
	var body:MeshInstance3D=car.get_meta("cabin_glass")
	var baseline:=body.transform
	var effects:=g.vehicle_effects
	var a:=sweep(car,20)
	var b:=sweep(car,60)
	var c:=sweep(car,144)
	check(a.distance_to(b)<.006 and b.distance_to(c)<.004,"Comparable physical response at low and high rates")
	var rig=effects.nearby[car]
	var before:=body.transform
	var tilt:float=rig.bank
	for i in 6:effects.advance(DT)
	check(body.transform==before and rig.bank==tilt,"Deferred traffic frames never simulate a sudden stop")
	var player:=effects.control(car)
	check(player.bank==tilt and effects.suspension==rig.axle and not effects.nearby.has(car)
		and before==body.transform,"Taking the wheel keeps the loaded chassis")
	car.transform=Transform3D(Basis.IDENTITY,Vector3(3.972,.0,11.78))
	player.reset_load()
	player.speed=.0
	effects.suspension.pose(car,g.city,player,DT,null,null,false)
	effects.release_driver(car,true)
	for i in 120:effects.advance(DT)
	var parked:float=car.get_meta("body_roll",.0)
	check(parked>.059 and effects.nearby.has(car) and effects.nearby[car].still,
		"Leaving a vehicle parked with two wheels on a curb preserves support")
	effects._finish_jolt(car)
	check(body.transform.is_equal_approx(baseline),"Restore the original transform on release")
	car.transform=Transform3D.IDENTITY
	effects.jolt(car,Vector3.RIGHT*9.)
	var peak:=.0
	for i in 190:
		effects.advance(DT)
		peak=maxf(peak,absf(float(car.get_meta("body_roll",.0))))
	check(peak>.013 and peak<.095 and not effects.nearby.has(car) and body.transform.is_equal_approx(baseline),
		"Stationary impact rebounds and releases the rig")
	car.position=Vector3(85.,0.,10.)
	g._animate_wheels(car,.12,.2,DT)
	check(not effects.nearby.has(car),"Distant wheels use the rolling pose")
	g.camera.position=car.position+Vector3.RIGHT*5.
	g._animate_wheels(car,.12,.2,DT)
	check(effects.nearby.has(car),"Cameras away from the player see full suspension")
	g.camera.position=car.position+Vector3.RIGHT*41.
	g._animate_wheels(car,.12,.2,DT)
	check(effects.nearby.has(car),"Keep springs across the entrance threshold")
	g.camera.position=Vector3.ZERO
	effects.advance(DT)
	check(not effects.nearby.has(car) and body.transform.is_equal_approx(baseline),"Distant culling restores the shell")
	car.position=Vector3.ZERO
	g._animate_wheels(car,.12,.2,DT)
	var hit:=g.rollovers.hit(g,car,Vector3.RIGHT,car.position,34.,Vector3.RIGHT*31.)
	check(hit and not effects.nearby.has(car) and not car.has_meta("spring_rest"),"Rollover owns the entire tilt")
	g._animate_wheels(car,.16,.1,DT)
	check(not effects.nearby.has(car),"Rolling axles cannot acquire a second spring pose")
	g.rollovers.reset(car)
	var driven:=g.traffic[0]
	g.player.position=driven.position
	for i in 4:
		effects.advance(DT)
		g._update_traffic(DT)
	check(effects.nearby.has(driven),"Actual street traffic updates a close suspension")
	g.island_traffic._reuse(driven,Vector3(138.,0.,229.),Vector3.FORWARD)
	check(not effects.nearby.has(driven) and not driven.has_meta("spring_rest"),"Route reassignment drops the old pose")
	var unit=g.pursuit.team[0]
	unit.car.show()
	unit.car.position=Vector3.ZERO
	unit.car.rotation=Vector3.ZERO
	unit.car.set_meta("road_speed",8.)
	g.pursuit._drive(g,unit,Vector3(-2.,.0,-23.),10.,DT)
	check(effects.nearby.has(unit.car),"Patrol uses the same wheel contacts")
	g.pursuit._park(g,unit)
	check(not effects.nearby.has(unit.car),"Patrol returns its springs at the station")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS traffic_ride")
	quit(int(failed))
