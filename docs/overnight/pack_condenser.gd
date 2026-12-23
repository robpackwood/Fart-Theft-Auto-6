extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/cabinets/"

func valid(unit:ArrayMesh)->bool:
	if not unit:return false
	var shape:=unit.surface_get_arrays(0)
	var positions:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
	var paint:PackedVector2Array=shape[Mesh.ARRAY_TEX_UV]
	var fan:=0
	for i in positions.size():
		if paint[i].x<7.5:continue
		var p:=positions[i]
		if Vector2(p.x+.131,p.y).length()>.225 or p.z>.244 or p.z<.19:return false
		fan+=1
	return fan>=120 and unit.get_meta("indices")[2]<=540

func _initialize()->void:
	var zone:=AABB(Vector3(-.484,-1.311,-.218),Vector3(.968,1.625,.488))
	var unit:=Kit.part(DIR,"Service",zone,0,Vector2(.006,.023))
	if not valid(unit):
		push_error("Invalid condenser, check clearance and blade radius")
		quit(1)
		return
	var status:=ResourceSaver.save(unit,"res://assets/detail/condenser.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS condenser")
	quit(status)
