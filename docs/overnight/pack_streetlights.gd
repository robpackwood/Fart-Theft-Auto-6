extends SceneTree
const KIT:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/streetlights/"
const LIMITS:={
	"Downtown":AABB(Vector3(-.21,.14,-.16),Vector3(.42,3.23,1.29)),
	"Glass":AABB(Vector3(-.17,-.03,-.23),Vector3(.34,.06,.46)),
	"Highway":AABB(Vector3(-.25,-.07,-.16),Vector3(.5,5.57,2.66))
}

func _initialize()->void:
	var catalog:=Resource.new()
	for key in LIMITS:
		var part:=KIT.part(DIR,key,LIMITS[key])
		if not part:
			push_error("Streetlight outside fixture limits "+key)
			quit(1)
			return
		var lit:=0
		var shell:=0
		for pair:Vector2 in part.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
			if pair.x==4.:lit+=1
			else:shell+=1
		if (lit==0)!=(key=="Downtown") or (shell==0)!=(key=="Glass"):
			push_error("Lamp glass on wrong circuit")
			quit(1)
			return
		catalog.set_meta(key,part)
	var status:=ResourceSaver.save(catalog,"res://assets/detail/streetlights.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS street lighting")
	quit(status)
