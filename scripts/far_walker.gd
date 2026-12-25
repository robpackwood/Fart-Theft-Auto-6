extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# One mesh, one material for all long views. Positions are in metres from
# the pavement. UV.x selects fabric and UV.y identifies the paired limb.
const SWITCH:=46.
const LIMIT:=101.
var mesh:ArrayMesh
var material:=ShaderMaterial.new()
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var uv:=PackedVector2Array()
var indices:=PackedInt32Array()

func _shape(style:int,limb:float,x:float,rings:Array,steps:=8)->void:
	var base:=vertices.size()
	for row in rings.size():
		var a:Vector4=rings[row]
		var rise:Vector4=rings[mini(rings.size()-1,row+1)]-rings[maxi(0,row-1)]
		for i in steps:
			var dir:=Vector2.from_angle(TAU*i/steps)
			vertices.append(Vector3(x+a.y*dir.x,a.x,a.w+a.z*dir.y))
			var slope:float=-(rise.y*dir.x*dir.x+rise.z*dir.y*dir.y+rise.w*dir.y)/maxf(.001,rise.x)
			normals.append(Vector3(dir.x*a.z,slope*sqrt(a.y*a.z),dir.y*a.y).normalized())
			uv.append(Vector2(float(style),limb))
			if row==0:continue
			var lower:=base+(row-1)*steps
			var j:=(i+1)%steps
			indices.append_array(PackedInt32Array([lower+i,lower+j,lower+i+steps,lower+j,lower+j+steps,lower+i+steps]))

func _bake()->void:
	_shape(0,0,0,[
		Vector4(.845,.14,.084,.015),Vector4(.9,.183,.119,.01),Vector4(1.04,.169,.12,0.),
		Vector4(1.25,.188,.134,-.014),Vector4(1.382,.213,.114,-.01),
		Vector4(1.441,.157,.091,-.014),Vector4(1.474,.065,.071,-.02)],10)
	_shape(1,0,0,[Vector4(.765,.116,.067,0),Vector4(.827,.175,.11,.01),Vector4(.93,.166,.106,.008)])
	_shape(2,0,0,[Vector4(1.405,.063,.057,-.02),Vector4(1.54,.055,.054,-.025)],6)
	_shape(2,0,0,[Vector4(1.49,.039,.052,-.081),Vector4(1.539,.078,.099,-.055),
		Vector4(1.608,.10,.116,-.046),Vector4(1.686,.098,.105,-.034),Vector4(1.733,.067,.07,-.02)])
	_shape(3,0,0,[Vector4(1.55,.067,.052,.028),Vector4(1.668,.106,.118,-.027),
		Vector4(1.712,.104,.121,-.033),Vector4(1.757,.077,.092,-.031),Vector4(1.776,.008,.008,-.031)])
	for side:float in [-1.,1.]:
		_shape(4,side,.089*side,[Vector4(.08,.047,.05,.032),Vector4(.26,.061,.075,.027),
			Vector4(.43,.067,.065,-.006),Vector4(.492,.071,.076,-.014),Vector4(.694,.088,.101,0),Vector4(.879,.09,.10,.014)])
		_shape(5,side,.089*side,[Vector4(.028,.055,.125,-.049),Vector4(.079,.065,.134,-.048),
			Vector4(.125,.056,.096,-.014),Vector4(.155,.044,.048,.024)],6)
		_shape(6,side*2.,.216*side,[Vector4(.834,.04,.046,-.061),Vector4(1.02,.051,.056,-.005),
			Vector4(1.126,.047,.055,.022),Vector4(1.302,.061,.074,-.002),Vector4(1.386,.05,.056,-.012),Vector4(1.428,.006,.008,-.014)],7)
		_shape(2,side*2.,.216*side,[Vector4(.708,.017,.033,-.094),Vector4(.778,.041,.058,-.079),Vector4(.864,.031,.039,-.061)],6)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_INDEX]=indices
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	material.shader=preload("res://scripts/far_walker.gdshader")
	preload("res://scripts/surface_library.gd").skin(material)
	mesh.surface_set_material(0,material)

# Approximate the mean coverage of fine pearl streaks in portrait.gdshader.
# Mix in the renderer's working space, then store the usual sRGB swatch.
static func hair_colour(face:MeshInstance3D)->Color:
	var dye:Color=face.finish.get_shader_parameter("dye")
	var grey:float=face.finish.get_shader_parameter("silver")
	var fade:=clampf(.91*grey,.0,1.)
	var pearl:=Color(.372,.362,.357).lerp(Color(.706,.69,.668),.18+.64*fade)
	var amount:=fade*.85
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		return dye.lerp(pearl,amount)
	return dye.srgb_to_linear().lerp(pearl.srgb_to_linear(),amount).linear_to_srgb()

func install(person:Node3D,forward:bool,variant:=0,limit:=LIMIT)->void:
	if not mesh:_bake()
	var view:=MeshInstance3D.new()
	view.mesh=mesh
	view.name="DownTheBlock"
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin=.43
	view.visibility_range_begin=SWITCH
	view.visibility_range_begin_margin=1.2
	view.visibility_range_end=limit
	if forward:
		view.visibility_range_begin_margin=2.
		view.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES
	var model:Node3D=person.get_meta("actor_model")
	view.scale.y=.964*model.scale.y/.318
	view.position=model.position
	person.add_child(view)
	# The same parent gates head, limbs and body. Separate range checks
	# on the moving bones can show a second head at the transition.
	for part:GeometryInstance3D in model.find_children("*","GeometryInstance3D",true,false):
		part.visibility_parent=part.get_path_to(view)
		if part.visibility_range_end==0. or part.visibility_range_end>=SWITCH:
			part.visibility_range_end=60.
			part.visibility_range_end_margin=0.
			part.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	person.set_meta("street_view",view)
	if person.has_meta("actor_shadow"):
		var shade:MeshInstance3D=person.get_meta("actor_shadow")
		shade.visibility_range_end=minf(85.,limit-12.)
	var face:MeshInstance3D=person.get_meta("portrait")
	var skin:Color=face.complexion
	var id:int=person.get_meta("index",variant)
	var kind:int=person.get_meta("clothing").get_shader_parameter("wardrobe")
	ObjectValues.write(view, "trousers",person.get_meta("clothing").get_shader_parameter("outfit"))
	var hair:=hair_colour(face)
	var cut:float=-1. if model.get_meta("has_hat") else (1. if face.flowing else .0)
	ObjectValues.write(view, "hair",Vector4(hair.r,hair.g,hair.b,cut))
	ObjectValues.write(view, "tone",Vector4(skin.r,skin.g,skin.b,float(kind)))
	ObjectValues.write(view, "offset_seed",fposmod(float(id)*.754877666,1.))
	if limit!=LIMIT:ObjectValues.write(view, "fade_advance",LIMIT-limit)
	dress(person,false)

static func dress(person:Node3D,beach:bool)->void:
	var view:MeshInstance3D=person.get_meta("street_view")
	var color:Color=person.get_meta("clothing").get_shader_parameter("jacket")
	ObjectValues.write(view, "cut",person.get_meta("clothing").get_shader_parameter("pattern"))
	ObjectValues.write(view, "coat",Vector4(color.r,color.g,color.b,1. if beach else 0.))

static func stride(person:Node3D,pace:float,offset:Vector3)->void:
	var view:MeshInstance3D=person.get_meta("street_view")
	# A walker crossing a curb can gain 14 cm without changing pace.
	if view.position!=offset:view.position=offset
	var walking:=0 if pace<.05 else (1 if pace<.8 else 2)
	if walking==int(view.get_meta("stride",0)):return
	view.set_meta("stride",walking)
	ObjectValues.write(view, "stride",float(walking))
