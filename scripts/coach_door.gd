extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

# A single reusable set of hinged surfaces for the active car. Keep
# the parked and distance models unmodified while the rest of the fleet
# stays batched. The baked halves contain geometry only, never livery.
const Cutter:=preload("res://scripts/door_cut.gd")
const Finish:=preload("res://scripts/interior_finishes.gd")
const Parts:=preload("res://scripts/door_lining.gd")
const DATA:="res://assets/doors/"
const PARAMETERS:=[&"wing_frame",&"sedan_livery",&"sedan_rear_glass",&"chassis_ratio",&"panel_state",
	&"crush_a",&"crush_b",&"crush_c",&"crash_flex",&"body_finish",&"wagon_body",
	&"rear_defroster",&"cabin_density",&"window_travel",&"wiper_clearance",&"windscreen"]
var pivot:Node3D
var outer:Node3D
var vehicle:Node3D
var side:=1.
var held:Array[MeshInstance3D]=[]
var cabin:Node3D
var hinge:Vector3
var handle:Vector3
var lining:=ShaderMaterial.new()
var section:Dictionary
var previous:={}
var panels:=0
var amount:=.0
var travel:=1.064
var bindings:Array=[]
var skins:Array[MeshInstance3D]=[]
var trim_cache:={}
var library:={}
var pending:Array[String]=[]

static func model(car:Node3D)->int:
	return 10 if car.has_meta("wagon") else int(car.get_meta("series",0))

static func sources(car:Node3D)->Array[MeshInstance3D]:
	var result:Array[MeshInstance3D]=[]
	if car.has_meta("wagon"):
		# Only the shell, window and belt trim span the seam. Deformable
		# accessories like the wipers stay attached to the fixed body.
		for panel in car.get_children():
			if panel is MeshInstance3D and (panel.has_meta("estate_panel") or panel.name==&"EstateBodyTrim"):
				result.append(panel)
	else:result.append(car.get_meta("cabin_glass"))
	return result

static func path_for(id:int,s:float,k:int)->String:
	return DATA+"%02d%s%d.res"%[id,"l" if s<0 else "r",k]

# Each workshop design has its own pre-cut skins. The hinge, driver
# position and inner lining still belong to the physical chassis.
static func panel_path(car:Node3D,s:float,k:int)->String:
	return path_for(preload("res://scripts/fleet.gd").design(car),s,k)

static func rest(car:Node3D,p:Node3D)->Transform3D:
	return car.get_meta("spring_rest",{}).get(p.get_instance_id(),p.transform)

static func generate(src:Mesh,pose:Transform3D,id:int,s:float)->ArrayMesh:
	var result:=Cutter.new().split(src,pose,Cutter.sizes(id),s)
	var fixed:ArrayMesh=result.body
	fixed.set_meta("panel",result.door)
	fixed.set_meta("moving_slots",result.slots)
	fixed.set_meta("fixed_slots",result.fixed)
	fixed.set_meta("count",result.triangles)
	fixed.set_meta("donor_count",src.get_surface_count())
	return fixed

func _ready()->void:
	name="HingedCoachwork"
	outer=Node3D.new()
	pivot=Node3D.new()
	add_child(outer)
	add_child(pivot)
	lining.shader=preload("res://scripts/room_finish.gdshader")
	Finish.dress(lining)
	hide()

# Fetch at most three files in the background, enough for the estate.
# Only the approached side is predicted. Paint and wear still come from
# the specific car at the moment the hinge opens.
func predict(car:Node3D,where:Vector3)->void:
	if not car or not car.has_meta("cabin_glass") or not car.has_node("Cockpit"):return
	var id:=model(car)
	var direction:=-1. if car.to_local(where).x<=.0 else 1.
	for k in (3 if id==10 else 1):
		var path:=panel_path(car,direction,k)
		if library.has(path) or pending.has(path) or pending.size()>=3:continue
		if not ResourceLoader.exists(path):continue
		# The headless renderer has no render queue. Loading multiple
		# estate panels on workers can collide with a main-thread mesh
		# allocation there. Retain prediction but build those RIDs in order.
		if DisplayServer.get_name()=="headless":
			library[path]=load(path)
		elif ResourceLoader.load_threaded_request(path)==OK:
			pending.append(path)

func collect()->void:
	if pending.is_empty():return
	var path:=pending.front() as String
	if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	_accept(path)

func _accept(path:String)->void:
	var mesh=ResourceLoader.load_threaded_get(path)
	pending.erase(path)
	if mesh is ArrayMesh:library[path]=mesh

func _exit_tree()->void:
	while not pending.is_empty():_accept(pending.front())

func warm(car:Node3D,direction:float)->void:
	var id:=model(car)
	var parts:=sources(car)
	for k in parts.size():
		var path:=panel_path(car,direction,k)
		if pending.has(path):_accept(path)
		if library.has(path):continue
		if ResourceLoader.exists(path):
			library[path]=load(path)
		else:
			library[path]=generate(parts[k].mesh,rest(car,parts[k]),id,direction)
	trim_for(id,direction)

func trim_for(id:int,direction:float)->Array:
	var key:=id*2+int(direction>0)
	if not trim_cache.has(key):
		var kit:=Parts.new()
		kit.lining(Cutter.sizes(id),direction)
		var sill:=Parts.new()
		sill.frame_kit(Cutter.sizes(id),direction)
		trim_cache[key]=[kit.bake(),sill.bake()]
	return trim_cache[key]

func open(car:Node3D,direction:float,passenger_side:=false)->void:
	if vehicle:release()
	vehicle=car
	var id:=model(car)
	side=direction
	section=Cutter.sizes(id)
	hinge=section.hinge
	hinge.x*=side
	handle=section.handle
	handle.x*=side
	warm(car,side)
	var parts:=sources(car)
	panels=0
	for k in parts.size():
		var src:=parts[k]
		var rest_pose:=rest(car,src)
		var mesh:ArrayMesh=library[panel_path(car,side,k)]
		if not mesh.get_meta("count"):continue
		_attach(outer,src,mesh,mesh.get_meta("fixed_slots"),rest_pose)
		_attach(pivot,src,mesh.get_meta("panel"),mesh.get_meta("moving_slots"),rest_pose.translated(-hinge))
		held.append(src)
		previous[src]=src.visible
		src.hide()
		panels+=mesh.get_meta("count")
	# The estate's mirror is a pair of bolt-on parts. Carry the existing
	# mounting pose, including any collision offset, through the hinge.
	if id==10:
		for lens:MeshInstance3D in car.get_node("WagonDoorTrim").get_children():
			if lens.position.x*side<.0:continue
			var pose:=rest(car,lens.get_parent())*lens.transform
			_attach(pivot,lens,lens.mesh,PackedInt32Array([0]),pose.translated(-hinge))
			held.append(lens)
			previous[lens]=lens.visible
			lens.hide()
	var trim:Array=trim_cache[id*2+int(side>0)]
	for i in 2:
		var layer:=MeshInstance3D.new()
		layer.mesh=trim[i]
		layer.material_override=lining
		if i==0:
			pivot.add_child(layer)
			layer.position=-hinge
		else:outer.add_child(layer)
	cabin=car.get_node_or_null("Cockpit")
	if cabin:
		if side in cabin.liners:cabin.liners[side].hide()
		if not passenger_side:
			cabin.set_meta("door_moving",true)
			cabin.driver.hide()
			if cabin.head:cabin.head.hide()
	pivot.position=hinge
	move(.0)
	show()

func _attach(parent:Node3D,src:MeshInstance3D,mesh:ArrayMesh,slots:PackedInt32Array,pose:Transform3D)->void:
	var unit:=MeshInstance3D.new()
	unit.mesh=mesh
	unit.transform=pose
	parent.add_child(unit)
	for i in slots.size():
		unit.set_surface_override_material(i,src.get_active_material(slots[i]))
	for property in PARAMETERS:
		var value=ObjectValues.read(src, property)
		if value!=null:ObjectValues.write(unit, property,value)
	if src==vehicle.get_meta("cabin_glass"):bindings.append(unit)
	if src==vehicle.get_meta("cabin_glass") or src.has_meta("estate_panel"):skins.append(unit)

func move(v:float)->void:
	amount=clampf(v,.0,1.)
	var glass:MeshInstance3D=vehicle.get_meta("cabin_glass")
	var chassis:=glass.transform*rest(vehicle,glass).affine_inverse()
	global_transform=vehicle.global_transform*chassis
	pivot.rotation.y=side*amount*travel
	for property in [&"panel_state",&"window_travel",&"windscreen",&"wiper_clearance"]:
		var value=ObjectValues.read(glass,property)
		if value!=null:
			for unit in (skins if property==&"panel_state" else bindings):ObjectValues.write(unit,property,value)

func knob(inside:=false)->Vector3:
	var grasp:=handle
	if inside:
		grasp.x=side*(section.width-.172)
		grasp.y=section.belt-.191
		grasp.z=lerpf(section.front,section.end,.63)
	return pivot.to_global(grasp-hinge)

func release()->void:
	for src in held:
		if is_instance_valid(src):src.visible=previous[src]
	previous.clear()
	held.clear()
	bindings.clear()
	skins.clear()
	for branch:Node3D in [outer,pivot]:
		for item in branch.get_children():item.free()
	if is_instance_valid(cabin):
		cabin.remove_meta("door_moving")
		if side in cabin.liners:cabin.liners[side].show()
		var driving:bool=cabin.game.current_car==vehicle
		if driving:cabin.fit_driver()
		cabin.driver.visible=driving
		if cabin.head:cabin.head.visible=driving
	cabin=null
	vehicle=null
	hide()
