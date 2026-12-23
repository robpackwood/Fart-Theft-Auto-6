extends MultiMeshInstance3D

# Retain the actual positions of both pipe mouths in pier space. After
# release the vapour has its own velocity, including during a jump.
const STEP:=1./60.
const CAPACITY:=120
const PERIOD:=8.
const LEFT:=Vector3(-1.348,2.347,1.932)
const RIGHT:=Vector3(1.348,2.347,1.932)
var fumes:=ShaderMaterial.new()
var head:=0
var produced:=0
var previous:=Transform3D.IDENTITY
var remainder:=.0

func _init()->void:
	name="Exhaust"
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=mesh
	batch.instance_count=CAPACITY
	batch.visible_instance_count=0
	multimesh=batch
	fumes.shader=preload("res://scripts/pier_exhaust.gdshader")
	fumes.set_shader_parameter("flow",preload("res://assets/detail/exhaust.res"))
	material_override=fumes
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-25.,-.2,-104.),Vector3(50.,22.,133.))

func clear(pose:Transform3D)->void:
	head=0
	produced=0
	previous=pose
	remainder=.0
	multimesh.visible_instance_count=0
	fumes.set_shader_parameter("tick",.0)

func feed(dt:float,clock:float,pose:Transform3D,wind:Vector3,load_factor:float,speed:float)->void:
	if dt<=.0:return
	# Don't draw a diagonal trail through a teleport or a long stall.
	if previous.origin.distance_squared_to(pose.origin)>25. or dt>.4:
		clear(pose)
		return
	var draft:=Vector2(wind.x,wind.z).limit_length(1.)
	var drift:=draft*.746-Vector2(pose.basis.z.x,pose.basis.z.z)*speed*.16
	remainder+=dt
	while remainder>=STEP:
		remainder-=STEP
		var t:=clampf(1.-remainder/dt,.0,1.)
		var born:=fposmod(clock-remainder,PERIOD)/PERIOD
		var sample_pose:=previous.interpolate_with(pose,t)
		for outlet:Vector3 in [LEFT,RIGHT]:
			var point:Vector3=sample_pose*outlet
			multimesh.set_instance_transform(head,Transform3D(Basis.IDENTITY,point))
			multimesh.set_instance_custom_data(head,Color(born,load_factor,.5+.151*drift.x,.5+.151*drift.y))
			head=(head+1)%CAPACITY
			produced+=1
		multimesh.visible_instance_count=mini(produced,CAPACITY)
	previous=pose
	fumes.set_shader_parameter("tick",fposmod(clock,PERIOD))
