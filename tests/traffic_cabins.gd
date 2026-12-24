extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Rider := preload("res://scripts/rider_clothes.gd")
const Fleet := preload("res://scripts/fleet.gd")
const Values := preload("res://scripts/object_values.gd")
const Units := preload("res://scripts/units.gd")
const Cabin := preload("res://scripts/vehicle_cabin.gd")
const Door := preload("res://scripts/coach_door.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL "+what)

func check_rim(cab: Cabin, actor: MeshInstance3D) -> void:
	var grip: Vector2 = Values.read(actor,"controls")
	var hub := Vector3(-.4256,.9185,-.755)
	var rim := cab.steering_rim
	check(rim.position.is_equal_approx(hub),"Wheel centre")
	check((rim.basis*Vector3.UP).z<-.265,"Wheel leans toward the windshield")
	for side: float in [-1.,1.]:
		var p := Rider.ACROSS*side*cos(Rider.GRIP)+Rider.UP_RIM*sin(Rider.GRIP)
		var touched := hub+p.rotated(Rider.TOWARD,grip.x)
		var local := Vector3(.15*side*cos(Rider.GRIP),.138*sin(Rider.GRIP),.0)
		check(touched.distance_to(rim.transform*local)<.00001,"Both hand grips turn with the rim")

func inspect_drivers(g:Driver,cab:Cabin)->void:
	var step:=1./60.
	var car:=cab.car
	var voice:=Vector4(.31,.22,.08,.21)
	var old:=g.passenger
	g.current_car=null
	cab.passenger.mesh=cab.traffic_body
	cab.passenger.position.x=Rider.MOUNT.x
	for mode:String in ["traffic","patrol","race"]:
		for side:float in [-1.,1.]:
			for i in 42:
				g.game_time+=step
				match mode:
					"traffic":cab.traffic_pose(side,9.,step)
					"patrol":cab.patrol_pose(side,.0,step)
					"race":cab.race_pose(side,.0,.0,step)
			# A face points along local +Z. Left yaw in the car is -X.
			check(cab.rider.basis.z.x*side<-.23 and cab.rider.glance.x*side>.0016,
				mode+" eyes and head track the same curve")
			check(cab.steering*side>.93,mode+" driver steers in the direction of travel")
	cab.patrol_pose(.0,1.2,.15)
	check(cab.rider.expression.y>.17,"Steering preserves a coughing officer's expression")
	g.passenger=true
	g.current_car=car
	car.set_meta("yaw_rate",.86)
	car.set_meta("speed",14.)
	cab.rider.finish.set_shader_parameter("speech",voice)
	for i in 52:
		g.game_time+=step
		cab._process(step)
	check(cab.head.basis.z.x<-.21 and cab.avatar.face.glance.x>.0014,"Driver tracks the bend")
	check(cab.passenger.position.x>.41 and cab.passenger.mesh==cab.outfits["visitor"]
		and cab.passenger.visible and cab.driver.visible,"A passenger moves to the empty seat and releases the wheel")
	check(cab.rider.basis.z.x<-.37 and cab.rider.glance.x>.0027
		and cab.rider.finish.get_shader_parameter("speech")==voice,"Speaking passenger turns to the driver")
	var before:=cab.head.transform
	var other:=cab.rider.transform
	g.photo_mode.active=true
	car.set_meta("yaw_rate",-.95)
	cab._process(.1)
	check(cab.head.transform==before and cab.rider.transform==other,"Photo mode holds both poses")
	g.photo_mode.active=false
	cab.rider.finish.set_shader_parameter("speech",Vector4.ZERO)
	g.cabin=92.
	for i in 60:
		g.game_time+=step
		cab._process(step)
	check(cab.rider.expression.y>.48 and cab.head.basis.z.x>.23,"Passenger reacts while driver keeps watching the road")
	g.passenger=old
	g.cabin=.0
	g.current_car=null
	car.set_meta("speed",.0)
	car.set_meta("yaw_rate",.0)
	cab._process(step)

func inspect_mirror(cab:Cabin,shell:PackedVector3Array,id:int)->void:
	# A straight stalk could cut across the glass on the way from a
	# shallow windscreen to the back of the mirror. Trace from both seats.
	var housing:=cab.freshener
	var checks:=[shell]
	if id>10:
		checks.append(housing.transform*housing.mesh.get_faces())
	for points:PackedVector3Array in checks:
		for j in range(0,points.size(),3):
			if maxf(points[j].y,maxf(points[j+1].y,points[j+2].y))<1.1:continue
			for side:float in [-1.,1.]:
				var eye:=Vector3(.395*side,1.12,-.39)
				for lift:float in [-.014,.0,.02]:
					var goal:=housing.position+Vector3(.0,lift,.0263)
					var hit:Variant=Geometry3D.segment_intersects_triangle(eye,goal,
						points[j],points[j+1],points[j+2])
					if hit!=null:
						check(false,"Mirror obstructed on design %d at %s"%[id,hit])
						return

func inspect_seat(cab:Cabin,id:int)->void:
	var seat:MeshInstance3D=cab.get_node("Touring" if id==11 else "Cabin")
	var shell:=seat.mesh.get_faces()
	inspect_mirror(cab,shell,id)
	check(cab.driver.position.is_equal_approx(Rider.MOUNT),"Shared front track datum")
	check(cab.steering_rim.position.distance_to(cab.driver.position)>.45,"Driver reach at least 45 cm")
	for side:float in [-1.,1.]:
		var chest:=Vector3(side*.434,.89,Rider.MOUNT.z)
		var gap:=INF
		for i in range(0,shell.size(),3):
			var p:Variant=Geometry3D.segment_intersects_triangle(chest,chest+Vector3.BACK*.307,
					shell[i],shell[i+1],shell[i+2])
			if p!=null:gap=minf(gap,p.z-chest.z)
		print("Seat ",id," side ",side," backrest ",gap)
		check(gap>.048 and gap<.198,"Back support behind the shirt %d side %.1f"%[id,side])

func inspect_intake(car: Node3D, side: float, liner: MeshInstance3D) -> void:
	# Compare the back half of the door insert to the actual V12
	# intake, where the body narrows behind the front seats.
	var paint: MeshInstance3D=car.get_meta("cabin_glass")
	var data:=paint.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=Door.rest(car,paint)*data[Mesh.ARRAY_VERTEX]
	var faces:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var inner:=.0
	for at:Vector3 in liner.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if at.y<.72 and at.z>-.18:inner=maxf(inner,at.x*side)
	var clearance:=9.
	for i in range(0,faces.size(),3):
		for z:float in [.08,.233,.359]:
			var start:=Vector3(.69*side,.437,z)
			var hit:Variant=Geometry3D.segment_intersects_triangle(start,start+Vector3(side*.42,0,0),
				points[faces[i]],points[faces[i+1]],points[faces[i+2]])
			if hit!=null:clearance=minf(clearance,absf(hit.x)-inner)
	check(clearance>.005 and clearance<.063,"Door insert stays behind the intake on both sides")

func inspect_wagon(car: Node3D) -> void:
	var sources := Door.sources(car)
	check(sources.size()==3,"Body, window and garnish")
	var window: MeshInstance3D = car.get_meta("cabin_glass")
	var glass := window.mesh.get_faces()
	var clear := true
	for i in range(0,glass.size(),3):
		var seat := Vector3(.28,1.09,-.196)
		if Geometry3D.segment_intersects_triangle(seat,seat+Vector3.DOWN*.33,
				glass[i],glass[i+1],glass[i+2])!=null:clear=false
	check(clear,"No horizontal window blocking the seats")
	for source in sources:
		var triangles := source.mesh.get_faces()
		for i in range(0,triangles.size(),3):
			for x: float in [-.63,-.18,.18,.63]:
				var at := Vector3(x,1.054,-.16)
				if Geometry3D.segment_intersects_triangle(at,at+Vector3.DOWN*.539,
						triangles[i],triangles[i+1],triangles[i+2])!=null:clear=false
	check(clear,"Luggage shelf, glass and steel clear the dash")
	for s: float in [-1.,1.]:
		for i in sources.size():
			var recut := Door.generate(sources[i].mesh,sources[i].transform,10,s)
			var saved := load(Door.path_for(10,s,i)) as ArrayMesh
			check(recut.get_faces()==saved.get_faces() and
				recut.get_meta("panel").get_faces()==saved.get_meta("panel").get_faces(),
				"The open estate keeps the original clearances")

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g := Driver.new()
	root.add_child(g)
	g.set_process(false)
	var models := {}
	var forms := {}
	var wheels := {}
	var instruments := {}
	for car in g.vehicle_obstacles:
		var id := Fleet.design(car)
		if models.has(id):continue
		models[id]=car
		var cab := car.get_node("Cockpit") as Cabin
		var frame:=cab.freshener
		var mirror:ArrayMesh=Cabin.MIRRORS.get_meta("standard" if id<=10 else "touring")
		check(frame.mesh==mirror and frame.material_override==g.art.rearview
			and mirror.get_surface_count()==1 and mirror.get_meta("far_count")<960
			and mirror.surface_get_array_index_len(0)<=10800 and cab.published.is_finite(),
			"Fitted mirror and card share a draw on design %d"%id)
		check(cab.liners.size()==2 and cab.steering_rim!=null,"Driver and passenger door trim")
		for s: float in [-1.,1.]:
			var liner: MeshInstance3D = cab.liners[s]
			if id==2:inspect_intake(car,s,liner)
			check(liner.mesh==g.boarding.door.trim_for(Door.model(car),s)[0]
				and (cab.transform * liner.transform).is_equal_approx(Transform3D.IDENTITY),
				"Closed lining stays in its own chassis")
		inspect_seat(cab,id)
		if id==10:inspect_wagon(car)
		if id>10:continue
		var style := Cabin.TRIMS.get_meta("design_%d"%id) as Resource
		var cushion := cab.get_node("Cabin") as MeshInstance3D
		forms[cushion.mesh]=true
		wheels[cab.steering_rim.mesh]=true
		instruments[cab.cluster.mesh]=true
		check(cushion.mesh==style.get_meta("Cabin") and cushion.visibility_range_end==Cabin.GLASS_RANGE,
			"Seat clearance and range")
		check(cab.cluster.mesh==style.get_meta("Instruments") and cab.cluster.visibility_range_end==11.,
			"Vehicle-specific instrument set")
		cab.traffic_pose(.75,6.1,.33)
		check_rim(cab,cab.passenger)
		var active: Vector4 = Values.read(cab.cluster,"readings")
		check(active.x>13. and active.x<14. and active.w==1.,"Traffic driver powers the gauges")
	check(models.size()==15 and forms.size()==11 and wheels.size()==11 and instruments.size()==11,
		"Unique seating, wheels and gauges across all civilian models")
	var first: Node3D = models[2]
	var copy := g.make_car(Vector3(3,0,37),Color.RED,false,2)
	var cab: Cabin = first.get_node("Cockpit")
	var other: Cabin = copy.get_node("Cockpit")
	check(cab.cluster.material_override==other.cluster.material_override,"Reuse the same finish across cars")
	g.current_car=first
	first.set_meta("speed",21.2)
	first.set_meta("yaw_rate",-.82)
	var motor := g.sound.motor
	motor.vehicle=first
	motor.gear=3
	motor.rpm=4123.
	cab._process(.62)
	check_rim(cab,cab.driver)
	var active: Vector4 = Values.read(cab.cluster,"readings")
	check(active.is_equal_approx(Vector4(Units.mph(21.2),4123./7000.,3.,1.)) and other.last_reading==Vector4.ZERO,
		"Only the player's gauges reflect actual speed, RPM and gear")
	first.set_meta("speed",-3.)
	motor.gear=-1
	cab._process(.1)
	check(cab.last_reading.z==-1. and cab.last_reading.x>6.,"Reverse lights the correct symbol")
	g.current_car=null
	motor.vehicle=null
	cab._process(.1)
	check(cab.last_reading==Vector4.ZERO,"Instruments switch off on exit")
	inspect_drivers(g,other)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failures:print("PASS traffic_cabins")
	quit(int(failures>0))
