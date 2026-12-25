extends "res://docs/portraits/compile.gd"

# Only the unused second channel on hair may change. Verify all four
# assets before writing any of the close or distant meshes.
const FIT:="res://.build-tools/graphics/fibre_light/"
const GROUPS:=["finger","singer","finger_groom","singer_groom"]

func matches(actor:String)->bool:
	var saved:ArrayMesh=load(OUT+actor+".res")
	var old:=saved.surface_get_arrays(0)
	var positions:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
	var regions:PackedVector2Array=old[Mesh.ARRAY_TEX_UV2]
	var vertices:=FileAccess.get_file_as_bytes(FIT+actor+".vertices").to_float32_array()
	if vertices.size()!=positions.size()*10:return false
	if FileAccess.get_file_as_bytes(FIT+actor+".elements").to_int32_array()!=old[Mesh.ARRAY_INDEX]:return false
	var channels:Array[PackedFloat32Array]=[]
	for k in (3 if actor.ends_with("_groom") else 4):
		var pose:=FileAccess.get_file_as_bytes(FIT+actor+".channel"+str(k)).to_float32_array()
		if pose.size()!=positions.size()*4:return false
		channels.append(pose)
	var count:=0
	for i in positions.size():
		var point:=Vector3(vertices[i*10],vertices[i*10+1],vertices[i*10+2])
		if not point.is_finite() or regions[i].x!=vertices[i*10+8]:return false
		if positions[i]!=point:return false
		var hair:=regions[i].x in [3.,8.,9.]
		if hair:
			count+=1
			var value:=channels[1][i*4+3]
			if not is_finite(value) or value<.07 or value>1.:return false
		for k in channels.size():
			if k==1 and hair:continue
			var before:PackedFloat32Array=old[Mesh.ARRAY_CUSTOM0+k]
			for lane in 4:
				if before[4*i+lane]!=channels[k][4*i+lane]:return false
	return count>19000

func _initialize()->void:
	var cast:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json")).cast
	for actor:String in GROUPS:
		if not matches(actor):
			push_error("Head or motion mismatch on "+actor)
			quit(1)
			return
	for actor:String in GROUPS:
		build(actor,cast.lead if actor.begins_with("finger") else cast.singer,not actor.ends_with("_groom"),FIT)
	print("PASS fibre transfer")
	quit()
