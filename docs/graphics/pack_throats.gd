extends "res://docs/portraits/compile.gd"

const PATCHES := "res://.build-tools/graphics/throats/"

func _initialize()->void:
	var cast:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json")).cast
	var names:=cast.keys()+["finger"]
	for actor:String in names:
		# Refuse a stale source bundle before modifying any game assets.
		# Check the bind coordinates above the repair, including the
		# hair, the eyelids and the teeth, against the installed models.
		var original:ArrayMesh=load(OUT+actor+".res")
		var data:=original.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var values:=FileAccess.get_file_as_bytes(PATCHES+actor+".vertices").to_float32_array()
		var indices:=FileAccess.get_file_as_bytes(PATCHES+actor+".elements").to_int32_array()
		if values.size()!=points.size()*10 or indices!=data[Mesh.ARRAY_INDEX]:
			push_error("Topology differs on "+actor)
			quit(1)
			return
		for i in points.size():
			var v:=Vector3(values[10*i],values[10*i+1],values[10*i+2])
			if not v.is_finite() or (points[i].y>.051 and not points[i].is_equal_approx(v)):
				push_error("Stale mesh for "+actor)
				quit(1)
				return
		for component in ["channel0","channel1","channel2","channel3","projection"]:
			if component=="projection" and actor not in ["finger","singer"]:continue
			if FileAccess.get_file_as_bytes(PATCHES+actor+"."+component).size()!=points.size()*16:
				push_error("Missing "+component+" on "+actor)
				quit(1)
				return
	for actor:String in names:
		var preset:Dictionary=cast.lead if actor=="finger" else cast[actor]
		build(actor,preset,true,PATCHES)
	print("PASS Neck surfaces ",names.size())
	quit()
