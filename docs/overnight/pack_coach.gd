extends SceneTree
# Merge the edited fittings into the chassis's five existing draw surfaces.
# Keep the wheelbase, material roles, rolling envelope and dent coordinates.
const DATA := "res://.build-tools/overnight/coach/"
const TARGET := "res://assets/detail/coachwork.res"
const Coach := preload("res://scripts/coachwork.gd")
const Fleet := preload("res://scripts/fleet.gd")
const Door := preload("res://scripts/coach_door.gd")
const MODELS := [0,1,2,5,6,7,8,9]

func panel(id:int) -> ArrayMesh:
	var chassis := ArrayMesh.new()
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA+"%02d.json"%id))
	var bounds: Array = profile.envelope
	chassis.set_meta("roll_envelope",Vector4(bounds[0],bounds[1],bounds[2],bounds[3]))
	chassis.resource_name = "Coach%02d"%id
	var remote := Coach.new().make(id,Fleet.length_ratio(id),false)
	var total := 0
	for slot in 5:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cut := 0
		if slot>=3:tool.set_uv(Vector2(40.,0.) if slot==4 else Vector2.ZERO)
		for ext: String in (["body"] if slot==1 else ["body","tri"]):
			var path := DATA+"%02d_%d."%[id,slot]+ext
			if not FileAccess.file_exists(path):
				push_error("Missing panel "+path)
				return null
			var data := FileAccess.get_file_as_bytes(path).to_float32_array()
			if data.size()%27!=0 or (data.size()==0 and ext=="tri"):
				push_error("Bad triangle data "+path)
				return null
			var exposure := PackedFloat32Array()
			if slot in [0,2] and not data.is_empty():
				exposure=FileAccess.get_file_as_bytes(path+".ao").to_float32_array()
				if exposure.size()*9!=data.size():
					push_error("Contact field does not match "+path)
					return null
			var uv := PackedFloat32Array()
			if slot>=3 and ext=="tri":
				uv=FileAccess.get_file_as_bytes(DATA+"%02d_%d.uv"%[id,slot]).to_float32_array()
				if uv.size()*9!=data.size()*2:
					push_error("Optics map does not match "+path)
					return null
			for i in range(0,data.size(),9):
				if not uv.is_empty():
					var offset:=2*(i/9)
					tool.set_uv(Vector2(uv[offset],uv[offset+1]))
				var normal := Vector3(data[i+5]*.94,data[i+4]*.94,-data[i+3]*1.065)
				tool.set_normal(normal.normalized())
				var light:=1. if exposure.is_empty() else exposure[i/9]
				tool.set_color(Color(data[i+6],data[i+7],data[i+8],light))
				tool.add_vertex(Coach._local(Vector3(data[i],data[i+1],data[i+2])))
				cut+=1
		total+=cut
		if slot>=3:tool.set_uv(Vector2.ZERO)
		var lower := remote.surface_get_arrays(slot)
		var p:PackedVector3Array = lower[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array = lower[Mesh.ARRAY_NORMAL]
		var c:PackedColorArray = lower[Mesh.ARRAY_COLOR]
		for i in lower[Mesh.ARRAY_INDEX]:
			tool.set_color(c[i])
			tool.set_normal(n[i])
			tool.add_vertex(p[i])
		tool.index()
		var arrays := tool.commit_to_arrays()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		arrays[Mesh.ARRAY_INDEX] = indices.slice(0,cut)
		chassis.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.013:indices.slice(cut)})
	var diff := chassis.get_aabb().size-remote.get_aabb().size
	print("DATA ",id," triangles ",total/3," size ",chassis.get_aabb().size," vs street ",diff)
	if diff.length()>.075 or chassis.get_surface_count()!=5:
		push_error("Body envelope diverged for %d"%id)
		return null
	return chassis

func _initialize() -> void:
	var library := Resource.new()
	for id: int in MODELS:
		var car := panel(id)
		if not car:
			quit(1)
			return
		library.set_meta("series_%d"%id,car)
	var status := ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status != OK:
		push_error(error_string(status))
		quit(1)
		return
	var check := ResourceLoader.load(TARGET,"",ResourceLoader.CACHE_MODE_IGNORE)
	for id: int in MODELS:
		var mesh: ArrayMesh = check.get_meta("series_%d"%id)
		if not mesh.has_meta("roll_envelope") or mesh.get_surface_count()!=5:
			quit(1)
			return
		# Opening the door replaces the entire chassis. The lamp in the
		# mirror must be cut at the same time as the door and its housing.
		var pose:=Transform3D(Basis(Vector3.UP,-PI*.5).scaled_local(Vector3(.94,.94,1.065)),Vector3.ZERO)
		for side:float in [-1.,1.]:
			var fixed:=Door.generate(mesh,pose,id,side)
			if not fixed.get_meta("count") or ResourceSaver.save(fixed,Door.path_for(id,side,0),ResourceSaver.FLAG_COMPRESS)!=OK:
				push_error("Door cut failed %d/%d"%[id,side])
				quit(1)
				return
	print("PASS coach pack")
	quit()
