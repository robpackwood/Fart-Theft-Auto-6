extends SceneTree

const Botany:=preload("res://docs/overnight/botany.gd")
const DIR:="res://.build-tools/overnight/borders/"
const TARGET:="res://assets/detail/borders.res"
const NAMES:=["Century plant","Bird of paradise","Coral hibiscus"]

func _initialize()->void:
	var garden:=Resource.new()
	var plants:Array[ArrayMesh]=[]
	for k in 3:
		var bounds:=AABB(Vector3(-.78,-.03,-.78),Vector3(1.56,1.10,1.56))
		var mesh:=Botany.mesh(DIR+"bed%d-"%k,bounds,[3,2,1,0],[.005,.012,.026])
		if not mesh:
			push_error("Invalid plant "+NAMES[k])
			quit(1)
			return
		mesh.resource_name=NAMES[k]
		plants.append(mesh)
	garden.set_meta("plants",plants)
	var status:=ResourceSaver.save(garden,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS borders")
	quit(status)
