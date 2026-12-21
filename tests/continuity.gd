extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failed:=0
var visible_changes:=0
var rig_swaps:=0
var routes:Dictionary={}
var poses:Dictionary={}

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		failed+=1
		push_error(label)

func move(at:Vector3,direction:Vector3,dt:float,cut:=false)->void:
	g.player.position=at
	g.camera.position=at-direction*5.+Vector3.UP*2.
	g.camera.look_at(at+direction*10.+Vector3.UP)
	var crowd:=g.island_crowds
	var cars:=g.island_traffic
	var before:=crowd._active.duplicate()
	for person:Node3D in crowd._active:
		poses[person]=person.position
		routes[person]=person.get_meta("island_route")
	for car:Node3D in cars.fleet:
		poses[car]=car.position
	cars._process(dt)
	crowd._process(dt)
	if cut:return
	for person:Node3D in crowd._active:
		if person not in before or routes[person]!=person.get_meta("island_route"):
			rig_swaps+=1
			if visible_to_eye(person.position,crowd.Distant.LIMIT):
				print("Visible walker arrival ",person.name," ",at," ",person.position)
				visible_changes+=1
	for person:Node3D in before:
		if (person not in crowd._active or routes[person]!=person.get_meta("island_route")) and visible_to_eye(poses[person],crowd.Distant.LIMIT):
			print("Visible walker retirement ",person.name," ",at," ",poses[person])
			visible_changes+=1
	for car:Node3D in cars.fleet:
		if poses[car]!=car.position and (cars._on_screen(poses[car]) or cars._on_screen(car.position)):
			print("Visible car ",at," ",poses[car]," -> ",car.position)
			visible_changes+=1

func visible_to_eye(at:Vector3,distance:float)->bool:
	var ray:=at-g.camera.position
	return ray.length_squared()<distance*distance and ray.normalized().dot(-g.camera.basis.z)>.05

func curb_height()->void:
	for person:Node3D in g.people:
		if g.city.wet_footstep_height(person.position)<.1:continue
		var here:=person.position
		var view:Node3D=person.get_meta("street_view")
		var body:Node3D=person.get_meta("actor_model")
		g.art.animate(person,.42)
		var aligned:=body.position.y>.1 and view.position==body.position
		person.position=Vector3.ZERO
		g.art.animate(person,.42)
		aligned=aligned and is_zero_approx(body.position.y) and view.position==body.position
		person.position=here
		g.art.animate(person,.42)
		check(aligned and view.position==body.position,"Near and distant shoes follow the same curb at unchanged walking speed")
		return
	check(false,"No raised sidewalk walker in the initial crowd")

func supporting_cast()->void:
	var cast:=g.art.street_cast
	var lens:=Camera3D.new()
	g.add_child(lens)
	lens.make_current()
	lens.position=Vector3(365,3,69)
	cast._process(0.)
	var grouped:=true
	var resting:=true
	for actor:Node3D in g.city.breeze_market.vendors+g.city.comedy_club.audience+g.air_miles.waiting_passengers:
		var proxy:MeshInstance3D=actor.get_meta("street_view")
		var model:Node3D=actor.get_meta("actor_model")
		grouped=grouped and proxy.mesh==g.island_crowds.distant.mesh
		for part:GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false):
			grouped=grouped and part.get_node_or_null(part.visibility_parent)==proxy
			grouped=grouped and part.visibility_range_end>0. and part.visibility_range_end<=60.
		resting=resting and not actor.get_meta("animation").active
	check(grouped,"The club, market and taxi rank switch whole bodies with their hats and badges")
	check(resting and not g.wedding.props.groom.get_meta("animation").active,"Hidden and remote supporting actors rest")
	var vendor:Node3D=g.city.breeze_market.vendors[0]
	var pose:AnimationPlayer=vendor.get_meta("animation")
	lens.position=vendor.global_position+Vector3.UP*2.
	cast._process(0.)
	check(pose.active,"A detached close camera wakes the market vendor")
	lens.cull_mask=g.stores.visit.HALL
	cast._process(0.)
	check(not pose.active,"An interior-only lens pauses the street cast")
	var portal:=g.stores.passage
	var saved:=g.camera.transform
	g.camera.transform=lens.transform
	portal.lens=g.camera
	portal.plate=MeshInstance3D.new()
	cast._process(0.)
	check(pose.active,"An open doorway preserves the street camera's animation")
	portal.plate.hide()
	cast._process(0.)
	check(not pose.active,"A closed doorway stops using the second camera")
	portal.plate.free()
	portal.plate=null
	portal.lens=null
	g.camera.transform=saved
	g.camera.make_current()
	lens.free()

func block()->void:
	var home:=Vector3(-299.,0.,-69.)
	move(home,Vector3.RIGHT,.1,true)
	for frame in 42:move(home,Vector3.RIGHT,.1)
	var crowd:=g.island_crowds
	var cars:=g.island_traffic
	var neighbours:Dictionary={}
	var slots:Dictionary={}
	var shared:=true
	var lead:Mesh
	for p:Node3D in crowd._active:
		var view:MeshInstance3D=p.get_meta("street_view")
		if lead==null:lead=view.mesh
		shared=shared and view.mesh==lead and view.visibility_range_end>=100.
		var face:MeshInstance3D=p.get_meta("portrait")
		shared=shared and face.get_node_or_null(face.visibility_parent)==view
		if p.position.distance_to(home)<48.:
			neighbours[p]=[p.get_meta("island_route"),p.get_meta("clothing").get_shader_parameter("jacket"),face.mesh,p.position]
	for i in range(cars.MOVING,cars.fleet.size()):
		var car:Node3D=cars.fleet[i]
		if car.position.distance_to(home)<77.:slots[car]=car.transform
	check(neighbours.size()>=2 and slots.size()>=2,"Street populated on arrival (%d neighbours, %d parked cars)"%[neighbours.size(),slots.size()])
	check(shared,"One distant mesh gates every whole character, including the head")
	if slots.is_empty():return
	var dent:Node3D=slots.keys()[0]
	g.bodywork.hit(dent,dent.position+dent.basis.x,13.)
	var damage:=g.bodywork.severity(dent)
	var p0:=home
	var far:=0.
	for direction:Vector3 in [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]:
		for step in 46:
			p0+=direction*(2. if direction.x!=0. else 1.)
			move(p0,direction,.08)
			g.game_time+=.08
			g.update_people(.08)
			far=maxf(far,p0.distance_to(home))
	var stable:=true
	var walked:=0
	for p:Node3D in neighbours:
		var initial:Array=neighbours[p]
		stable=stable and p in crowd._active and p.get_meta("island_route")==initial[0] and p.get_meta("clothing").get_shader_parameter("jacket")==initial[1] and p.get_meta("portrait").mesh==initial[2]
		if p.position.distance_squared_to(initial[3])>1.:walked+=1
	check(stable and walked>0,"The original pedestrians continue walking their own routes on a %.0f m detour"%far)
	stable=true
	for car:Node3D in slots:
		stable=stable and car.transform==slots[car]
	check(stable and damage>0. and g.bodywork.severity(dent)==damage,"The same parked vehicles, including a dented car, survive a circuit")
	var count:=crowd._born
	var fleet:=cars.fleet.duplicate()
	var worst:=0
	for lap in 6:
		var direction:=Vector3.RIGHT if lap%2==0 else Vector3.LEFT
		for step in 390:
			var at:=Vector3((-390.+step*2.)*direction.x,0.,-69.)
			move(at,direction,.05,step==0)
			worst=maxi(worst,crowd._active.size())
	check(visible_changes==0 and rig_swaps>50,"Fast U-turns and long straights (%d reassignments, %d visible changes)"%[rig_swaps,visible_changes])
	check(cars.fleet==fleet and count==crowd._born and worst<=crowd.LIMIT,"Fleet and rig allocation stay fixed (peak %d active)"%worst)

func sidewalk_orbit() -> void:
	# The shoulder pivot used to land inside this Freight District shop.
	g.terrain.begin_step()
	g.player.position = Vector3(-106.51287, 0, 6.014883)
	g.player.show()
	var clear := true
	for i in 72:
		var yaw := TAU * i / 72.
		g.view_yaw = yaw
		g.terrain.begin_step()
		g.update_camera(.12)
		g.terrain.finish_step(g)
		var chest := g.player.position + Vector3.UP
		var eye := g.camera.position
		clear = clear and g.camera.is_position_in_frustum(chest) and eye.distance_to(chest) > 2.
		clear = clear and g.city.camera_clearance(chest, eye).is_equal_approx(eye) and g.view_yaw == yaw
	check(clear, "Street camera keeps the player in view through a full orbit beside a shop window")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	curb_height()
	supporting_cast()
	g.terrain.begin_step()
	block()
	sidewalk_orbit()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if failed==0:print("PASS continuity")
	quit(failed)
