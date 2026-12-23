extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/cabinets/"
const CASES:=["Arcade","Paris","Coast","Foundry","Exchange","Sliders","Burritos"]

func _initialize()->void:
	var collection:=Resource.new()
	for key:String in CASES:
		var zone:=AABB(Vector3(-.812,.118,-.033),Vector3(1.624,1.814,.503))
		var shape:=Kit.part(DIR,key,zone,0,Vector2(.008,.031))
		if not shape or shape.get_meta("indices")[2]>540 or shape.get_meta("indices")[0]>15000:
			push_error("Invalid cabinet "+key)
			quit(1)
			return
		collection.set_meta(key,shape)
	var status:=ResourceSaver.save(collection,"res://assets/detail/cabinets.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS ",CASES.size()," cabinets")
	quit(status)
