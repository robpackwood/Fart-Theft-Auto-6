extends RefCounted

# One reusable draw batch. The first custom channel is a birth time and
# the other three are the initial conditions for the material. The clock
# wraps locally to keep fine timing on half-precision instance buffers.
# Shift all occupied slots together so an old effect can never reappear.
const PERIOD := 4.0
var batch: MultiMesh
var finish: ShaderMaterial
var slots := PackedColorArray()
var cursor := 0
var lifetime: float
var time := 0.0
var last := 0.0

func _init(parent: Node, label: String, mesh: Mesh, capacity: int, material: ShaderMaterial, duration: float) -> void:
	lifetime = duration
	finish = material
	slots.resize(capacity)
	batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = capacity
	batch.visible_instance_count = 0
	var draw := MultiMeshInstance3D.new()
	draw.name = label
	draw.multimesh = batch
	draw.material_override = finish
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.extra_cull_margin = 3.
	parent.add_child(draw)

func size() -> int:
	return batch.visible_instance_count

func emit(pose: Transform3D, data := Vector3.ZERO, age := 0.0) -> void:
	last = time
	# Round to a representable half-float, including on drivers that
	# truncate on upload. The resulting error is at most 1/1024 s.
	var state := Color(snappedf(time-age,1./512.),data.x,data.y,data.z)
	slots[cursor] = state
	batch.set_instance_transform(cursor,pose)
	batch.set_instance_custom_data(cursor,state)
	if cursor >= size():
		batch.visible_instance_count = cursor+1
	cursor = (cursor+1)%slots.size()

func clear() -> void:
	cursor = 0
	time = 0.0
	last = 0.0
	batch.visible_instance_count = 0
	finish.set_shader_parameter("clock",0.0)

func advance(dt: float) -> void:
	var used := size()
	if used == 0:
		return
	time += dt
	if time-last >= lifetime:
		clear()
		return
	if time >= PERIOD:
		var elapsed := floorf(time/PERIOD)*PERIOD
		time -= elapsed
		last -= elapsed
		for i in used:
			var birth := slots[i].r
			if birth > -lifetime:
				var state := slots[i]
				state.r = maxf(-lifetime-.25,birth-elapsed)
				slots[i] = state
				batch.set_instance_custom_data(i,state)
	finish.set_shader_parameter("clock",time)
