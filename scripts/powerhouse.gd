extends Node3D

# All coordinates are metres from the station pivot. The pier, city,
# swimming course and stair camera see the same power station.
const GATE:=preload("res://assets/missions/ControlGate.res")
const HALL:=preload("res://assets/missions/GeneratingHall.res")
const COOLER:=preload("res://assets/missions/AirCooler.res")
const HEADER:=preload("res://assets/missions/SteamRack.res")
const FLUE:=preload("res://assets/missions/FlueRail.res")
const CAGE:=preload("res://assets/missions/StackCage.res")
const BEACON:=preload("res://assets/missions/JettyBeacon.res")
const GATE_ORIGIN:=Vector3(0.,12.6,45.68)
var finish:=ShaderMaterial.new()

func _init()->void:
	name="Powerhouse"
	finish.shader=preload("res://scripts/powerhouse.gdshader")
	finish.set_shader_parameter("salt",preload("res://assets/detail/quay_rust.res"))
	finish.set_shader_parameter("deck_paint",preload("res://assets/detail/coach_enamel.res"))
	finish.set_shader_parameter("aggregate",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	finish.set_shader_parameter("night_floors",preload("res://assets/interiors/night_floors.res"))
	preload("res://scripts/surface_library.gd").rooms(finish)
	var halls:Array[Transform3D]=[]
	var cooling:Array[Transform3D]=[]
	var steam:Array[Transform3D]=[]
	var galleries:Array[Transform3D]=[]
	var cages:Array[Transform3D]=[]
	for side in [-1.,1.]:
		for i in 4:
			var x:float=side*(13.5+14.*i)
			halls.append(Transform3D(Basis.IDENTITY,Vector3(x,15.38,44.)))
			steam.append(Transform3D(Basis.IDENTITY,Vector3(x,23.442,40.)))
			if i>0:
				cooling.append(Transform3D(Basis.IDENTITY,Vector3(x,23.442,30.25)))
		var lower:=7.74
		for level:float in [22.64,35.64,53.64]:
			galleries.append(Transform3D(Basis.IDENTITY,Vector3(66.*side,level,22.)))
			var span:=(level-lower)/18.
			cages.append(Transform3D(Basis.from_scale(Vector3(1.,span,1.)),Vector3(66.*side,(level+lower)*.5,26.075)))
			lower=level
	# Keep the ladder approach and emergency console clear.
	var lamps:Array[Transform3D]=[]
	for k in [-9,-6,-3,3,6,9]:
		lamps.append(Transform3D(Basis.IDENTITY,Vector3(k*7.5,8.075,54.5)))
	_batch(BEACON,lamps)
	_batch(GATE,[Transform3D(Basis.IDENTITY,GATE_ORIGIN)])
	_batch(HALL,halls)
	_batch(COOLER,cooling)
	_batch(HEADER,steam)
	_batch(FLUE,galleries)
	_batch(CAGE,cages)

func _batch(mesh:ArrayMesh,poses:Array[Transform3D])->void:
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=mesh
	group.use_custom_data=true
	group.use_colors=true
	group.instance_count=poses.size()
	for i in poses.size():
		group.set_instance_transform(i,poses[i])
		group.set_instance_color(i,Color.WHITE)
		var number:=3-i if i<4 else i
		group.set_instance_custom_data(i,Color(fposmod((i+1)*.618034,1.),float(number),float(mesh==GATE or mesh==BEACON),float(mesh==HALL)))
	var draw:=MultiMeshInstance3D.new()
	draw.name=mesh.resource_name
	draw.multimesh=group
	draw.material_override=finish
	add_child(draw)
	# Keep the rotating fans and instance-selected bay numbers on the live material.
	if mesh.has_meta("caster"):preload("res://scripts/rail_civil.gd").shadow(draw,mesh,poses)
