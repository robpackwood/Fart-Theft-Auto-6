extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/concourse/"
const LIMITS:={
	"WindwardLift":AABB(Vector3(-.954,-.01,-1.6),Vector3(1.902,12.541,3.20)),
	"CrosstownLift":AABB(Vector3(-.954,-.01,-1.6),Vector3(1.902,18.913,3.20)),
	"Platform":AABB(Vector3(1.581,-1.642,-16.72),Vector3(2.97,1.667,33.44)),
	"WeatherRoof":AABB(Vector3(1.709,2.891,-16.78),Vector3(2.842,.451,33.56)),
	"CanopyPost":AABB(Vector3(1.83,-.01,-.12),Vector3(2.536,2.978,.24)),
	"Guard":AABB(Vector3(-.065,-.02,-.504),Vector3(.13,1.161,1.008)),
	"Seats":AABB(Vector3(3.776,-.01,-1.272),Vector3(.561,1.005,2.544)),
	"StationBoard":AABB(Vector3(-.978,-.245,-.09),Vector3(1.956,.86,.18))
}

func _initialize()->void:
	var library:=Resource.new()
	for key:String in LIMITS:
		var bias:=Vector2(.009,.044) if key!="Guard" else Vector2(.004,.028)
		var mesh:=Kit.part(DIR,key,LIMITS[key],0,bias)
		if not mesh or mesh.get_meta("indices")[2]>1400 or mesh.get_meta("indices")[0]>36000:
			push_error("Invalid station assembly "+key)
			quit(1)
			return
		if key in ["WindwardLift","CrosstownLift","Platform","WeatherRoof"] and not Kit.caster(DIR,key,mesh):
			push_error("Missing shadow mesh "+key)
			quit(1)
			return
		library.set_meta(key,mesh)
	var code:=ResourceSaver.save(library,"res://assets/detail/concourse.res",ResourceSaver.FLAG_COMPRESS)
	if code==OK:print("PASS stations")
	quit(code)
