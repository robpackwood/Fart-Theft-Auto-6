extends "res://docs/graphics/vehicle_pack.gd"

# Keep the original chassis types for the player's hand position, leverage
# and collision response. Only the exterior geometry and door cuts differ.
const NAMES := ["Cruiser", "Utility", "Interceptor"]
const SERIES := [0, 7, 1]
const LIMITS := [Vector4(.958,1.437,.332,.59), Vector4(1.02,1.786,.376,1.913),
	Vector4(.983,1.243,.332,.483)]

func _initialize() -> void:
	source = "res://.build-tools/graphics/patrol/"
	var fleet := Resource.new()
	for index in NAMES.size():
		if not build(fleet, index):
			quit(1)
			return
	if not save(fleet, "res://assets/detail/patrol.res"):
		quit(1)
		return
	print("PASS Patrol")
	quit()

func build(fleet: Resource, index: int) -> bool:
	var label: String = NAMES[index]
	var library := Resource.new()
	var pose := Transform3D(Basis(Vector3.UP,-PI*.5).scaled_local(Vector3(.94,.94,1.065)),Vector3.ZERO)
	for lod in 2:
		var body := ArrayMesh.new()
		body.resource_name = "GCPD "+label+(" Street" if lod else "")
		body.set_meta("roll_envelope", LIMITS[index])
		for layer in LAYERS:
			append(body, label+layer+str(lod), true)
		if body.get_surface_count()!=5:
			return false
		print(body.resource_name, " ", pose * body.get_aabb())
		library.set_meta("street" if lod else "coach", body)
	for key in ["Cabin", "Steering", "right", "left"]:
		var part := ArrayMesh.new()
		part.resource_name = "GCPD "+label+" "+key
		if key in ["right","left"]:
			append(part,label+"Rim0",false,key=="left",label+"Rim1")
		else:
			append(part, label+key)
		library.set_meta(key,part)
	for side: float in [-1.,1.]:
		var panel := Door.generate(library.get_meta("coach"),pose,SERIES[index],side)
		if panel.get_meta("count") < 100 or not save(panel, Door.path_for(12+index,side,0)):
			return false
		print(label," moving triangles ",panel.get_meta("count"))
	var pipe := FileAccess.get_file_as_string(source+label+".pipe").split_floats(" ")
	if pipe.size()!=3 or absf(pipe[2]-2.28*([1.,1.1,.849][index] as float))>.1:
		return false
	library.set_meta("tailpipe",Vector3(pipe[0],pipe[1],pipe[2]))
	fleet.set_meta("model_%d"%(12+index),library)
	return true
