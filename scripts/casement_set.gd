extends RefCounted

const PARTS:=preload("res://assets/detail/casements.res")
const FINISH:=preload("res://scripts/surface_library.gd")
const NAMES:=["Brownstone","Mansard","Seaside","Factory","Civic"]
var material:=ShaderMaterial.new()

func _init()->void:
	material.shader=preload("res://scripts/casement.gdshader")
	material.set_shader_parameter("limestone",preload("res://assets/detail/limestone.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("oak_rays",preload("res://assets/detail/quartersawn.res"))
	FINISH.stone(material)
	FINISH.metal(material)
	FINISH.timber(material)

# Share one window layout between every building of this plan and height.
func plan(style:int,floors:int)->MultiMesh:
	if floors<=1 or style>=NAMES.size():return null
	var frames:=MultiMesh.new()
	frames.transform_format=MultiMesh.TRANSFORM_3D
	frames.mesh=PARTS.get_meta(NAMES[style])
	frames.instance_count=12*(floors-1)-1
	var index:=0
	for side in 4:
		var basis:=Basis(Vector3.UP,side*PI*.5)
		for row in range(1,floors):
			for x:float in [-2.95,0.,2.95]:
				# The first centre bay is reserved for the business sign.
				if side==0 and row==1 and x==.0:continue
				var anchor:=Vector3(x,1.21+row*1.55,4.5)
				frames.set_instance_transform(index,Transform3D(basis,basis*anchor))
				index+=1
	assert(index==frames.instance_count)
	return frames

func mount(lot:Node3D,frames:MultiMesh)->void:
	if not frames:return
	var mounted:=MultiMeshInstance3D.new()
	mounted.name="UpperCasements"
	mounted.multimesh=frames
	mounted.material_override=material
	mounted.visibility_range_end=103.
	mounted.visibility_range_end_margin=3.
	mounted.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(mounted)
