extends Node3D

# Two crossed ribbons per tailpipe keep their thickness when the car turns.
# The lower quads add a diffuse pool of lime light to the road.
var material := ShaderMaterial.new()
var light := ShaderMaterial.new()

func _ready() -> void:
	material.shader = preload("res://scripts/boost_trail.gdshader")
	light.shader = material.shader
	light.set_shader_parameter("spill",true)
	for side: float in [-1.0,1.0]:
		var mouth := Vector3(side * 0.577,0.215,2.348)
		_sheet(mouth + Vector3.BACK * 1.14,Vector2(0.63,2.3),0.0,material)
		_sheet(mouth + Vector3.BACK * 1.14,Vector2(0.47,2.3),PI/2.0,material)
		_sheet(Vector3(mouth.x,0.058,3.12),Vector2(1.74,3.0),0.0,light)
	hide()

func _sheet(at: Vector3, size: Vector2, roll: float, paint: Material) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = paint
	node.position = at
	node.basis = Basis(Vector3.BACK,roll)*Basis(Vector3.RIGHT,-PI/2)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func drive(remaining: float) -> void:
	visible = remaining > 0.01
	if visible:
		var power := smoothstep(0.0,0.47,remaining)
		material.set_shader_parameter("power",power)
		light.set_shader_parameter("power",power)
