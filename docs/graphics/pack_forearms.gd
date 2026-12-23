extends SceneTree

# Seated sleeves use two rows of garment coordinates and one row of
# bind length. Preserve the order of the last forty vertices for the
# seam with the rigged hands.
const DATA := "res://.build-tools/graphics/forearms/"
const TARGET := "res://assets/detail/forearms.res"
const STRIDE := 11

func read_arm(name:String)->Array:
	var data:=FileAccess.get_file_as_bytes(DATA+name+".mesh").to_float32_array()
	var indices:=FileAccess.get_file_as_bytes(DATA+name+".index").to_int32_array()
	if data.size()%STRIDE or indices.is_empty() or indices.size()%3:return []
	var p:=PackedVector3Array()
	var n:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var gt:=PackedVector2Array()
	var color:=PackedColorArray()
	for at in range(0,data.size(),STRIDE):
		var pos:=Vector3(data[at],data[at+1],data[at+2])
		var axis:=Vector3(data[at+3],data[at+4],data[at+5])
		var tag:=int(data[at+6])
		var length:=data[at+7]
		if not pos.is_finite() or not axis.is_normalized() or tag not in [13,16,17,18] or length>.51:return []
		p.append(pos)
		n.append(axis)
		uv.append(Vector2(tag,length))
		gt.append(Vector2(data[at+8],data[at+9]))
		color.append(Color(1.,1.,1.,clampf(data[at+10]*.8,.05,1.)))
	for k in indices:
		if k<0 or k>=p.size():return []
	for k in range(1,41):
		if uv[-k].x!=13. or not is_equal_approx(uv[-k].y,.505):return []
	print(name," ",p.size()," vertices and ",indices.size()/3," triangles")
	return [p,n,uv,gt,color,indices]

func _initialize()->void:
	var library:=Resource.new()
	for style in ["finger","singer","jacket"]:
		for side in ["_left","_right"]:
			var name:String=style+side
			var data:=read_arm(name)
			if data.is_empty():
				push_error(name+" invalid arm topology")
				quit(1)
				return
			library.set_meta(name,data)
	var status:=ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS forearms")
	quit(status)
