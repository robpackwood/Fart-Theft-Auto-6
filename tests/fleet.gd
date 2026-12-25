extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")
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
		var layout:Vector4=ObjectValues.read(shadow, "axle_centers")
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

# Recesses, open faces and handed meshes must survive indexing and
# quantisation of Blender's exposure into the vertex alpha channel.
func worn_sedans()->void:
	var seen:={}
	const RangeModel:=preload("res://scripts/vehicle_distance.gd")
	for car:Node3D in g.vehicle_obstacles:
		var series:int=car.get_meta("series")
		if series not in [3,4] or seen.has(series):continue
		seen[series]=true
		var close:MeshInstance3D=car.get_meta("cabin_glass")
		var road:MeshInstance3D=car.get_node("StreetBody")
		var label:String=g.Fleet.SPECS[series].name
		var size_delta:=close.mesh.get_aabb().size.distance_to(road.mesh.get_aabb().size)
		check(road.custom_aabb==close.custom_aabb and road.visibility_range_begin==close.visibility_range_end
			and road.transform==close.transform and size_delta<.035,label+" common body switch and matching dimensions")
		var faces:=road.mesh.get_faces()
		check(faces.size()<5600*3 and road.mesh.get_surface_count()==6,label+" street mesh budget and six finishes")
		var roles:=true
		for slot in RangeModel.SHELL.get_surface_count():
			var donor_slot:int=g.art.sedan_distance.materials[slot]
			var name:String=RangeModel.SHELL.surface_get_name(slot)
			roles=roles and close.mesh.surface_get_material(donor_slot).resource_name==name
			roles=roles and road.get_active_material(slot)==close.get_active_material(donor_slot)
		check(roles,label+" glass, chrome and both live lamp circuits retain their materials")
		# A box across the wheel could pass a bounds test. Look inwards
		# through each arch at hub height from just outside the fender.
		var open:=true
		for hub:Node3D in car.get_meta("axles"):
			var outboard:=signf(hub.position.x)
			var start:=road.transform.affine_inverse()*Vector3(outboard*1.32,.39,hub.position.z)
			var stop:=road.transform.affine_inverse()*Vector3(outboard*.846,.39,hub.position.z)
			for k in range(0,faces.size(),3):
				if Geometry3D.segment_intersects_triangle(start,stop,faces[k],faces[k+1],faces[k+2])!=null:
					open=false
					break
		check(open,label+" wheels remain visible through all four arches")
	check(seen.size()==2,"Both older body shapes checked")

func cast_shade(mesh:Mesh,slot:=0)->bool:
	var tint:PackedColorArray=mesh.surface_get_arrays(slot)[Mesh.ARRAY_COLOR]
	var shadow:=0
	var light:=0
	for c in tint:
		if c.a<.08:return false
		if c.a<.68:shadow+=1
		if c.a>.90:light+=1
	return shadow>tint.size()*.08 and light>tint.size()*.015

func workshop_shade()->void:
	const Fleet:=preload("res://scripts/fleet.gd")
	const Door:=preload("res://scripts/coach_door.gd")
	for id in [Fleet.BEAN,12,13,14]:
		var source:=Fleet.workshop(id)
		for key in ["coach","street"]:
			var mesh:ArrayMesh=source.get_meta(key)
			check(cast_shade(mesh) and cast_shade(mesh,2),"Recesses and exposed paint and trim %s %s"%[id,key])
		for side in [-1.,1.]:
			var shell:ArrayMesh=load(Door.path_for(id,side,0))
			var leaf:ArrayMesh=shell.get_meta("panel")
			var fixed:PackedInt32Array=shell.get_meta("fixed_slots")
			var moving:PackedInt32Array=shell.get_meta("moving_slots")
			var ok:=cast_shade(shell,fixed.find(2)) and cast_shade(leaf,moving.find(2))
			check(ok,"Trim shading survives door cuts %s %s"%[id,side])

func wheel_models() -> void:
	var models := {}
	var variants := {}
	var aligned := true
	var fitted := true
	var recesses:=true
	var coating:=true
	var rolling := true
	var mapped := true
	for car: Node3D in g.vehicle_obstacles:
		var id := 10 if car.has_meta("wagon") else int(car.get_meta("series"))
		var model := preload("res://scripts/fleet.gd").design(car)
		var first := not variants.has(model)
		variants[model] = true
		var poses := {}
		for pivot: Node3D in car.get_meta("axles"):
			var wheel := pivot.get_child(0) as MeshInstance3D
			var hub := wheel.get_child(0) as MeshInstance3D if id == 10 else wheel
			var key := model*2 + int(pivot.position.x < 0.)
			if not models.has(key):
				models[key] = hub.mesh
				recesses=cast_shade(hub.mesh) and recesses
			fitted = fitted and models[key] == hub.mesh and hub.get_active_material(0).resource_name == "casting"
			var middle := pivot.get_node("StreetWheel") as MeshInstance3D
			mapped = mapped and int(ObjectValues.read(middle, "wheel_series")) == id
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
					var finish:=saddle.get_active_material(0) as ShaderMaterial
					coating=coating and finish.shader==preload("res://scripts/rim.gdshader") and finish.get_shader_parameter("saddle")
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
	check(models.size()==30 and fitted and g.art.rims.cache.size()==30,"All vehicles reuse the correct pair of Blender castings")
	check(recesses and cast_shade(g.art.sedan_trim.brake),"Baked shadows in thirty castings and the brake saddle")
	check(coating,"Brake paint receives street lighting independently of the active lamps")
	check(aligned and rolling,"All 60 hubs face outward and spin independently of their brake saddles")
	check(mapped,"Street and horizon wheels retain the correct face for every model")

func dash_sightlines(shape:Mesh,pose:Transform3D)->int:
	# Driver eye to the printed dial numbers, graduations and hand travel.
	var faces:=shape.get_faces()
	var inverse:=pose.affine_inverse()
	var eye:=inverse*Vector3(-.424,1.18,-.381)
	var clear:=0
	for dial in 2:
		var hub:=Vector3(-.346 if dial else -.512,.849,-.88)
		var labels:=7 if dial else 8
		for step in (labels+1):
			var angle:=PI*(1.25-1.5*step/labels)
			for r:float in [.029,.045,.061]:
				var end:=inverse*(hub+Vector3(cos(angle),sin(angle),.0)*r)
				var view:=true
				for i in range(0,faces.size(),3):
					if Geometry3D.segment_intersects_triangle(eye,end,faces[i],faces[i+1],faces[i+2])!=null:
						view=false
						break
				if view:clear+=1
	return clear

func grips(cabin:Node3D)->void:
	const Riders:=preload("res://scripts/rider_clothes.gd")
	var wheel:MeshInstance3D=cabin.steering_rim
	var stock:ArrayMesh=preload("res://assets/detail/bean01.res").get_meta("Steering")
	var clear:=dash_sightlines(wheel.mesh,wheel.transform)
	var previous:=dash_sightlines(stock,wheel.transform)
	print("Instrument target visibility of 51 samples ",previous," to ",clear)
	check(clear>=previous+4 and clear>=32,"Swept spokes expose the instrument faces from the driving position")
	var mesh:=wheel.mesh.surface_get_arrays(0)
	var grips_ok:=wheel.mesh==preload("res://assets/detail/TouringWheel.res")
	for side:float in [-1.,1.]:
		var centre:=Vector3(side*.15*cos(Riders.GRIP),.138*sin(Riders.GRIP),.0)
		var peak:=.0
		var back:=.0
		for i in mesh[Mesh.ARRAY_VERTEX].size():
			var p:Vector3=mesh[Mesh.ARRAY_VERTEX][i]
			if mesh[Mesh.ARRAY_TEX_UV2][i].x==1. and Vector2(p.x-centre.x,p.y-centre.y).length()<.007:
				peak=maxf(peak,p.z)
				back=minf(back,p.z)
		grips_ok=grips_ok and peak>=.0158 and back<=-.0158
	check(grips_ok,"Blender leather wraps both original 32 mm grips")
	cabin._gauges(11.,2000.,2,true)
	check(ObjectValues.read(wheel,&"key_on")==true,"Buttons light with instruments")
	cabin._gauges(.0,.0,0,false)
	check(ObjectValues.read(wheel,&"key_on")==false,"Buttons switch off when parking")

# Inspect the painted surface alone, in the car's frame, behind the stamped
# plate. The bracket reaches 78 mm into the shell. Its lamps move with it.
func rear_press(panel:MeshInstance3D,plate:Vector3)->bool:
	var layer:=panel.mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=panel.transform*(layer[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var indices:PackedInt32Array=layer[Mesh.ARRAY_INDEX]
	var points:PackedVector3Array=[]
	for x in [-.226,.0,.226]:
		for y in [-.075,.0,.075]:points.append(plate+Vector3(x,y,1.))
	var lip:=plate+Vector3(.0,-.159,1.)
	points.append(lip)
	var depth:=PackedFloat32Array()
	depth.resize(points.size())
	for i in range(0,indices.size(),3):
		var a:=vertices[indices[i]]
		if a.z<2.15 or absf(a.x)>.55:continue
		for j in points.size():
			var hit:Variant=Geometry3D.ray_intersects_triangle(points[j],Vector3.FORWARD,a,vertices[indices[i+1]],vertices[indices[i+2]])
			if hit!=null:depth[j]=maxf(depth[j],hit.z)
	print("Boot panel in metres ",depth)
	for i in 9:
		if depth[i]>plate.z-.004 or depth[i]<plate.z-.074:return false
	return depth[-1]-depth[4]>.037

func personal_sedan()->void:
	var car:Node3D=g.player_car
	var body:MeshInstance3D=car.get_node("Coachwork")
	var low:MeshInstance3D=car.get_node("StreetBody")
	var cabin:Node3D=car.get_node("Cockpit")
	grips(cabin)
	var mount:Node3D=car.get_node("LicensePlate")
	check(rear_press(body,mount.position) and rear_press(low,mount.position),"Plate clears the pressed bumper at both distances")
	check(body.mesh.resource_name=="BEAN-01" and body.mesh.get_surface_count()==5 and low.mesh.get_surface_count()==5,"Personal coachwork with five live surfaces at both distances")
	check((body.get_aabb().size-low.get_aabb().size).length()<.04 and body.visibility_range_end==low.visibility_range_begin,"The street model follows the new silhouette")
	check(body.mesh!=g.police.get_node("Coachwork").mesh and car.get_node("Horizon").mesh!=g.police.get_node("Horizon").mesh,"Patrols still use the stock sedan at every distance")
	var enamel:ShaderMaterial=body.get_active_material(0)
	check(enamel.get_shader_parameter("touring") and ObjectValues.read(body, "sedan_livery")==0,"Factory paint keeps its own clearcoat without changing the livery index")
	g.city.repair_bay.apply_paint(car,1)
	check(ObjectValues.read(body, "sedan_livery")==1 and ObjectValues.read(low, "sedan_livery")==1 and enamel.get_shader_parameter("touring"),"Resprays keep the clearcoat across viewing distances")
	g.city.repair_bay.apply_paint(car,0)
	check(cabin.has_node("Touring") and cabin.liners.size()==2 and cabin.steering_rim!=null,"The passenger cabin has its own upholstery, steering and door panels")
	g.current_car=car
	var rest:Basis=cabin.steering_rim.basis
	car.set_meta("yaw_rate",.82)
	cabin._process(.11)
	check(not cabin.steering_rim.basis.is_equal_approx(rest) and cabin.driver.visible,"Steering rim and driver turn together")
	car.set_meta("yaw_rate",0.)
	g.current_car=null
	cabin._process(.11)
	g.vehicle_effects.brake_lamps(car,true)
	g.vehicle_effects.reverse_lamps(car,true)
	g.vehicle_effects.turn_signal(car,-1.,true)
	var front:ShaderMaterial=car.get_meta("front_lens")
	var rear:ShaderMaterial=car.get_meta("rear_lens")
	check(front.get_shader_parameter("reversing") and rear.get_shader_parameter("braking") and front.get_shader_parameter("signal_side")==-1. and rear.get_shader_parameter("signal_side")==-1.,"Live reversing, braking and indicator lenses")
	g.vehicle_effects.brake_lamps(car,false)
	g.vehicle_effects.reverse_lamps(car,false)
	g.vehicle_effects.turn_signal(car,0.,false)

func track_finish()->void:
	var blue:Node3D=g.player_car
	var other:Node3D=g.traffic[0]
	var state:RefCounted=blue.get_meta(&"road_finish")
	var glass:MeshInstance3D=blue.get_meta("cabin_glass")
	var stops:Vector4=ObjectValues.read(glass,&"panel_state")
	var weather:RefCounted=g.city.weather
	var old_air:Vector4=weather.air
	var old_film:float=weather.film
	weather.air.y=.0
	weather.film=.0
	var at:=Vector3(1.5,.0,.0)
	state.sample(g.city,at,.1)
	state.sample(g.city,at+Vector3.BACK*100.,.1)
	check(state.dust==.0 and state.water==.0,"Respawn leaves the paint clean")
	for i in 100:state.sample(g.city,at+Vector3.BACK*(99.-i),.1)
	var city_salt:float=state.dust
	check(city_salt>.04 and city_salt<.07,"Light dust on a 100 m dry drive")
	for i in 140:
		var p:Vector2=g.city.island.shore(.89+.26*i/140.,12.)
		state.sample(g.city,Vector3(p.x,.0,p.y),.1)
	var coast:float=state.dust
	check(coast>city_salt*5. and coast<1. and other.get_meta(&"road_finish").dust==.0,"Coastal sand belongs to one car")
	var door:Node3D=g.boarding.door
	door.open(blue,-1.)
	weather.air.y=1.
	weather.film=1.
	for i in 25:state.sample(g.city,at,.1)
	door.move(.56)
	var data:Vector4=ObjectValues.read(glass,&"panel_state")
	var bound:=data.x==stops.x and data.y==stops.y and data.z>city_salt and data.w==1.
	for mesh in state.pieces+door.skins:bound=bound and ObjectValues.read(mesh,&"panel_state")==data
	var wheels:bool=state.rolling.size()==8 and state.tread.x>.3 and state.tread.y==1.
	for part in state.rolling:wheels=wheels and ObjectValues.read(part,&"tread_state")==state.tread
	check(wheels,"Deposits reach every rolling wheel and its distance proxy")
	check(bound and door.skins.size()>=2 and state.pieces.size()>=2,"Road film reaches both LODs and hinged doors without moving window stops")
	door.release()
	for i in 400:state.sample(g.city,at,.1)
	check(state.dust<coast*.05,"Sustained rain washes a parked car")
	weather.air.y=.0
	weather.film=.0
	var before:Vector2=state.uploaded
	state.sample(g.city,at,.0)
	check(state.uploaded==before,"Zero time preserves moisture")
	for i in 100:state.sample(g.city,at,.1)
	check(state.water>.75 and state.water<.87,"Water beads linger for ten dry seconds")
	for i in 450:state.sample(g.city,at,.1,false)
	check(state.water==.0 and state.uploaded.y>.7,"Paint dries out of view without updates to distant draws")
	state.sample(g.city,at,.1)
	check(state.uploaded.y==.0,"Return to a dry parked car")
	weather.film=1.
	for i in 30:state.sample(g.city,at+Vector3.BACK*3.*i,.1)
	check(state.dust>.2 and state.water>.68,"A wet road throws spray even in dry air")
	g.bodywork.restore(blue)
	check(state.uploaded==Vector2.ZERO and ObjectValues.read(glass,&"panel_state")==stops,"Shop service clears deposits without changing window fit")
	weather.air=old_air
	weather.film=old_film

func deliveries()->void:
	var tally:={}
	var private_ok:=true
	var fitted:=true
	var absorbs:=true
	var reset:=true
	var weather:=true
	for car:Node3D in g.vehicle_obstacles:
		var cargo:=car.get_node_or_null("Consignment") as MeshInstance3D
		if not cargo:continue
		if car not in g.traffic or car==g.player_car:private_ok=false
		var name:=cargo.mesh.resource_name
		tally[name]=1+int(tally.get(name,0))
		var inside:=name=="StoreRun"
		var a:=cargo.get_aabb()
		fitted=fitted and cargo.transform==Transform3D.IDENTITY and (car.get_meta("series")==6 if inside else car.get_meta("series")==9)
		fitted=fitted and a.position.x>-.89 and a.end.x<.89 and a.end.y<1.87 and a.end.z<(1.97 if inside else 2.58)
		fitted=fitted and a.position.z>(.61 if inside else .96) and a.position.y>(.49 if inside else 1.32)
		var sizes:PackedInt32Array=cargo.mesh.get_meta("indices")
		fitted=fitted and sizes[0]>sizes[1] and sizes[1]>sizes[2]
		var spring:=preload("res://scripts/vehicle_suspension.gd").new()
		var shell:Node3D=car.get_node("Coachwork")
		var rest:=shell.transform
		spring.mount(car)
		spring._pose(car,.032,.029,-.041)
		fitted=fitted and cargo.position.length()>.01 and (cargo.transform*rest).is_equal_approx(shell.transform)
		spring.settle(car)
		var state:RefCounted=car.get_meta(&"road_finish")
		weather=weather and (cargo in state.pieces)!=inside
		g.bodywork.hit(car,car.to_global(Vector3(.16,.8,2.64)),13.)
		var dent:Vector4=ObjectValues.read(cargo,&"crush_a")
		absorbs=absorbs and dent.w>.1 and dent==ObjectValues.read(car.get_node("Coachwork"),&"crush_a")
		g.bodywork.restore(car)
		reset=reset and ObjectValues.read(cargo,&"crush_a")==Vector4.ZERO
	print("Freight ",tally)
	check(tally=={"ColdChain":2,"RushParcels":2,"StoreRun":2} and private_ok,"Deliveries use six route trucks, leaving private vehicles clear")
	check(fitted and weather,"Three detail levels sit on the deck, with road spray limited to exterior loads")
	check(absorbs and reset,"Delivery fixtures share the body's dents and repairs")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	wheel_ranges()
	worn_sedans()
	wheel_models()
	personal_sedan()
	workshop_shade()
	track_finish()
	deliveries()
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
		var design:=preload("res://scripts/fleet.gd").design(car)
		if checks.has(design):
			if paint.mesh!=checks[design]:check(false,"Reuse body mesh on "+plate)
		else:
			checks[design]=paint.mesh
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
	check(checks.size()==6 and checks.has(7) and checks.has(13) and checks[7]!=checks[13],"All five traffic models and a distinct patrol SUV")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failures:print("PASS fleet")
	quit(failures)
