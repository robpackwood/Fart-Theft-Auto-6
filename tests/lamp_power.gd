extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Mount:=preload("res://scripts/lamp_mounts.gd")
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

func verify_mount(car:Node3D,id:int)->void:
	var target:Vector3=Mount.FRONT[id]
	var housing:Array[MeshInstance3D]=[]
	if id==10:
		for child:MeshInstance3D in car.get_node("WagonLampHousings").get_children():housing.append(child)
	else:housing.append(car.get_meta("cabin_glass"))
	var bounds:=AABB()
	var found:=false
	for panel:MeshInstance3D in housing:
		for i in panel.mesh.get_surface_count():
			if panel.get_active_material(i)!=car.get_meta("front_lens"):continue
			var arrays:=panel.mesh.surface_get_arrays(i)
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
			for k in verts.size():
				var p:=panel.transform*verts[k]
				if p.x<=.0 or p.z>=-1.15:continue
				if id not in [3,4] and not uv.is_empty() and id<10 and roundi(uv[k].x*.25)!=2:continue
				bounds=bounds.expand(p) if found else AABB(p,Vector3.ZERO)
				found=true
	check(found and bounds.grow(.083).has_point(target),"Lamp mount on %d misses its actual optics at %s"%[id,bounds])
	var light:SpotLight3D=car.get_node("Headlights").get_child(1)
	check(light.position.is_equal_approx(target) and is_equal_approx(tan(-light.rotation.x)*7.2,target.y),"Spot placement on %d"%id)

func mirrored(car:Node3D,id:int,power:Vector4,expected:int)->void:
	var profile:RefCounted=g.vehicle_effects.projection
	profile.sources=0
	profile.reflections(car,Mount.frame(car),id,power,true,1.,1.)
	check(profile.sources==expected,"Reflected lamp count on %d"%id)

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
	verify_mount(car,id)
	check(lights(car).is_equal_approx(Vector2(.0,1.55)),"No flash at switch-on from a dead lamp on %d"%id)
	hit(car,0,18.)
	check(work.fragments.chips.size()==7,"Already broken lens cannot shatter again")
	hit(car,3,24.)
	g.vehicle_effects.reverse_lamps(car,true,true)
	mirrored(car,id,car.get_meta("lamp_power"),3)
	var backing:SpotLight3D=car.get_node("ReverseBeam")
	check(is_equal_approx(backing.light_energy,.34) and is_equal_approx(backing.position.x,-Mount.REVERSE[id].x),"Spill follows the surviving reverse lamp")
	hit(car,1,24.)
	hit(car,2,24.)
	check(car.get_meta("crush_zones").size()==3 and car.get_meta("broken_lenses")==15 and
		car.get_meta("lamp_power")==Vector4.ZERO and work.fragments.chips.size()==28,"Keep all four failures when a dent expires")
	mirrored(car,id,car.get_meta("lamp_power"),0)
	check(car.get_node("ReverseBeam").light_energy==.0 and lights(car)==Vector2.ZERO,"No projected light survives four blown bulbs")
	if not car.has_meta("wagon"):
		for key in ["front_lens","rear_lens"]:
			check(car.get_meta(key).get_shader_parameter("lamp_power")==Vector4.ZERO,"Dead bulbs reach "+key)
	work.restore(car)
	check(not car.has_meta("lamp_power") and not car.has_meta("broken_lenses") and
		is_zero_approx(backing.position.x) and is_equal_approx(backing.light_energy,.68) and lights(car).is_equal_approx(Vector2.ONE*1.55),"Repair resets all projected beams")
	if not car.has_meta("wagon"):
		check(car.get_meta("rear_lens").get_shader_parameter("lamp_power")==Vector4.ONE,"Repair resets the tail lamps")
	g.vehicle_effects.turn_signal(car,1.,true)
	mirrored(car,id,Vector4.ONE,8)
	g.vehicle_effects.turn_signal(car,.0,false)
	g.vehicle_effects.reverse_lamps(car,false)
	var lamps:RefCounted=g.vehicle_effects.projection
	var save:Vector3=g.camera.position
	g.camera.position=car.position+Vector3(.0,1.4,7.)
	g.vehicle_effects.brake_lamps(car,true)
	g.vehicle_effects.turn_signal(car,-1.,true)
	lamps.lit_pairs=0
	lamps.signal_spill(g,car,Mount.frame(car),id,Vector4.ZERO,1.)
	check(lamps.lit_pairs==0,"Dark lenses cast no light")
	lamps.signal_spill(g,car,Mount.frame(car),id,Vector4(0.,1.,1.,1.),1.)
	check(lamps.lit_pairs==1,"Broken left headlamp stops front amber projection")
	lamps.lit_pairs=0
	lamps.signal_spill(g,car,Mount.frame(car),id,Vector4.ONE,1.)
	check(lamps.lit_pairs==2,"Both turn lamps live on %d"%id)
	g.camera.position=car.position+Vector3.BACK*25.
	lamps.signal_spill(g,car,Mount.frame(car),id,Vector4.ONE,1.)
	check(lamps.lit_pairs==2,"Distant cars leave the spill pool")
	g.vehicle_effects.brake_lamps(car,false)
	g.vehicle_effects.turn_signal(car,.0,false)
	g.camera.position=save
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
	var lamps:RefCounted=g.vehicle_effects.projection
	for i in 15:
		var car:Node3D
		if i==11:car=g.player_car
		elif i>=12:car=g.pursuit.team[i-12].car
		else:car=g.make_car(Vector3(3.,0.,19.),g.CORAL if i==10 else Color("304589"),false,i if i<10 else 0)
		circuits(car)
		lamps.rank(car,float(15-i))
	check(lamps.active.size()==lamps.LIMIT and lamps.distances[0]==1. and lamps.distances[-1]==float(lamps.LIMIT),"Closest cars must keep priority")
	lamps.rank(g.player_car,-1.)
	check(lamps.active.front()==g.player_car and lamps.active.size()==lamps.LIMIT,"Always reserve a beam for the player")
	g.queue_free()
	await process_frame
	await create_timer(.37).timeout
	if fails==0:print("PASS lamp_power")
	quit(int(fails>0))
