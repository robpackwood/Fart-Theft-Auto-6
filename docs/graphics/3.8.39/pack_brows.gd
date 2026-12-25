extends "res://docs/portraits/compile.gd"

# A refit reuses all 789 strips, their indices and UVs. Reject a stale
# artist export that would undo other work on the same head.
const FIT := "res://.build-tools/graphics/brows/"

func matches(actor:String)->bool:
	var saved:ArrayMesh=load(OUT+actor+".res")
	var old:=saved.surface_get_arrays(0)
	var positions:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
	var regions:PackedVector2Array=old[Mesh.ARRAY_TEX_UV2]
	var vertices:=FileAccess.get_file_as_bytes(FIT+actor+".vertices").to_float32_array()
	var base:=before_part(actor,old)
	if vertices.size()!=base*10:return false
	var indices:=FileAccess.get_file_as_bytes(FIT+actor+".elements").to_int32_array()
	if indices!=old[Mesh.ARRAY_INDEX].slice(0,indices.size()):return false
	if base==positions.size() and indices.size()!=old[Mesh.ARRAY_INDEX].size():return false
	var channels:Array[PackedFloat32Array]=[]
	for k in 4:
		var pose:=FileAccess.get_file_as_bytes(FIT+actor+".channel"+str(k)).to_float32_array()
		if pose.size()!=base*4:return false
		channels.append(pose)
	var count:=0
	for i in base:
		var point:=Vector3(vertices[i*10],vertices[i*10+1],vertices[i*10+2])
		if not point.is_finite() or regions[i].x!=vertices[i*10+8]:return false
		if regions[i].x==2.:
			count+=1
			if point.y<.115 or point.y>.141 or absf(point.x)>.059:return false
			continue
		if positions[i]!=point:return false
		for k in 4:
			# A later light pass can populate the blank hair-only slot.
			# Rebuild it after a new brow fit.
			if k==1 and regions[i].x==3.:continue
			var before:PackedFloat32Array=old[Mesh.ARRAY_CUSTOM0+k]
			for lane in 4:
				if before[4*i+lane]!=channels[k][4*i+lane]:return false
	return count==789*8

func _initialize()->void:
	var cast:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json")).cast
	for actor:String in ["finger","singer"]:
		if not matches(actor):
			push_error("Head or motion mismatch on "+actor)
			quit(1)
			return
	for actor:String in ["finger","singer"]:
		build(actor,cast.lead if actor=="finger" else cast.singer,true,FIT)
	print("PASS brow import")
	quit()
