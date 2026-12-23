extends RefCounted

# All fittings for a given address use the same datum as the existing glass.
# The roof is authored about the centre of the parapet, the centre of each
# bay is at the surface of the underlying wall. Dimensions are in metres.
const EQUIPMENT:=preload("res://assets/detail/mechanical.res")
const PARTS:=preload("res://assets/detail/offices.res")
const FINISH:=preload("res://scripts/surface_library.gd")
const NAMES:={
	Vector2i(2,-4):"Quay", Vector2i(2,0):"Terminal", Vector2i(3,-5):"Arcade",
	Vector2i(3,-1):"Exchange", Vector2i(4,-2):"Marine", Vector2i(4,0):"Plaza"
}
var surface:=ShaderMaterial.new()

func _init()->void:
	surface.shader=preload("res://scripts/office_shell.gdshader")
	FINISH.metal(surface)
	FINISH.stone(surface)
	surface.set_shader_parameter("limestone",preload("res://assets/detail/limestone.res"))
	FINISH.membrane(surface)

func mount(lot:Node3D,tile:Vector2i,base:float,levels:int,bays:int,beacon:ShaderMaterial)->void:
	var site:String=NAMES[tile]
	var height:=levels*1.34
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=PARTS.get_meta(site+"Bay")
	batch.instance_count=bays*levels*4
	var pitch:=5.76/bays
	var index:=0
	for side in 4:
		var orientation:=Basis(Vector3.UP,side*PI*.5)
		for level in levels:
			for bay in bays:
				var center:=Vector3(pitch*(bay+.5-bays*.5),base+1.01+1.34*level,3.075)
				batch.set_instance_transform(index,Transform3D(orientation,orientation*center))
				index+=1
	var fittings:=MultiMeshInstance3D.new()
	fittings.name="OfficeBays"
	fittings.multimesh=batch
	fittings.material_override=surface
	fittings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(fittings)
	var metalwork:=MeshInstance3D.new()
	metalwork.name="OfficeCrown"
	metalwork.mesh=PARTS.get_meta(site+"Roof")
	metalwork.position.y=base+height+.4
	metalwork.material_override=surface
	lot.add_child(metalwork)
	# Keep the individual lens and original supply circuit through blackouts.
	var lamp:=MeshInstance3D.new()
	lamp.name="ObstructionLight"
	lamp.mesh=PARTS.get_meta("Marker")
	lamp.position.y=metalwork.position.y+1.62
	lamp.material_override=beacon
	lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(lamp)

func equipment(parent:Node3D,kind:String,at:Vector3)->MeshInstance3D:
	var unit:=MeshInstance3D.new()
	unit.name=kind
	unit.mesh=EQUIPMENT.get_meta(kind)
	unit.position=at
	unit.material_override=surface
	# The skylights form the whole roof silhouette at every distance.
	if kind!="NorthLights":
		unit.visibility_range_end=120. if kind=="Chillers" else 144.
		unit.visibility_range_end_margin=3.
	parent.add_child(unit)
	return unit
