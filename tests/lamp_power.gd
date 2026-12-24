extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var fails:=0
var g:Node3D

func _initialize()->void:
	call_deferred("test")

func check(valid:bool,why:String)->void:
	if not valid:
		fails+=1
		push_error(why)

func hit(car:Node3D,index:int,speed:float)->void:
	var at:=Vector3(-.68 if index%2==0 else .68,.72,-3. if index<2 else 3.)
	check(g.bodywork.hit(car,car.global_transform*at,speed),"Impact was ignored")

func lights(car:Node3D)->Vector2:
	var pair:=car.get_node("Headlights")
	return Vector2(pair.get_child(0).light_energy,pair.get_child(1).light_energy)

func circuits(car:Node3D)->void:
	var work:RefCounted=g.bodywork
	work.restore(car)
	var id:int=preload("res://scripts/fleet.gd").design(car)
	work.fragments.chips.clear()
	hit(car,0,12.)
	var low:Vector4=car.get_meta("lamp_power")
	check(low.x>.42 and low.x<.97 and low.y==1. and work.fragments.chips.is_empty(),"Partial damage stays on one corner")
	hit(car,0,13.)
	check(car.get_meta("broken_lenses")==1 and work.fragments.chips.size()==7,"First broken cover on %d"%id)
	g._update_headlights(car)
	check(lights(car).is_equal_approx(Vector2(.0,1.55)),"No flash at switch-on from a dead lamp on %d"%id)
	hit(car,0,18.)
	check(work.fragments.chips.size()==7,"Already broken lens cannot shatter again")
	hit(car,3,24.)
	g.vehicle_effects.reverse_lamps(car,true,true)
	check(is_equal_approx(car.get_node("ReverseBeam").light_energy,.34),"One reverse light still works")
	hit(car,1,24.)
	hit(car,2,24.)
	check(car.get_meta("crush_zones").size()==3 and car.get_meta("broken_lenses")==15 and
		car.get_meta("lamp_power")==Vector4.ZERO and work.fragments.chips.size()==28,"Keep all four failures when a dent expires")
	check(car.get_node("ReverseBeam").light_energy==.0 and lights(car)==Vector2.ZERO,"No projected light survives four blown bulbs")
	if not car.has_meta("wagon"):
		for key in ["front_lens","rear_lens"]:
			check(car.get_meta(key).get_shader_parameter("lamp_power")==Vector4.ZERO,"Dead bulbs reach "+key)
	work.restore(car)
	check(not car.has_meta("lamp_power") and not car.has_meta("broken_lenses") and
		is_equal_approx(car.get_node("ReverseBeam").light_energy,.68) and lights(car).is_equal_approx(Vector2.ONE*1.55),"Repair resets all projected beams")
	if not car.has_meta("wagon"):
		check(car.get_meta("rear_lens").get_shader_parameter("lamp_power")==Vector4.ONE,"Repair resets the tail lamps")
	g.vehicle_effects.reverse_lamps(car,false)
	print("CIRCUITS ",id," complete")

func test()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	if not g.city.night:g.city.change_time()
	for i in 15:
		var car:Node3D
		if i==11:car=g.player_car
		elif i>=12:car=g.pursuit.team[i-12].car
		else:car=g.make_car(Vector3(3.,0.,19.),g.CORAL if i==10 else Color("304589"),false,i if i<10 else 0)
		circuits(car)
	g.queue_free()
	await process_frame
	await create_timer(.37).timeout
	if fails==0:print("PASS lamp_power")
	quit(int(fails>0))
