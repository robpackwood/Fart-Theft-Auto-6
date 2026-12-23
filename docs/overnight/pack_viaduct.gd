extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/viaduct/"
const LIMITS:={
	"Windward":AABB(Vector3(-2.27,-.031,-.413),Vector3(2.599,6.818,.826)),
	"Crosstown":AABB(Vector3(-2.27,-.031,-.413),Vector3(2.599,13.19,.826)),
	"Crosshead":AABB(Vector3(-5.26,-.49,-.415),Vector3(10.52,.516,.83)),
	"Cantilever":AABB(Vector3(-3.76,-.49,-.415),Vector3(7.52,.516,.83)),
	"Deck":AABB(Vector3(-2.081,-2.392,-11.564),Vector3(4.162,1.481,23.128)),
	"Ties":AABB(Vector3(-1.222,-1.251,-11.31),Vector3(2.444,.23,22.62))
}

func _initialize()->void:
	var library:=Resource.new()
	for key:String in LIMITS:
		var error:=Vector2(.009,.046) if key!="Ties" else Vector2(.005,.021)
		var mesh:=Kit.part(DIR,key,LIMITS[key],0,error)
		var budget:=51000 if key=="Ties" else 36000
		if not mesh or mesh.get_meta("indices")[2]>1400 or mesh.get_meta("indices")[0]>budget:
			push_error("Railway limits failed for "+key)
			quit(1)
			return
		if key!="Ties" and not Kit.caster(DIR,key,mesh):
			push_error("Missing shadow mesh "+key)
			quit(1)
			return
		library.set_meta(key,mesh)
	var code:=ResourceSaver.save(library,"res://assets/detail/viaduct.res",ResourceSaver.FLAG_COMPRESS)
	if code==OK:print("PASS railway")
	quit(code)
