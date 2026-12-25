extends RefCounted

const ObjectValues:=preload("res://scripts/object_values.gd")
const CHILL:=preload("res://assets/detail/ColdChain.res")
const PARCELS:=preload("res://assets/detail/RushParcels.res")
const CATERING:=preload("res://assets/detail/StoreRun.res")

static func dispatch(traffic:Array[Node3D])->void:
	# Fit the existing route fleet after registration, before the first
	# suspension sample. Private, player and mission vehicles keep clear beds.
	var finishes:={}
	var pickups:=0
	var vans:=0
	for truck in traffic:
		var shipment:ArrayMesh
		match int(truck.get_meta("series")):
			9:
				shipment=CHILL if pickups%2==0 else PARCELS
				pickups+=1
			6:
				vans+=1
				if vans%2==0:continue
				shipment=CATERING
			_:continue
		var inside:=shipment==CATERING
		if not finishes.has(inside):
			var cloth:=ShaderMaterial.new()
			cloth.shader=preload("res://scripts/consignment.gdshader")
			preload("res://scripts/surface_library.gd").cloth(cloth)
			cloth.set_shader_parameter("pressed",preload("res://assets/materials/pressed.res"))
			cloth.set_shader_parameter("inside",inside)
			finishes[inside]=cloth
		var cargo:=MeshInstance3D.new()
		cargo.name="Consignment"
		cargo.mesh=shipment
		cargo.material_override=finishes[inside]
		cargo.set_meta("deformable",true)
		cargo.visibility_range_end=58. if inside else 178.
		cargo.visibility_range_end_margin=3.
		truck.add_child(cargo)
		ObjectValues.write(cargo,&"chassis_ratio",truck.get_meta("length_ratio"))
		if not inside:truck.get_meta("road_finish").pieces.append(cargo)
