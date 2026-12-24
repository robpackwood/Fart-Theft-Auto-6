extends "res://docs/portraits/compile.gd"

const NECK := "res://.build-tools/graphics/throats/"
const HAIR := "res://.build-tools/graphics/hairshade/"
const CUTS:=["clerk","sailor","mayor","reporter","coach","baker"]

func _initialize()->void:
	var patches:=HAIR if "hairshade" in OS.get_cmdline_user_args() else NECK
	var cast:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json")).cast
	var names:=cast.keys()+["finger"]
	for actor:String in names:
		# Refuse a stale source bundle before modifying any game assets.
		# Check the bind coordinates above the repair, including the
		# hair, the eyelids and the teeth, against the installed models.
		var original:ArrayMesh=load(OUT+actor+".res")
		var data:=original.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var values:=FileAccess.get_file_as_bytes(patches+actor+".vertices").to_float32_array()
		var indices:=FileAccess.get_file_as_bytes(patches+actor+".elements").to_int32_array()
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
			if FileAccess.get_file_as_bytes(patches+actor+"."+component).size()!=points.size()*16:
				push_error("Missing "+component+" on "+actor)
				quit(1)
				return
		if patches==HAIR:
			# Compare against the pre-hair data so a second bake cannot
			# multiply the first shadow, or change any blend shapes.
			var original_light:=FileAccess.get_file_as_bytes(NECK+actor+".channel0").to_float32_array()
			var result:=FileAccess.get_file_as_bytes(HAIR+actor+".channel0").to_float32_array()
			var contacts:=0
			if original_light.size()!=result.size():
				quit(1)
				return
			for n in result.size():
				if result[n]==original_light[n]:continue
				if n%4!=3 or values[(n>>2)*10+8]!=0. or not is_finite(result[n]) or (
					result[n]<.45*original_light[n] or result[n]>original_light[n]):
					push_error("Invalid hair shade on "+actor)
					quit(1)
					return
				if result[n]<.95*original_light[n]:contacts+=1
			if contacts<120:
				push_error("Missing hair shade on "+actor)
				quit(1)
				return
			if actor in CUTS and not check_strands(actor):
				push_error("Stale comb or invalid strands for "+actor)
				quit(1)
				return
	for actor:String in names:
		var preset:Dictionary=cast.lead if actor=="finger" else cast[actor]
		build(actor,preset,true,patches)
		if patches==HAIR and actor in CUTS:build(actor+"_groom",preset,false,HAIR)
	print("PASS Neck surfaces ",names.size()," from ",patches)
	quit()

func check_strands(actor:String)->bool:
	var tag:=actor+"_groom"
	var old:ArrayMesh=load(OUT+tag+".res")
	var points:PackedVector3Array=old.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var raw:=FileAccess.get_file_as_bytes(HAIR+tag+".vertices").to_float32_array()
	var axes:=FileAccess.get_file_as_bytes(HAIR+tag+".channel0").to_float32_array()
	var n:=raw.size()/10
	if n*10!=raw.size() or axes.size()!=n*4:return false
	for key in ["channel1","channel2"]:
		if FileAccess.get_file_as_bytes(HAIR+tag+"."+key).size()!=n*16:return false
	var wisps:=0
	for i in n:
		var p:=Vector3(raw[10*i],raw[10*i+1],raw[10*i+2])
		if not p.is_finite():return false
		if axes[4*i+3]==3. and raw[10*i+8]==8.:
			var axis:=Vector3(axes[4*i],axes[4*i+1],axes[4*i+2])
			if not axis.is_normalized() or p.y<.075 or p.y>.251:return false
			wisps+=1
		elif i>=points.size() or not points[i].is_equal_approx(p):
			print(actor," mismatch at ",i)
			return false
	return wisps>=7700 and wisps%14==0
