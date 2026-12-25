extends Node3D

# Four concentric, world-aligned volumes. Each drop stays in its own
# repeating cell until it is beyond the visible radius. The outermost
# volume is also the common wrap period for all four sets of particles.
const SPANS:=[12.,24.,48.,96.]
const BUDGET:=[2650,7900,14500,21500]
const PERIOD:=96.
var batches:Array[MultiMesh]=[]
var material:ShaderMaterial
var drift:=Vector3.ZERO
var speed:=Vector3.ZERO
var last_eye:=Vector3.INF
var last_frame:=-1

func build(finish:ShaderMaterial)->void:
	name="Rainfall"
	material=finish
	material.shader=preload("res://scripts/rain.gdshader")
	material.set_shader_parameter("strength",.30)
	var drop:=QuadMesh.new()
	for i in SPANS.size():
		var span:float=SPANS[i]
		var field:=MultiMesh.new()
		field.transform_format=MultiMesh.TRANSFORM_3D
		field.mesh=drop
		field.instance_count=BUDGET[i]
		# All poses in a band are identical. The vertex shader uses the
		# instance index as a seed. Fill once, without a per-drop API call.
		var buffer:=PackedFloat32Array([span,0,0,0, 0,span,0,0, 0,0,span,0])
		while buffer.size()<12*field.instance_count:buffer.append_array(buffer.duplicate())
		buffer.resize(12*field.instance_count)
		field.buffer=buffer
		field.custom_aabb=AABB(Vector3.ONE*(-.5*span-1.),Vector3.ONE*(span+2.))
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=field
		batch.material_override=material
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(batch)
		batches.append(field)

func follow(eye:Vector3,wind:Vector2,amount:float,step:float)->void:
	global_position=eye
	var frame:=Engine.get_process_frames()
	if frame==last_frame and step<.0:return
	last_frame=frame
	var dt:=get_process_delta_time() if step<.0 else step
	advance(eye,wind,amount,dt)

func advance(eye:Vector3,wind:Vector2,amount:float,dt:float)->void:
	var motion:=Vector3.ZERO
	if last_eye.is_finite() and dt>.0:
		motion=(eye-last_eye)/dt
	last_eye=eye
	# A camera cut, teleport or frozen photo should never draw a wall of
	# streaks. Track ordinary vehicle motion with a short shutter delay.
	if dt<=.0 or motion.length_squared()>80.*80.:
		speed=Vector3.ZERO
	else:
		speed=speed.lerp(motion.limit_length(38.),1.-exp(-dt*32.))
	var flow:=Vector3(wind.x*3.7,.64+.36*amount,wind.y*3.7)
	flow.x=clampf(flow.x,-9.,9.)
	flow.z=clampf(flow.z,-9.,9.)
	drift=(drift+flow*dt).posmod(PERIOD)
	material.set_shader_parameter("drift",drift)
	material.set_shader_parameter("flow",flow)
	material.set_shader_parameter("eye_velocity",speed)
	for field in batches:
		var budget:=ceili(field.instance_count*(.096+.904*amount))
		if field.visible_instance_count!=budget:field.visible_instance_count=budget
