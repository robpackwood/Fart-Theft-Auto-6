extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const STEP := 1.0/60.0

class Pad extends Driver:
	var deflection := {}
	func axis(axis_id: JoyAxis) -> float:
		return float(deflection.get(axis_id,0.0))

var game: Pad
var car: Node3D
var city: Node3D
var objects: RefCounted
var failures := 0
var empty: Array[Node3D] = []

func _initialize() -> void:
	call_deferred("test")

func check(ok: bool, label: String) -> void:
	if ok:
		print("OK ",label)
	else:
		failures += 1
		push_error("FAIL "+label)

func input_for(axes: Dictionary, frames: int) -> void:
	game.deflection = axes
	for i in frames:
		game._process(STEP)

func r3() -> void:
	var event := InputEventJoypadButton.new()
	event.pressed = true
	event.button_index = JOY_BUTTON_RIGHT_STICK
	game._unhandled_input(event)

func controls() -> void:
	game.player.position = Vector3.ZERO
	game.player.rotation = Vector3.ZERO
	game.update_camera(1.0)
	input_for({JOY_AXIS_RIGHT_X:0.09,JOY_AXIS_RIGHT_Y:0.08},10)
	check(is_zero_approx(game.view_yaw) and is_zero_approx(game.view_tilt),"A small right-stick drift leaves the camera centered")
	var original := game.camera.position
	input_for({JOY_AXIS_RIGHT_X:0.94,JOY_AXIS_RIGHT_Y:0.38},21)
	check(game.view_yaw < -0.55 and game.view_tilt > 0.1 and game.camera.position.distance_to(original)>1.0,"The right stick orbits and tilts the camera on foot")
	check(game.player.position.is_zero_approx(),"Looking around does not move the player")
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,game.view_yaw)
	input_for({JOY_AXIS_LEFT_Y:-1.0},16)
	check(game.player.position.length()>0.35 and game.player.position.normalized().dot(ahead)>0.98,"Left-stick movement on foot follows the rotated view")
	r3()
	check(is_equal_approx(game.view_yaw,game.player.rotation.y) and is_zero_approx(game.view_tilt) and is_zero_approx(game.look_hold),"R3 recenters behind the walker")
	car.position = Vector3.ZERO
	car.rotation = Vector3.ZERO
	game.current_car = car
	game.player.hide()
	car.show()
	input_for({},1)
	check(is_zero_approx(game.view_yaw),"Entering the car clears walking orbit")
	game.update_camera(1.0)
	original = game.camera.position
	input_for({JOY_AXIS_RIGHT_X:-0.94,JOY_AXIS_RIGHT_Y:0.34},18)
	check(game.view_yaw>0.52 and game.view_tilt>0.1 and game.camera.position.distance_to(original)>1.0 and car.position.is_zero_approx() and is_zero_approx(car.rotation.y),"Right-stick look does not steer or accelerate the car")
	r3()
	check(is_zero_approx(game.view_yaw) and is_zero_approx(game.view_tilt),"R3 recenters the chase camera")
	input_for({JOY_AXIS_TRIGGER_RIGHT:1.0},30)
	var speed := float(car.get_meta("speed"))
	check(speed>3.0 and car.position.z< -0.65,"Right trigger accelerates")
	input_for({JOY_AXIS_LEFT_X:0.74,JOY_AXIS_TRIGGER_RIGHT:1.0},15)
	check(absf(car.rotation.y)>0.03 and is_zero_approx(game.view_yaw),"Left stick steers independently of camera orbit")
	input_for({JOY_AXIS_TRIGGER_LEFT:1.0},17)
	check(float(car.get_meta("speed"))<speed,"Left trigger brakes")
	input_for({JOY_AXIS_TRIGGER_LEFT:1.0},42)
	check(float(car.get_meta("speed"))< -0.35,"Holding left trigger selects reverse")

func start(at: Vector3, heading: float, speed: float) -> RefCounted:
	game.vehicle_effects.release_driver(car)
	game.bodywork.restore(car)
	car.position = at
	car.rotation = Vector3(0,heading,0)
	car.set_meta("speed",speed)
	var drive: RefCounted = game.vehicle_effects.control(car)
	drive.throttle = 0.0
	drive.brake = 0.0
	drive.steering = 0.0
	return drive

func beach() -> void:
	check(not objects.umbrellas.is_empty(),"Beach umbrellas are registered")
	const Dunes:=preload("res://scripts/dunes.gd")
	var linked:=true
	var tower:=Dunes.PARASOL.get_aabb()
	var towel:=Dunes.TOWEL.get_aabb()
	var beach_bodies:=0
	for shade in objects.umbrellas.values():
		var extent:Vector3=shade.half*2.
		linked=linked and shade.batch.mesh==Dunes.PARASOL and shade.slot<shade.batch.instance_count and shade.slot>=0
		linked=linked and tower.position.y>=-.002 and (tower.size-extent).length()<.025
	for batch:MultiMeshInstance3D in city.find_children("Towels","MultiMeshInstance3D",true,false):
		linked=linked and batch.multimesh.mesh==Dunes.TOWEL
		beach_bodies+=batch.multimesh.instance_count
	check(linked and beach_bodies==objects.umbrellas.size() and beach_bodies==138,
			"Each of the 138 moving parasols fits its collider and keeps one towel on the sand")
	check(towel.position.x>.294 and towel.end.x<2.061 and towel.position.y>=-.001 and towel.end.y<.064,
			"Folds and fringe lie outside the pole and clear of the sand")
	for mesh:ArrayMesh in [Dunes.PARASOL,Dunes.TOWEL]:
		var levels:PackedInt32Array=mesh.get_meta("indices")
		check(mesh.get_surface_count()==1 and levels[0]>levels[1] and levels[1]>levels[2] and levels[2]<1600,
				"One batched beach surface with two coarser levels")
	var pole = objects.umbrellas.values()[0]
	var at: Vector3 = pole.home.origin
	var camera_from := at+Vector3(0,1.0,1.3)
	var camera_to := at+Vector3(0,1.0,-1.3)
	check(pole.batch!=null and pole.slot>=0 and pole.slot<pole.batch.instance_count,"Beach pole retains its render instance")
	check(not city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).distance_to(camera_to)>0.6,"The standing umbrella blocks pedestrians and the camera")
	# Approach from inland. Starting parallel to the beach at this spot
	# overlaps another obstacle before the first driving step.
	var drive := start(at+Vector3.LEFT*5.5,-PI*0.5,23.0)
	check(city.car_fits(car.position,car.rotation.y,empty,car,car.position),"The beach approach starts clear of other obstacles")
	for i in 24:
		drive.drive(game,car,empty,STEP)
	check(pole.displaced and pole in objects.live and car.position.x > at.x+1.0 and drive.speed>16.0,"At 23 m/s the car passes through a lightweight umbrella without stopping")
	check(city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).is_equal_approx(camera_to),"The displaced pole leaves no invisible collision or camera box")
	var center: Vector3 = pole.center
	objects.advance(game,0.12)
	check(pole.center.distance_to(center)>0.7 and not pole.orient.is_equal_approx(pole.home.basis),"Loose canvas flies forward and tumbles")
	game.camera.position = at+Vector3.UP*2
	for i in 126:
		objects.advance(game,0.10)
	check(pole.asleep and pole.displaced and pole.bounces>0,"The canopy bounces and settles without resetting in view")
	game.camera.position = Vector3.ZERO
	car.position = at
	objects.advance(game,STEP)
	check(pole.displaced,"A parked car prevents an offscreen reset through its body")
	car.position = Vector3.ZERO
	objects.advance(game,STEP)
	check(not pole.displaced and pole not in objects.live and not city.clear_at(at,0.15) and city.camera_clearance(camera_from,camera_to).distance_to(camera_to)>0.6,"Leaving the beach restores the umbrella and both collision shapes")

func ground_contacts() -> void:
	# The small contact meshes are shared by every instance. Compare one
	# of each type against the actual LOD0 vertices, including tilted poses.
	var keys := {&"bench":"Seat",&"bin":"Litter",&"sign":"Names",&"paper_rack":"EveningDraft"}
	var counts := {}
	var fits := true
	var error := 0.0
	for cell: Array in objects.cells.values():
		for prop in cell:
			if prop.kind not in keys:
				continue
			var model := prop.root.get_node_or_null("PaintedFrame") as MeshInstance3D
			if not model or not model.mesh or prop.contacts.is_empty() or prop.resting_axes.is_empty():
				fits = false
				continue
			var key: String = keys[prop.kind]
			var source: Resource = city.fittings.CASTINGS if key in ["Names","Seat"] else city.fittings.BOXES
			fits = fits and model.mesh == source.get_meta(key) and model.material_override == city.fittings.casting
			counts[key] = counts.get(key,0)+1
			if counts[key]>1:
				continue
			var initial: Basis = prop.orient
			var data := model.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var center: Vector3 = prop.half.y * Vector3.UP
			var samples: PackedVector3Array = prop.resting_axes.duplicate()
			for i in 41:
				samples.append(Vector3(cos(i*2.4),i*.11-2.2,sin(i*2.4)).normalized())
			for j in samples.size():
				var axis := samples[j]
				prop.orient = Basis(Quaternion(axis,Vector3.UP))
				var height: float = objects._support(prop)
				var measured := -INF
				var contact := {}
				for k in indices:
					var depth := (center-points[k]).dot(axis)
					measured = maxf(measured,depth)
					if j<prop.resting_axes.size() and absf(height-depth)<.0001:
						contact[points[k]] = true
				if j<prop.resting_axes.size():fits = fits and contact.size()>=3
				error = maxf(error,absf(height-measured))
			prop.orient = initial
	print("DATA cast counts ",counts," maximum contact error ",error)
	# Each outlying diner has one bench and bin in addition to the core city.
	var diners:int=city.island.DINERS.size()
	check(fits and counts.get("Names")==81 and counts.get("Seat")==96+diners and counts.get("Litter")==74+diners and counts.get("EveningDraft")==city.DRAFT_EDITIONS.size(),
		"All street fittings use the fitted model and settle on supporting faces")
	check(error<.0001,"Rotation and contact stay within 0.1 mm of the visible geometry")

func furniture() -> void:
	# Use a real street bench with an unobstructed approach from an avenue.
	for cell in objects.cells.values():
		for seat in cell:
			if seat.kind != &"bench" or not seat.prompt_at.is_finite():
				continue
			var center: Vector2 = seat.bounds.get_center()
			var at := Vector3(center.x,0,center.y)
			for heading: float in [0.0,PI,PI*0.5,-PI*0.5]:
				var rear := Vector3.BACK.rotated(Vector3.UP,heading)
				var approach := at+rear*5.5
				car.rotation = Vector3(0,heading,0)
				if not city.car_fits(approach,heading,empty,car,approach):
					continue
				var clear := true
				for step in 12:
					var point := approach-rear*(0.25*(step+1))
					if not city.car_fits(point,heading,empty,car,point):
						clear = objects.contact(city,car,point)==seat
						break
				if not clear:
					continue
				var drive := start(approach,heading,22.0)
				drive.drive(game,car,empty,0.18)
				check(seat.displaced and drive.speed > 15.0 and not seat.prompt.has(seat.prompt_at),"A speeding car frees the bench and its reading prompt")
				objects.advance(game,0.12)
				check(seat.root.global_position.distance_to(seat.home.origin)>0.3 and game.bodywork.severity(car)>0.0,"A heavy object moves visibly and leaves body damage")
				return
	check(false,"An accessible city bench is available")

func solid_wall() -> void:
	# Approach an actual outer-district facade from its adjacent street.
	for bounds: Rect2 in city.island.lots.values():
		var at := Vector3(bounds.get_center().x,0,bounds.end.y)
		var approach := at+Vector3.BACK*6.4
		car.rotation = Vector3.ZERO
		if not city.car_fits(approach,0.0,empty,car,approach):
			continue
		var drive := start(approach,0.0,23.0)
		drive.drive(game,car,empty,0.30)
		check(car.position.z > at.z+2.2 and car.position.z < at.z+3.7 and drive.hardest>17.0 and drive.speed<1.0,"A real building still stops the bumper at speed")
		check(game.bodywork.severity(car)>0.65,"A wall strike causes significant body damage")
		return
	check(false,"A clear wall approach exists on the island")

func maintenance()->void:
	var works:RefCounted=city.public_works
	var all_clear:=true
	var bounded:=true
	var visible:=true
	var tiers:PackedInt32Array=works.KIT.get_meta("indices")
	for zone:MeshInstance3D in works.sites:
		var p:=zone.global_position
		var bypass:=p+Vector3.FORWARD*1.135
		all_clear=all_clear and city.prop_path_clear(bypass-Vector3.RIGHT*1.86,bypass+Vector3.RIGHT*1.86,.42)
		for i in range(-6,7):
			var q:=bypass+Vector3.RIGHT*.31*i
			if not city.clear_at(q,.42) or absf(city.street_floor(q)-p.y)>.001:all_clear=false
		for x:float in [-1.224,.0,1.279]:
			var q:=p+Vector3.RIGHT*x
			if city.clear_at(q,.0) or city.prop_path_clear(q+Vector3.BACK*2.,q,.21):bounded=false
			for d in [-.49,.49]:
				if absf(city.street_floor(q+Vector3.BACK*d)-p.y)>.001:bounded=false
		var aim:=p+Vector3(-1.224,.695,.0)
		var eye:Vector3=city.camera_clearance(aim+Vector3.BACK*1.872,aim-Vector3.BACK*.36)
		visible=visible and eye.z>aim.z+.208 and zone.mesh==works.KIT
	check(works.sites.size()==4 and all_clear,"Every site retains a continuous playable path behind the cones")
	check(bounded and visible,"Street and camera collision fit the kerb equipment")
	check(tiers[0]>tiers[1] and tiers[1]>tiers[2],"Water main tools have three Blender detail levels")

func hand_surface(crew:Node3D,shirt:MeshInstance3D,rig:Skeleton3D)->Vector2:
	# Test actual skin against both 17.5 mm grips. A correct wrist
	# target alone cannot tell us when a finger crosses the bar.
	var skin:=shirt.skin
	var to_handle:Transform3D=crew.tool.global_transform.affine_inverse()*rig.global_transform
	var pose:Array[Transform3D]=[]
	for j in skin.get_bind_count():
		pose.append(to_handle*rig.get_bone_global_pose(rig.find_bone(skin.get_bind_name(j)))*skin.get_bind_pose(j))
	var data:=shirt.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var low:=Vector2(INF,INF)
	for i in v.size():
		if absf(v[i].z)<.767/22.:continue
		var q:=Vector3.ZERO
		for k in 4:q+=(pose[bones[i*4+k]]*v[i])*weights[i*4+k]
		if absf(absf(q.z)-.229)>.066:continue
		var side:=int(q.z>.0)
		low[side]=minf(low[side],Vector2(q.x,q.y-.926).length())
	return low

func crews()->void:
	var works:RefCounted=city.public_works
	var minute:float=city.clock_minutes
	var now:float=game.game_time
	var camera:Camera3D=game.camera
	var transform:=camera.global_transform
	var max_slip:=.0
	var drift:=.0
	var manages:=true
	var samples:=0
	var closest:=INF
	var widest:=.0
	for i in works.operators.size():
		var crew=works.operators[i]
		var p:Vector3=crew.global_position
		city.set_clock(781.)
		camera.position=p+Vector3(1.645,1.45,3.13)
		camera.look_at(p+Vector3.UP)
		works.attend(city,camera,now)
		manages=manages and crew.visible and crew.animator.active
		var shirt:MeshInstance3D=crew.face.outfit
		var rig:Skeleton3D=shirt.get_node(shirt.skeleton)
		var unit:=rig.global_basis.x.length()
		var bind:={}
		for j in shirt.skin.get_bind_count():
			bind[shirt.skin.get_bind_name(j)]=shirt.skin.get_bind_pose(j)
		var feet:={}
		for k in 121:
			crew.animate(k*.05,.0)
			if k in [0,18,72]:
				var low:=hand_surface(crew,shirt,rig)
				closest=minf(closest,minf(low.x,low.y))
				widest=maxf(widest,maxf(low.x,low.y))
			for id in 2:
				var side:=2.*id-1.
				var prefix:="Left" if id==0 else "Right"
				var bone:=prefix+"Hand"
				var wrist:Transform3D=rig.global_transform*rig.get_bone_global_pose(rig.find_bone(bone))*bind[bone]
				var handle:=Vector3(-.041,1.223,.8*side)/unit
				var anchor:Vector3=crew.tool.to_global(Vector3(.0,.926,.229*side))
				max_slip=maxf(max_slip,anchor.distance_to(wrist*handle))
				var ankle:=rig.get_bone_global_pose(rig.find_bone(prefix+"Foot"))
				if not k:feet[id]=ankle
				drift=maxf(drift,unit*ankle.origin.distance_to(feet[id].origin))
				samples+=1
		city.set_clock(1306.)
		works.attend(city,camera,now+1.)
		manages=manages and crew.visible
		camera.look_at(p+Vector3.BACK*18.)
		works.attend(city,camera,now+2.)
		manages=manages and not crew.visible and not crew.animator.active
		camera.position=p+Vector3.UP*105.
		works.attend(city,camera,now+3.)
		manages=manages and not crew.assigned
	print("Breaker samples ",samples," worst grip and ankle travel in mm ",Vector2(max_slip,drift)*1000.)
	print("Surface radius mm ",closest*1000.," to ",widest*1000.)
	check(closest>.015 and widest<.020,"The hands of all four operators meet the rubber near its surface")
	check(samples==968 and max_slip<.0015 and drift<.0001,"Both hands follow the steel bar and both feet hold through each stroke")
	check(manages,"Crews keep shifts out of sight, then stop and release camera bounds")
	camera.global_transform=transform
	city.set_clock(minute)
	works.attend(city,camera,now)

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(509)
	game = Pad.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(true)
	car = game.cars[0]
	city = game.city
	objects = city.street_objects
	for vehicle: Node3D in game.vehicle_obstacles:
		vehicle.hide()
	for pedestrian: Node3D in game.people:
		pedestrian.hide()
	maintenance()
	crews()
	controls()
	beach()
	ground_contacts()
	furniture()
	solid_wall()
	game.queue_free()
	await process_frame
	await create_timer(0.35).timeout
	if failures==0:
		print("PASS street_objects")
	quit(failures)
