extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func wheel_ranges()->void:
	var series:={}
	var shared:=true
	var supported:=true
	for car:Node3D in g.vehicle_obstacles:
		var id:=-1 if car.has_meta("wagon") else int(car.get_meta("series"))
		if series.has(id):continue
		series[id]=true
		var horizon:MeshInstance3D=car.get_node("Horizon")
		var bounds:=horizon.custom_aabb if horizon.custom_aabb.has_volume() else horizon.get_aabb()
		var center:=horizon.global_transform*bounds.get_center()
		var shadow:MeshInstance3D=car.get_meta("actor_shadow")
		var layout:Vector4=shadow.get_instance_shader_parameter("axle_centers")
		for hub:Node3D in car.get_meta("axles"):
			var contact:Vector3=hub.transform*(hub.get_child(0) as Node3D).position
			var offset_index:=0 if contact.z<0. else 2
			supported=supported and is_equal_approx(absf(contact.x),layout[offset_index]) and is_equal_approx(contact.z,layout[offset_index+1])
			var tire:MeshInstance3D=hub.get_node("StreetWheel")
			var offset:=center.distance_to(tire.global_transform*tire.get_aabb().get_center())
			shared=shared and tire.get_node_or_null(tire.visibility_parent)==horizon
			shared=shared and tire.visibility_range_end>horizon.visibility_range_begin+offset
			shared=shared and (hub.get_child(0) as MeshInstance3D).visibility_range_end==tire.visibility_range_begin
	check(shared and series.size()>=11,"All four tires switch with the full car from every direction on all ten series and the wagon")
	check(supported,"Contact patches line up with the wheels on all chassis, including the wagon offsets")

func wheel_models() -> void:
	var models := {}
	var variants := {}
	var aligned := true
	var fitted := true
	var rolling := true
	var mapped := true
	for car: Node3D in g.vehicle_obstacles:
		var id := 10 if car.has_meta("wagon") else int(car.get_meta("series"))
		var first := not variants.has(id)
		variants[id] = true
		var poses := {}
		for pivot: Node3D in car.get_meta("axles"):
			var wheel := pivot.get_child(0) as MeshInstance3D
			var hub := wheel.get_child(0) as MeshInstance3D if id == 10 else wheel
			var key := id*2 + int(pivot.position.x < 0.)
			if not models.has(key):
				models[key] = hub.mesh
			fitted = fitted and models[key] == hub.mesh and hub.get_active_material(0).resource_name == "casting"
			var middle := pivot.get_node("StreetWheel") as MeshInstance3D
			mapped = mapped and int(middle.get_instance_shader_parameter("wheel_series")) == id
			if first:
				var surface := hub.mesh.surface_get_arrays(0)
				var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
				var lo := 0.
				var hi := 0.
				var outward := signf(pivot.position.x)
				for vertex in points:
					lo = minf(lo,vertex.x*outward)
					hi = maxf(hi,vertex.x*outward)
				var rotation := pivot.global_basis.inverse()*hub.global_basis
				aligned = aligned and hi > .12 and lo > -.08 and rotation.x.normalized().dot(Vector3.RIGHT) > .999
				poses[pivot] = pivot.transform
				poses[wheel] = wheel.transform
				if id != 10:
					var saddle := pivot.get_node("BrakeSaddle") as MeshInstance3D
					poses[saddle] = saddle.transform
		if first:
			g._animate_wheels(car,.2,.4,.1)
			for part: Node3D in poses:
				var original: Transform3D = poses[part]
				if part.name == "BrakeSaddle":
					rolling = rolling and part.transform.is_equal_approx(original)
				elif part is MeshInstance3D:
					rolling = rolling and not part.basis.is_equal_approx(original.basis)
				part.transform = original
			var far := car.get_node("Horizon") as MeshInstance3D
			var texcoords: PackedVector2Array = far.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var count := 0
			for uv in texcoords:
				if uv.x > 4.5:
					count += 1
					mapped = mapped and int(uv.y) == id
			mapped = mapped and count > 0
	check(models.size()==22 and fitted and g.art.rims.cache.size()==22,"All vehicles reuse the correct pair of Blender castings")
	check(aligned and rolling,"All 44 hubs face outward and spin independently of their brake saddles")
	check(mapped,"Street and horizon wheels retain the correct face for every model")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	wheel_ranges()
	wheel_models()
	var registration:Dictionary={}
	var loop:Dictionary={}
	var checks:Dictionary={}
	for car:Node3D in g.traffic:loop[car.get_meta("series")]=true
	for car:Node3D in g.vehicle_obstacles:
		var id:int=car.get_meta("series")
		var plate:String=car.get_meta("registration_id")
		registration[plate]=true
		if id<5:continue
		var model:String=g.Fleet.SPECS[id].name
		var paint:MeshInstance3D=car.get_meta("cabin_glass")
		var distant:MeshInstance3D=car.get_node("StreetBody")
		if checks.has(id):
			if paint.mesh!=checks[id]:check(false,"Reuse body mesh on "+plate)
		else:
			checks[id]=paint.mesh
			var dims:=paint.mesh.get_aabb().size*paint.scale
			var other:=distant.mesh.get_aabb().size*distant.scale
			check(dims.distance_to(other)<.075 and dims.x>4.2 and dims.x<5.52 and dims.y>1.32 and dims.y<2.1,model+" matching body shapes "+str(dims))
			check(loop.has(id),model+" on public roads")
			check(car.get_meta("axles").size()==4 and car.has_node("Cockpit"),model+" suspension and passenger cabin")
			g.vehicle_effects.brake_lamps(car,true)
			g.vehicle_effects.reverse_lamps(car,true)
			check(car.get_meta("rear_lens").get_shader_parameter("braking") and car.get_meta("front_lens").get_shader_parameter("reversing"),model+" live lights")
		if car in g.cars and car not in g.island_traffic.fleet:
			var p:=car.position
			var exit:Vector3=g.city.car_exit_point(car,g.vehicle_obstacles,g.people)
			print(model," ",p," at ",exit)
			check(g.city.car_fits(p,car.rotation.y,g.vehicle_obstacles,car,p,g.people) and exit.is_finite(),model+" parked clear with an exit")
			if exit.is_finite():
				# Re-enter a previously borrowed car. Five fresh theft reports
				# in a row bring a patrol into the next parking space.
				car.set_meta("stolen",true)
				g.player.position=exit
				g.interact()
				check(g.current_car==car,model+" enter from sidewalk")
				if g.current_car:
					for i in 90:
						if not g.boarding.active:break
						g._process(1./30.)
					check(not g.boarding.active and not g.player.visible,model+" settled behind the wheel")
					g.keys=[KEY_W]
					for i in 8:g._process(.01666)
					g.keys=[]
					check(float(car.get_meta("speed"))>.1,model+" clears parking spot")
					car.set_meta("speed",0.)
					g.interact()
					g.current_car=null
					g.player.show()
	check(registration.size()==g.vehicle_obstacles.size(),"Distinct registrations for saved paint and stickers")
	check(checks.size()==5,"All five new vehicles represented")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS fleet")
	quit(failures)
