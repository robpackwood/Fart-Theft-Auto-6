extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/entrances/"
const LEAF:=AABB(Vector3(-.02,0,-.19),Vector3(1.645,1.977,.387))
const LIMITS:={
	"Leaf":LEAF, "Flat":LEAF, "Porch":LEAF,
	"Veranda":AABB(Vector3(-.971,-.011,-.03),Vector3(1.942,2.406,.62)),
	"Jamb":AABB(Vector3(-.93,-.009,-.015),Vector3(1.86,2.218,.604))
}

func fittings(mesh:ArrayMesh,key:String)->bool:
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var seen:={}
	var panes:={}
	var home:=key in ["Flat","Porch"]
	for i in indices:
		var tag:=int(tags[i].x)
		var p:=vertices[i]
		seen[tag]=true
		if tag==4 and (absf(p.x-1.34)>.031 or absf(p.z-.164)>.031 or absf(p.y-1.02)>.17):return false
		if tag==5:
			if home:
				if absf(absf(p.x-.81)-.27)>.246 or absf(p.y-1.484)>.354:return false
			elif absf(absf(p.x-.81)-.355)>.344 or absf(p.y-1.31)>.59:return false
			panes[Vector2i(signf(p.x-.81),signf(p.z))]=true
	if home:return seen.size()==5 and seen.has_all([0,2,5,7,8]) and panes.size()==4
	if key=="Veranda":return seen.size()==5 and seen.has_all([1,2,3,7,8])
	if key=="Leaf":
		return seen.size()==5 and seen.has_all([0,1,2,4,5]) and panes.size()==4
	return seen.size()==6 and seen.has_all([0,1,2,3,7,8])

func _initialize()->void:
	var kit:=Resource.new()
	for key:String in LIMITS:
		var mesh:=Kit.part(DIR,key,LIMITS[key],0,Vector2(.004,.023))
		if not mesh or not fittings(mesh,key):
			push_error("Misplaced door fittings on "+key)
			quit(1)
			return
		var levels:PackedInt32Array=mesh.get_meta("indices")
		if levels[0]>34500 or levels[1]>3700 or levels[2]>432 or (key in ["Leaf","Porch"] and not Kit.caster(DIR,key,mesh)):
			push_error("Excess geometry or missing shadow on "+key)
			quit(1)
			return
		kit.set_meta(key,mesh)
	var result:=ResourceSaver.save(kit,"res://assets/detail/entrances.res",ResourceSaver.FLAG_COMPRESS)
	if result==OK:print("PASS three leaves, two frames, three levels and simplified shadows")
	quit(result)
