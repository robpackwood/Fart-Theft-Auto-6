extends SceneTree

# The island already draws one batch per sector for each visibility range.
# Keep those same two meshes and add intermediate index buffers, not nodes.
const DIR:="res://.build-tools/overnight/palms/"
const Botany:=preload("res://docs/overnight/botany.gd")
const BOUNDS:=AABB(Vector3(-3.6,-.01,-3.6),Vector3(7.2,7.31,7.2))

func _initialize()->void:
	var near:=Botany.mesh(DIR+"palm",BOUNDS,[4,3,2,1],[.008,.018,.055])
	var far:=Botany.mesh(DIR+"palm",BOUNDS,[1,0],[.205])
	if not near or not far:
		push_error("Invalid palm geometry")
		quit(1)
		return
	near.resource_name="Coconut palm"
	far.resource_name="Coconut palm grove"
	near.set_meta("grove",far)
	var status:=ResourceSaver.save(near,"res://assets/detail/coconut.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS palms")
	quit(status)
