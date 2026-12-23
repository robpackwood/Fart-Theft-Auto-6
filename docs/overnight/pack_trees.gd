extends SceneTree

const Botany:=preload("res://docs/overnight/botany.gd")
const DIR:="res://.build-tools/overnight/trees/"
const TARGET:="res://assets/detail/broadleaf.res"
const BOUNDS:=AABB(Vector3(-2.6,-.62,-2.6),Vector3(5.2,6.,5.2))
const NAMES:=["Laurel","Pachira","Jacaranda","Garden pachira","Laurel border","Fern border"]

func build()->int:
	var trees:=Resource.new()
	var crowns:Array[ArrayMesh]=[]
	var trunks:Array[ArrayMesh]=[]
	for kind in NAMES.size():
		# A single laurel blade already uses the same fold at both near levels.
		var levels:Array[int]=[3,2,1,0]
		var errors:Array[float]=[.008,.022,.064]
		if kind==0 or kind==4:
			levels.remove_at(1)
			errors.remove_at(0)
		var crown:=Botany.mesh(DIR+"crown%d-"%kind,BOUNDS,levels,errors)
		if not crown:return ERR_INVALID_DATA
		crown.resource_name=NAMES[kind]+" leaves"
		crowns.append(crown)
		if kind>=4:continue
		var trunk:=Botany.mesh(DIR+"trunk%d-"%kind,BOUNDS,[3,2,1,0],[.008,.022,.064])
		if not trunk or trunk.get_aabb().position.y>=0.:return ERR_INVALID_DATA
		trunk.resource_name=NAMES[kind]+" bark"
		trunks.append(trunk)
	trees.set_meta("crowns",crowns)
	trees.set_meta("trunks",trunks)
	var status:=ResourceSaver.save(trees,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status!=OK:return status
	var result:=ResourceLoader.load(TARGET,"",ResourceLoader.CACHE_MODE_IGNORE)
	if result==null or result.get_meta("crowns").size()!=6 or result.get_meta("trunks").size()!=4:
		return ERR_FILE_CORRUPT
	return OK

func _initialize()->void:
	var status:=build()
	if status==OK:print("PASS broadleaf meshes")
	else:push_error(error_string(status))
	quit(status)
