extends RefCounted

# Lenses, the timed walking display, ground indicator and lamp stay in
# the original two signal batches. The nearby hardware has no live slots.
const PARTS:=preload("res://assets/detail/signals.res")
const INDICATOR_OFFSET:=.252

func build(axis:int)->ArrayMesh:
	return PARTS.get_meta("CrossingPost" if axis==0 else "AvenuePost")

# The two city-wide batches span four cascades. Only the pole, housings,
# hoods and lamp contribute to the silhouette at the shadow map resolution.
static func block(tool:SurfaceTool,center:Vector3,size:Vector3,yaw:=0.)->void:
	var box:=BoxMesh.new()
	box.size=size
	tool.append_from(box,0,Transform3D(Basis(Vector3.UP,yaw),center))

static func silhouette(axis:int)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	block(tool,Vector3(0,.29,0),Vector3(.209,.252,.209))
	block(tool,Vector3(0,1.407,0),Vector3(.102,2.054,.102))
	block(tool,Vector3(0,2.02,0),Vector3(.571,.411,.245),-PI*.25+PI*axis)
	block(tool,Vector3(0,2.77,0),Vector3(.25,.79,.316))
	for i in 3:block(tool,Vector3(0,2.625+i*.24,0),Vector3(.452,.055,.205))
	if axis==0:
		block(tool,Vector3(0,3.25,0),Vector3(.066,.215,.066))
		block(tool,Vector3(-.375,3.359,0),Vector3(.75,.068,.068))
		block(tool,Vector3(-.884,3.34,0),Vector3(.389,.1,.213))
	# Cast each overhead span in the existing signal shadow batch.
	var along := Vector3.BACK if axis == 0 else Vector3.FORWARD
	block(tool,Vector3.UP*4.71,Vector3(.158,3.17,.158))
	block(tool,Vector3.UP*6.13+along*3.43,Vector3(.155,.155,6.86))
	for distance in [3.17,6.27]:
		block(tool,Vector3.UP*5.26+along*distance,Vector3(.303,1.31,.565))
	return tool.commit()

func attach(post:Node3D,axis:int,housing:ShaderMaterial)->void:
	var trim:=MeshInstance3D.new()
	trim.name="SignalHardware"
	trim.mesh=PARTS.get_meta("CrossingTrim" if axis==0 else "AvenueTrim")
	trim.material_override=housing
	trim.visibility_range_end=23.
	trim.visibility_range_end_margin=2.5
	trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	post.add_child(trim)

func indicator(axis:int)->Vector3:
	return Vector3(INDICATOR_OFFSET if axis==0 else -INDICATOR_OFFSET,.192,0.)
