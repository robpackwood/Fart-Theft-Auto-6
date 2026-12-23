extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/carriages/"
# Local clearance limits. The ceiling assembly includes both aisle stripes.
const LIMITS:={
	"Cab":AABB(Vector3(-1.49,-.65,-.31),Vector3(2.98,3.31,.97)),
	"Leaf":AABB(Vector3(-.06,.0,-.417),Vector3(.12,2.,.834)),
	"Bench":AABB(Vector3(.64,.0,-1.98),Vector3(.67,2.18,3.96)),
	"Ceiling":AABB(Vector3(-1.18,.01,-5.18),Vector3(2.36,2.19,10.36)),
	"Bogie":AABB(Vector3(-1.22,-.974,-1.08),Vector3(2.44,.69,2.16)),
	"Cooler":AABB(Vector3(-.76,2.60,-1.37),Vector3(1.52,.29,2.74)),
	"Bay":AABB(Vector3(1.19,-.013,-1.89),Vector3(.32,1.94,3.78)),
	"Gangway":AABB(Vector3(-1.51,-.11,-.38),Vector3(3.02,2.52,.76))
}

func valid(mesh:ArrayMesh,key:String)->bool:
	if not mesh:return false
	var arrays:=mesh.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var counts:PackedInt32Array=mesh.get_meta("indices")
	if counts[0]>30000 or counts[1]>10500 or counts[2]>1500:return false
	var treads:={}
	var lenses:={}
	var window:={}
	for i in pos.size():
		var p:=pos[i]
		match key:
			"Bogie":
				if absf(absf(p.x)-.726)<.081 and absf(p.y+.955)<.0001:
					treads[Vector2(signf(p.x),signf(p.z))]=true
			"Cab":
				if uv[i].x==26.:lenses[signf(p.x)]=true
				if uv[i].x==25.:window[signf(p.x)]=true
				if p.z>.317 and absf(p.x)<1.04 and absf(p.y-2.224)<.12:return false
			"Leaf":
				if absf(p.z)<.27 and absf(p.y-1.316)<.413:return false
			"Gangway":
				if absf(p.x)<.583 and p.y>.05 and p.y<2.04:return false
	if key=="Cab":return lenses.size()==2 and window.size()==2
	if key=="Bogie":return treads.size()==4
	return true

func _initialize()->void:
	var kit:=Resource.new()
	for key:String in LIMITS:
		var mesh:=Kit.part(DIR,key,LIMITS[key],0,Vector2(.005,.021),33.)
		if not valid(mesh,key) or not Kit.caster(DIR,key,mesh):
			push_error("Invalid "+key+" bounds, fittings or shadow")
			quit(1)
			return
		kit.set_meta(key,mesh)
	var result:=ResourceSaver.save(kit,"res://assets/detail/carriages.res",ResourceSaver.FLAG_COMPRESS)
	if result==OK:print("PASS eight Metro assemblies, running surfaces, lamps and doorway clearances")
	quit(result)
