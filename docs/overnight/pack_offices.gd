extends SceneTree

const SOURCE:="res://.build-tools/overnight/offices/"
const TARGET:="res://assets/detail/offices.res"
const Parts:=preload("res://docs/overnight/roof_parts.gd")
const SITES:={"Quay":4,"Terminal":2,"Arcade":3,"Exchange":3,"Marine":2,"Plaza":4}

func _initialize()->void:
	var result:=Resource.new()
	for site in SITES:
		for suffix in ["Roof","Bay"]:
			var key:String=site+suffix
			var half_pitch:=5.76/(2.*float(SITES[site]))
			var bay:=AABB(Vector3(-half_pitch,-.671,-.02),Vector3(2.*half_pitch,1.342,.28))
			var cap:=AABB(Vector3(-3.499,-6.811,-3.499),Vector3(6.998,8.356,6.998))
			var piece:=Parts.part(SOURCE,key,cap,2) if suffix=="Roof" else Parts.part(SOURCE,key,bay)
			if not piece:
				push_error("Invalid high-rise part "+key)
				quit(1)
				return
			result.set_meta(key,piece)
	var lens:=Parts.part(SOURCE,"Marker",AABB(Vector3(-.111,-.08,-.111),Vector3(.222,.16,.222)))
	if not lens:
		push_error("Invalid roof beacon")
		quit(1)
		return
	result.set_meta("Marker",lens)
	var status:=ResourceSaver.save(result,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS offices")
	quit(status)
