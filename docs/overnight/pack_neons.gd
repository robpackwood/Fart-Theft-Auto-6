extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/advertising/"
const PANELS:=["SPIN308","BEAN279","BEAN434","BEAN510","FLY434","PLAY510","TRADE510","GLASS279","GLASS510"]

func _initialize()->void:
	var signs:=Resource.new()
	for key:String in PANELS:
		var h:=key.right(3).to_int()*.01
		var box:=AABB(Vector3(-.807,-.034,-1.39),Vector3(1.614,h+1.414,1.94))
		var panel:=Kit.part(DIR,key,box,0,Vector2(.011,.042))
		if panel==null or absf(panel.get_aabb().end.y-(h+1.344))>.022:
			push_error("Malformed marquee "+key)
			quit(1)
			return
		signs.set_meta(key,panel)
	var status:=ResourceSaver.save(signs,"res://assets/detail/marquees.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS ",PANELS.size()," neon signs")
	quit(status)
