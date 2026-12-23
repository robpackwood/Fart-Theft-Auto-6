extends MultiMeshInstance3D

# Recycle a single batch. At full speed both belts lay about 143 stamps
# per second, so the oldest mark has already faded before the next wrap.
const CAPACITY:=768
const LIFE:=4.62
var next:=0
var written:=0
var last:=-LIFE
var clear_ground:=true
var ink:=ShaderMaterial.new()
var pitch:float
var gauge:float
var span:float

func _init(step:float,centres:float,length:float)->void:
	name="TrackImprints"
	pitch=step
	gauge=centres
	span=length
	var patch:=PlaneMesh.new()
	patch.size=Vector2(.818,pitch)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=patch
	batch.instance_count=CAPACITY
	multimesh=batch
	ink.shader=preload("res://scripts/pier_imprints.gdshader")
	ink.set_shader_parameter("imprint",preload("res://assets/detail/impression.res"))
	ink.set_shader_parameter("concrete",preload("res://assets/detail/wharf.res"))
	ink.set_shader_parameter("size_m",patch.size)
	ink.set_shader_parameter("life",LIFE)
	material_override=ink
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-15.1,-.05,-92.),Vector3(30.2,.128,104.))
	reset()

func reset()->void:
	written=0
	next=0
	last=-LIFE
	clear_ground=true
	multimesh.visible_instance_count=0
	ink.set_shader_parameter("clock",.0)

func _lay(pose:Transform3D,side:float,end:float,turn:float,now:float)->void:
	var contact:=pose*Vector3(side*gauge,.009,end)
	multimesh.set_instance_transform(next,Transform3D(pose.basis,contact))
	# Split time so a long-running mission retains subframe precision in
	# the half-float OpenGL custom data channel.
	multimesh.set_instance_custom_data(next,Color(floorf(now/8.),fposmod(now,8.),turn,fposmod(written*.618,1.)))
	next=(next+1)%CAPACITY
	written+=1
	last=now

func roll(before:Transform3D,after:Transform3D,phase:Vector2,delta:Vector2,now:float,air:bool)->void:
	var skip:=air or not clear_ground
	clear_ground=not air
	var count:=written
	# Never draw across a checkpoint move. The contact point trails the
	# vehicle on forward runs and changes ends when a belt reverses.
	if not skip and delta.length_squared()<8.:
		var spin:=clampf(absf(delta.x-delta.y)/maxf(.001,delta.length()),.0,1.)
		for side in 2:
			var length:=absf(delta[side])
			if length<.000001:continue
			var direction:=signf(delta[side])
			var origin:=.0 if direction>.0 else span
			var offset:=pitch-fposmod(direction*(phase[side]-origin),pitch)
			while offset<=length:
				var pose:=before.interpolate_with(after,offset/length)
				_lay(pose,side*2.-1.,direction*span*.5,spin,now)
				offset+=pitch
	if written!=count:multimesh.visible_instance_count=mini(written,CAPACITY)
	if now-last>=LIFE:
		if multimesh.visible_instance_count:multimesh.visible_instance_count=0
	elif multimesh.visible_instance_count:
		ink.set_shader_parameter("clock",now)
