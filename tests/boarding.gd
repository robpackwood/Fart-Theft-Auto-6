extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")
const Driver:=preload("res://tests/test_driver.gd")
const Door:=preload("res://scripts/coach_door.gd")
var g:Driver
var errors:=0
func _initialize():call_deferred("run")
func expect(test:bool,why:String)->void:
	if not test:
		errors+=1
		if errors<15:push_error(why)
# The open door replaces the entire body. A stale bake can silently
# swap in an old lamp assembly on either side of the car.
func check_lights(door:Door,source:MeshInstance3D,side:float,model:int)->void:
	var body:=door.library.get(Door.path_for(model,side,0)) as ArrayMesh
	expect(body!=null,"Fixed front end loaded for this door")
	if not body:return
	var fixed:PackedInt32Array=body.get_meta("fixed_slots")
	var lamp:=fixed.find(3)
	expect(lamp>=0,"Running lights stay on the fixed body")
	if lamp<0:return
	var parked:=source.mesh.surface_get_arrays(3)
	var opened:=body.surface_get_arrays(lamp)
	if model in [0,1,2,5,6,7,8,9]:
		var moving:PackedInt32Array=body.get_meta("moving_slots")
		var repeater:=moving.find(3)
		var label:="Model %d side %d "%[model,side]
		expect(repeater>=0,label+"mirror lamp is on the moving door")
		if repeater<0:return
		var leaf:ArrayMesh=body.get_meta("panel")
		var wing:=leaf.surface_get_arrays(repeater)
		var section:=[opened,wing]
		var seen:=[0,0]
		var complete:=true
		for index:int in parked[Mesh.ARRAY_INDEX]:
			var at:Vector3=parked[Mesh.ARRAY_VERTEX][index]
			# Lamp surfaces follow the original X-long coach coordinates.
			var part:=int(absf(at.x)<1.18 and -at.z*side>.70)
			var mesh:Array=section[part]
			if seen[part]>=mesh[Mesh.ARRAY_INDEX].size():
				complete=false
				break
			var k:int=mesh[Mesh.ARRAY_INDEX][seen[part]]
			for key in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
				complete=complete and parked[key][index]==mesh[key][k]
			seen[part]+=1
		expect(complete and seen[0]==opened[Mesh.ARRAY_INDEX].size() and seen[1]==wing[Mesh.ARRAY_INDEX].size(),
			label+"all lens triangles, positions, colours and optics on the right side of the hinge")
		var stop:=fixed.find(4)
		expect(stop>=0,label+"brake lights on fixed chassis")
		if stop>=0:
			var tail:=source.mesh.surface_get_arrays(4)
			var brakes:=body.surface_get_arrays(stop)
			for key in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV]:
				expect(tail[key]==brakes[key],label+"brake lights retain the same optics")
		return
	for key in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
		expect(parked[key]==opened[key],"Same lamp shape and colour on both sides of the hinge")

func mirror_pose(car:Node3D,door:Door,design:int)->void:
	var at:=0
	for unit:MeshInstance3D in door.pivot.get_children():
		var frame=ObjectValues.read(unit,"wing_frame")
		if frame==null:continue
		if design==10:
			expect(absf(frame.w-2.*door.side)<.0001,"Lift only the glass on the moving side")
			for part:MeshInstance3D in car.get_node("WagonDoorTrim").get_children():
				expect(part.visible==(part.position.x*door.side<.0),"Opposite mirror stays on the stationary door")
				if part.mesh==unit.mesh and not part.visible:
					var pose:=Door.rest(car,part.get_parent())*part.transform
					expect(pose.translated(-door.hinge).is_equal_approx(unit.transform),"Estate mirror keeps its own bent bracket")
		else:
			expect(frame==g.art.WINGS[design],"Carry silvered glass coordinates onto the hinged mesh")
		at+=1
	var lights:=g.boarding.lighting
	expect(lights.car==car and lights.visible and lights.overhead.visible and lights.curb.visible,"A single cabin and puddle light track the active car")
	expect(lights.curb.position.x*door.side>door.section.width and lights.level>.98,"The open door carries a warm pool past the bodywork")
	var top:Vector3=lights.housing.position
	expect(absf(top.x)<.01 and top.y>door.section.belt+.151 and top.y<door.section.top+.225,"Lens between beltline and roof for "+str(design))
	expect(at==1,"One wing glass on the hinged door for model "+str(design))

func run():
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.stores.wardrobe.cast_lead(2)
	g.wallet.equip("shades",1,0,"Aviators")
	var player_rig=g.stores.wardrobe.hero
	var glasses=g.stores.wardrobe.shades
	expect(glasses.visible and glasses.mesh.get_aabb().end.y>.128,"Gold brow bar fitted")
	for foot in 2:
		var ankle:Node3D=player_rig.feet[foot]
		var shaft:MeshInstance3D=player_rig.ankle_cuffs[foot]
		var sole:MeshInstance3D=ankle.get_child(0)
		expect(shaft.get_parent()==ankle.get_parent() and shaft.mesh.get_aabb().size.y>.20,"Boot follows shin")
		expect(absf(sole.mesh.get_aabb().position.y+.09)<.001,"Sole meets the street")
		var boot:=preload("res://scripts/city_boot.gd")
		var ring:=PackedVector3Array()
		var rim:=PackedVector3Array()
		for point:Vector3 in shaft.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(point.y+.374)<.00001:ring.append(point+Vector3.UP*player_rig.LEG_LENGTH)
		for point:Vector3 in sole.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(point.y-.022)<.00001:rim.append(point)
		var joined:=0
		for p in ring:
			for q in rim:
				if p.distance_to(q)<.00001:
					joined+=1
					break
		expect(joined>=boot.SIDES,"Boot and upper share full ankle ring")
	var seen:={}
	var steps:=0
	var b:=g.boarding
	for car in g.vehicle_obstacles:
		var model:=preload("res://scripts/fleet.gd").design(car)
		if seen.has(model):continue
		seen[model]=true
		var old:bool=car.visible
		var bracket:MeshInstance3D
		var rest:=Transform3D.IDENTITY
		if model==10:
			bracket=car.get_node("WagonDoorTrim").get_child(1)
			rest=bracket.transform
			bracket.rotation.z+=.14
			bracket.position.y-=.017
		car.show()
		for s:float in [-1.,1.]:
			var at:Vector3=car.transform*Vector3(s*2.075,0,.048)
			var mesh=car.get_meta("cabin_glass")
			for enter in [true,false]:
				g.current_car=car if enter else null
				g.player.visible=not enter
				g.player.position=car.position if enter else at
				g.camera.position=at+Vector3(1.,2.,6.)
				g.camera.look_at(at+Vector3.UP)
				var original:=g.camera.transform
				b.begin(car,at,enter)
				if enter and model==10:
					for k in 3:
						var path:=Door.panel_path(car,b.side,k)
						if DisplayServer.get_name()=="headless":
							expect(b.door.library.has(path),"Predicted estate trim available before the swing")
						else:
							expect(b.door.library.has(path) or b.door.pending.has(path),"Predicted estate trim queued")
				var moved:=false
				var opened:=.0
				for i in 30:
					b.prepare()
					b.advance(.098)
					b.lighting.update(.098)
					if not b.active:break
					var r:=b.pose.rig
					if opened<.9 and b.swing>=.9:mirror_pose(car,b.door,model)
					opened=maxf(opened,b.swing)
					moved=moved or absf(r.body.rotation.x)>.429
					expect(b.door.panels>48 and not mesh.visible and not b.door.cabin.driver.visible,"Panel and single actor "+str(model))
					expect(r.guided and g.player.visible and r.feet[0].global_position.is_finite() and r.wrists[1].global_position.is_finite() and g.camera.transform.is_finite(),"Joint chain")
					for foot in 2:
						var joint:Node3D=r.feet[foot]
						var ankle_at:Vector3=r.ankle_cuffs[foot].to_global(Vector3.DOWN*r.LEG_LENGTH)
						expect(ankle_at.distance_to(joint.global_position)<.002,"Boot ankle tracking")
						var turn:Vector4=ObjectValues.read(r.ankle_cuffs[foot], "belt_rotation")
						var match_ankle:=Quaternion(turn.x,turn.y,turn.z,turn.w)
						expect(absf(match_ankle.dot(joint.quaternion))>.99999,"Shaft follows the ankle pivot")
					steps+=1
				if model in [0,1,2,5,6,7,8,9,11] and enter:check_lights(b.door,mesh,s,model)
				expect(car.get_node("Cockpit").liners[s].visible,"Restore the closed door's interior")
				expect(not b.active and opened>.973 and moved and b.closed and b.clicked,"Incomplete "+str(model))
				expect(mesh.visible and not g.player.get_meta("cartoon_hero").guided and g.player.visible!=enter and original.is_equal_approx(g.camera.transform),"Visibility or camera after "+str(model))
				expect(b.door.pivot.get_child_count()==0 and b.door.outer.get_child_count()==0,"Transient parts")
		if bracket:
			expect(bracket.visible and is_equal_approx(bracket.position.y,rest.origin.y-.017),"Return the original damaged wing to the closed wagon")
			bracket.transform=rest
		car.visible=old
	print("Vehicle bodies ",seen.size()," frames ",steps," door halves ",b.door.library.size()," errors ",errors)
	expect(seen.size()==15 and b.door.library.size()==34,"Model coverage")
	var car:Node3D=g.cars[0]
	var p:=g.city.car_exit_point(car,g.vehicle_obstacles,g.people,true)
	g.terrain.poses.erase(g.player)
	g.player.position=p
	g.current_car=null
	g.player.show()
	g.interact()
	expect(g.current_car==car and b.active,"Board from street")
	for i in 48:g._process(.05)
	expect(not b.active and g.current_car==car and not g.player.visible,"Cabin handoff")
	g.city.set_clock(1320.)
	b.lighting.update(1.)
	expect(b.lighting.panel.visible and not b.lighting.overhead.visible,"Night gauges illuminate the driver after closing")
	b.door.open(car,1.,true)
	b.door.move(.92)
	b.lighting.update(.3)
	expect(b.lighting.curb.visible and b.lighting.level>.98,"A rider activates the passenger door lamp")
	b.door.release()
	b.lighting.update(.23)
	var glow:=b.lighting.level
	expect(glow>.2 and glow<.99 and not b.lighting.curb.visible,"Door lamp goes out before the overhead light fades")
	g.paused=true
	b.lighting._process(.97)
	expect(b.lighting.level==glow,"Pause preserves the overhead fade")
	g.paused=false
	b.lighting.update(.7)
	g.city.set_clock(720.)
	b.lighting.update(.7)
	expect(not b.lighting.overhead.visible and not b.lighting.panel.visible,"Noon needs no gauge glow")
	g.interact()
	expect(not g.current_car and b.active,"Leave car")
	for i in 48:g._process(.05)
	expect(not b.active and g.player.visible and not g.current_car,"Street handoff")
	b.lighting.update(1.)
	expect(not b.lighting.visible and not b.lighting.car,"Release the parked car")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.37).timeout
	if errors==0:print("PASS boarding")
	quit(mini(1,errors))
