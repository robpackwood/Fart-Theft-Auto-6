extends RefCounted

const PIECES:=preload("res://assets/detail/dormers.res")
const Finish:=preload("res://scripts/surface_library.gd")
var material:=ShaderMaterial.new()
var layouts:Dictionary[StringName,MultiMesh]={}

func _init()->void:
	material.shader=preload("res://scripts/roof_windows.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("finish_sash",load("res://assets/detail/sash.res"))
	Finish.rooms(material)
	Finish.glass(material)
	Finish.metal(material)
	Finish.timber(material)
	material.set_shader_parameter("brick",preload("res://assets/materials/factory_brick_diff.jpg"))
	material.set_shader_parameter("stone",preload("res://assets/detail/limestone.res"))
	for key:StringName in [&"Dormer",&"Flue"]:
		var base:ArrayMesh=PIECES.get_meta(key)
		for shade in [false,true]:
			var field:=MultiMesh.new()
			field.mesh=base.get_meta("caster") if shade else base
			field.transform_format=MultiMesh.TRANSFORM_3D
			if key==&"Dormer":
				field.instance_count=12
				for side in 4:
					var turn:=Basis(Vector3.UP,side*PI*.5)
					for i in 3:
						field.set_instance_transform(side*3+i,Transform3D(turn,turn*Vector3((i-1)*2.95,0.,4.87)))
			else:
				field.instance_count=2
				for i in 2:
					var side:=Basis(Vector3.UP,i*PI)
					field.set_instance_transform(i,Transform3D(side,side*Vector3(2.7,1.474,3.39)))
			layouts[StringName(String(key)+("Shadow" if shade else ""))]=field

func mount(lot:Node3D,height:float)->void:
	for key:StringName in layouts:
		var roof:=MultiMeshInstance3D.new()
		roof.name=key
		roof.multimesh=layouts[key]
		roof.position.y=height+.31
		roof.visibility_range_end=274.
		roof.visibility_range_end_margin=3.
		if String(key).ends_with("Shadow"):
			roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			roof.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			roof.material_override=material
		lot.add_child(roof)
