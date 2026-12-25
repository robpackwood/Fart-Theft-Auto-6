extends SceneTree

const DIR:="res://.build-tools/overnight/palms/"
const Botany:=preload("res://docs/overnight/botany.gd")
const BOUNDS:=AABB(Vector3(-3.6,-.01,-3.6),Vector3(7.2,8.22,7.2))

func _initialize()->void:
	for key:String in ["sabal","phoenix"]:
		var near:=Botany.mesh(DIR+key,BOUNDS,[4,3,2,1],[.008,.018,.055])
		var far:=Botany.mesh(DIR+key,BOUNDS,[1,0],[.205])
		if not near or not far:
			push_error("Invalid "+key+" geometry")
			quit(1)
			return
		near.resource_name=key.capitalize()+" palm"
		far.resource_name=key.capitalize()+" grove"
		near.set_meta("grove",far)
		if ResourceSaver.save(near,"res://assets/detail/"+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	print("PASS grove")
	quit()
