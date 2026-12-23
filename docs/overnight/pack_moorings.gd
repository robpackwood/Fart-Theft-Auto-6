extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/boatyard/"
const PARTS:={
	"Beacon":AABB(Vector3(-.2,.012,-.2),Vector3(.4,1.529,.4)),
	"Walk":AABB(Vector3(-.31,-.08,-1.101),Vector3(.62,1.,2.113)),
	"Fender":AABB(Vector3(.068,-2.96,-.139),Vector3(.31,2.829,.278)),
	"Steps":AABB(Vector3(.039,-2.92,-.33),Vector3(.23,3.171,.66)),
	"Landing":AABB(Vector3(-.961,-1.34,-2.972),Vector3(1.84,3.98,5.944)),
	"Tender":AABB(Vector3(-1.142,-.343,-2.663),Vector3(2.201,1.24,5.326))
}

func good(mesh:ArrayMesh,key:String)->bool:
	if not mesh:return false
	var levels:PackedInt32Array=mesh.get_meta("indices")
	if levels[0]>35000 or levels[1]>8100 or levels[2]>1000:return false
	if key=="Walk" and levels[0]>2500:return false
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var lamps:=0
	var ties:={}
	for i in points.size():
		if uv[i].x==3.:lamps+=1
		if uv[i].x!=9.:continue
		var p:=points[i]
		if key!="Tender" or absf(p.z)<1.34:return false
		if absf(p.z)>2.633:
			var at:=Vector3(-1.121,.683,2.64*signf(p.z))
			if p.distance_to(at)>.016:return false
			ties[signf(p.z)]=true
	if key=="Tender" and ties.size()!=2:return false
	return (lamps>0)==(key=="Beacon")

func _initialize()->void:
	var library:=Resource.new()
	for key:String in PARTS:
		var errors:=Vector2(.008,.034) if key in ["Tender","Landing"] else Vector2(.0066,.029)
		var mesh:=Kit.part(DIR,key,PARTS[key],0,errors,9.)
		if not good(mesh,key) or not Kit.caster(DIR,key,mesh):
			push_error("Mooring fit, knots, lighting or geometry budget failed for "+key)
			quit(1)
			return
		library.set_meta(key,mesh)
	var error:=ResourceSaver.save(library,"res://assets/detail/moorings.res",ResourceSaver.FLAG_COMPRESS)
	if error==OK:print("PASS moorings, bounds, boarding lights, mooring points and shadows")
	quit(error)
