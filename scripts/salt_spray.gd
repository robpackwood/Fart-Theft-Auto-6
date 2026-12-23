extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")
const WHITE:=Vector3(.78,.938,1.)
const GREEN:=Vector3(.691,1.,.239)
const COUNT:=9
var heads:Array[MultiMeshInstance3D]=[]
var expiry:=PackedFloat32Array()
var cursor:=0

func build()->void:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/salt_spray.gdshader")
	var drops:=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	drops.mesh=QuadMesh.new()
	drops.instance_count=111
	drops.custom_aabb=AABB(Vector3(-8,-5,-8),Vector3(16,13,16))
	var rng:=RandomNumberGenerator.new()
	rng.seed=29844
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	for i in COUNT:
		var head:=MultiMeshInstance3D.new()
		head.multimesh=drops
		head.material_override=material
		head.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(head)
		head.hide()
		heads.append(head)
		expiry.append(-1.)

func clear()->void:
	for head in heads:head.hide()
	cursor=0

func emit_at(time:float,at:Vector3,axis:Vector2,amplitude:float,dye:=WHITE)->void:
	var head:=heads[cursor]
	head.show()
	head.global_position=at
	ObjectValues.write(head, "ejection",Vector4(time,axis.x,axis.y,amplitude))
	ObjectValues.write(head, "hue",dye)
	expiry[cursor]=time+.77*amplitude+.068
	cursor=(cursor+1)%COUNT

func tick(clock:float)->void:
	for i in heads.size():
		if heads[i].visible and expiry[i]<=clock:heads[i].hide()
