extends "res://docs/portraits/compile.gd"

# Check the shared head and strand topology before appending a marked
# side part. Only the lighting channel on existing hairs may change.
const FIT:="res://.build-tools/graphics/fibre_light/"
const GROUPS:=["finger","singer","finger_groom","singer_groom"]

func matches(actor:String)->bool:
	var saved:ArrayMesh=load(OUT+actor+".res")
	var old:=saved.surface_get_arrays(0)
	var positions:PackedVector3Array=old[Mesh.ARRAY_VERTEX]
	var regions:PackedVector2Array=old[Mesh.ARRAY_TEX_UV2]
	var vertices:=FileAccess.get_file_as_bytes(FIT+actor+".vertices").to_float32_array()
	var base:=before_part(actor,old)
	var extra:=14400 if actor=="finger" else (34560 if actor=="finger_groom" else 0)
	var total:=base+extra
	if vertices.size()!=total*10:return false
	var prior:PackedInt32Array=old[Mesh.ARRAY_INDEX]
	var indices:=FileAccess.get_file_as_bytes(FIT+actor+".elements").to_int32_array()
	var added:=22080 if actor=="finger" else (33120 if actor=="finger_groom" else 0)
	var stop:=indices.size()-added*3
	if stop<=0 or indices.slice(0,stop)!=prior.slice(0,stop):return false
	if base==positions.size() and prior.size()!=stop:return false
	for i in range(stop,indices.size()):
		if indices[i]<base or indices[i]>=total:return false
	var channels:Array[PackedFloat32Array]=[]
	for k in (3 if actor.ends_with("_groom") else 4):
		var pose:=FileAccess.get_file_as_bytes(FIT+actor+".channel"+str(k)).to_float32_array()
		if pose.size()!=total*4:return false
		channels.append(pose)
	var count:=0
	for i in total:
		var point:=Vector3(vertices[i*10],vertices[i*10+1],vertices[i*10+2])
		if not point.is_finite():return false
		if i>=base:
			if vertices[i*10+8]!=(3. if actor=="finger" else 9.):return false
			if channels[0][4*i+3]!=.9375 or point.y<.112 or point.y>.252:return false
			if not channels[1][4*i+3]>.08:return false
			continue
		if regions[i].x!=vertices[i*10+8]:return false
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
