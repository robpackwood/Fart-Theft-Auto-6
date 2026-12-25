extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/crossings/"
const LIMITS:={
	"Rail":AABB(Vector3(-1.52,-.82,-.26),Vector3(2.881,1.91,.52)),
	"Cutwater":AABB(Vector3(-.882,-3.25,-1.06),Vector3(1.764,4.4,2.12)),
	"Lantern":AABB(Vector3(-.33,1.08,-.33),Vector3(.66,3.47,.66)),
	"Tower":AABB(Vector3(-.53,1.07,-.53),Vector3(1.06,10.88,1.06)),
	"Lintel":AABB(Vector3(-6.16,7.45,-.38),Vector3(12.32,3.3,.76)),
	"Suspension":AABB(Vector3(-16.24,.09,-.237),Vector3(32.48,10.39,.474)),
	"Arch":AABB(Vector3(-14.77,.026,-.273),Vector3(29.54,5.233,.546)),
	"Soffit":AABB(Vector3(-2.72,-.92,-2.95),Vector3(5.44,.32,5.90))
}

func verify(mesh:ArrayMesh,key:String)->bool:
	if not mesh:return false
	var counts:PackedInt32Array=mesh.get_meta("indices")
	if counts[0]>47000 or counts[1]>16600 or counts[2]>1650:return false
	if key=="Rail" and counts[0]>8400:return false
	var data:=mesh.surface_get_arrays(0)
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var light:=false
	for i in points.size():
		var p:=points[i]
		if uv[i].x==3.:light=true
		# Allow for the wider tide courses below the roadway.
		if key=="Cutwater" and p.y>.0 and maxf(absf(p.x),absf(p.z))>.56:return false
		if key=="Soffit" and p.y>-.595:return false
	return light==(key in ["Lantern","Tower","Lintel","Arch","Suspension","Rail"])

func _initialize()->void:
	var library:=Resource.new()
	for key:String in LIMITS:
		var error:=Vector2(.006,.028)
		if key in ["Arch","Suspension","Lintel"]:error=Vector2(.008,.043)
		# bridge_panels.py tags scrollwork and paired hangers in UV2.
		# Keep the original shadow source for all three assemblies.
		var folder:="res://.build-tools/overnight/inserts/" if key in ["Rail","Arch","Suspension"] else DIR
		var mesh:=Kit.part(folder,key,LIMITS[key],0,error)
		if not verify(mesh,key) or not Kit.caster(DIR,key,mesh):
			push_error("Bridge geometry, light, budget or clearance failed for "+key)
			quit(1)
			return
		if key in ["Arch","Suspension"]:
			var ends:=FileAccess.get_file_as_bytes(folder+key+".seats").to_vector2_array()
			if ends.size()!=(13 if key=="Arch" else 15):
				push_error("Incorrect cable count")
				quit(1)
				return
			mesh.set_meta("seats",ends)
		library.set_meta(key,mesh)
	var error:=ResourceSaver.save(library,"res://assets/detail/crossings.res",ResourceSaver.FLAG_COMPRESS)
	if error==OK:print("PASS three levels, guide lights, lane clearance and bridge shadows")
	quit(error)
