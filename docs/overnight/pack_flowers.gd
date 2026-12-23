extends SceneTree

const Botany:=preload("res://docs/overnight/botany.gd")
const DIR:="res://.build-tools/overnight/flowers/"
const TARGET:="res://assets/detail/gardens.res"
const NAMES:=["Scarlet rosettes","Golden rosettes","Rose rosettes","Duck Marigold","Bureaucratic Lavender","Appeal Poppy"]

func _initialize()->void:
	var garden:=Resource.new()
	var plants:Array[ArrayMesh]=[]
	for k in 6:
		var bounds:=AABB(Vector3(-.78,-.03,-.78),Vector3(1.56,.71,1.56))
		if k>=3:bounds=AABB(Vector3(-.11,-.03,-.11),Vector3(.22,.42,.22))
		var mesh:=Botany.mesh(DIR+"flower%d-"%k,bounds,[3,2,1,0],[.005,.012,.026])
		if not mesh:
			push_error("Invalid plant "+NAMES[k])
			quit(1)
			return
		mesh.resource_name=NAMES[k]
		plants.append(mesh)
	garden.set_meta("plants",plants)
	var status:=ResourceSaver.save(garden,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS gardens")
	quit(status)
