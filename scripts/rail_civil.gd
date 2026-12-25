extends "res://scripts/studio_parts.gd"

const IRON:=Color("34435b")
const DRAB:=Color("657487")
const TILE:=Color("e9e1cc")
const CHROME:=Color("bbc5cb")
const CAUTION:=Color("ffd051")
const WHITE:=Color("fff3d5")
const LIGHT:=Color("c3f9ff")
enum { STONE=12, GROOVED, TRACK, WAY, SIGNAL, HAZARD, GRILLE, FLUTED, SEAT, CARPET, SHAFT, SHUTTERS, ENAMEL, WINDSCREEN, LENS_GRID, FLUTES, MATRIX }

const STATIONS:=preload("res://assets/detail/concourse.res")
const Finish:=preload("res://scripts/surface_library.gd")
const SEATING:=[-12.23,0.,12.23]
const STANDS:=[-15.27,-10.35,-6.53,-2.45,2.45,6.53,10.35,15.27]

static func track_paint()->ShaderMaterial:
	var ironwork:=ShaderMaterial.new()
	ironwork.shader=preload("res://scripts/viaduct.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		ironwork.set_shader_parameter("rail_mill",load("res://assets/detail/mill_scale.res"))
		ironwork.set_shader_parameter("timber_preserve",load("res://assets/detail/creosote.res"))
	ironwork.set_shader_parameter("ballast",preload("res://assets/detail/ballast.res"))
	Finish.stone(ironwork)
	Finish.metal(ironwork)
	Finish.timber(ironwork)
	return ironwork

static func sleepers(batch:MultiMesh)->void:
	for i in batch.instance_count:
		# The opaque coating reads this tag only in the vertex stage.
		batch.set_instance_color(i,Color(1.,1.,1.,.25))

static func station_paint(accent:Color)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/concourse.gdshader")
	material.set_shader_parameter("line_color",Vector3(accent.r,accent.g,accent.b))
	Finish.stone(material)
	Finish.metal(material)
	return material

# Use a single, stable silhouette for the close and distant cascades.
# Fine fasteners and metal edges remain on the camera-facing meshes.
static func shadow(item:GeometryInstance3D,mesh:ArrayMesh,poses:Array=[])->void:
	var casting:ArrayMesh=mesh.get_meta("caster")
	var instance:GeometryInstance3D
	if item is MultiMeshInstance3D:
		var row:=MultiMeshInstance3D.new()
		var data:=MultiMesh.new()
		data.transform_format=MultiMesh.TRANSFORM_3D
		data.mesh=casting
		data.instance_count=poses.size()
		for i in poses.size():data.set_instance_transform(i,poses[i])
		row.multimesh=data
		instance=row
	else:
		var model:=MeshInstance3D.new()
		model.mesh=casting
		instance=model
	instance.name="Shadow"
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.add_child(instance)

static func fixture(parent:Node3D,key:String,finish:Material)->MeshInstance3D:
	var model:=MeshInstance3D.new()
	model.name=key
	model.mesh=STATIONS.get_meta(key)
	model.material_override=finish
	parent.add_child(model)
	shadow(model,model.mesh)
	return model

static func _repeat(parent:Node3D,key:String,finish:Material,poses:Array[Transform3D])->void:
	var geometry:=MultiMesh.new()
	geometry.transform_format=MultiMesh.TRANSFORM_3D
	geometry.mesh=STATIONS.get_meta(key)
	geometry.instance_count=poses.size()
	for index in poses.size():geometry.set_instance_transform(index,poses[index])
	var batch:=MultiMeshInstance3D.new()
	batch.name=key
	batch.multimesh=geometry
	batch.material_override=finish
	# The canopy casts the main shadow. Thin metalwork below is self-shaded.
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)

static func _run(poses:Array[Transform3D],a:Vector3,b:Vector3,angle:=.0)->void:
	var length:=a.distance_to(b)
	if length<.095:return
	var count:=maxi(1,roundi(length))
	var basis:=Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(1,1,length/count))
	for i in count:poses.append(Transform3D(basis,a.lerp(b,(i+.5)/count)))

static func platform(parent:Node3D,gap:float,finish:Material)->void:
	# Local +X faces the lift. The island rotates for the opposite sidewalk.
	fixture(parent,"Platform",finish)
	fixture(parent,"WeatherRoof",finish)
	var seats:Array[Transform3D]=[]
	var posts:Array[Transform3D]=[]
	var signs:Array[Transform3D]=[]
	var rails:Array[Transform3D]=[]
	for z in SEATING:
		if absf(z-gap)>2.36:seats.append(Transform3D(Basis.IDENTITY,Vector3.BACK*z))
	for z in STANDS:
		if absf(z-gap)>1.246:posts.append(Transform3D(Basis.IDENTITY,Vector3.BACK*z))
	for z in [-5.45,5.45]:
		signs.append(Transform3D(Basis.IDENTITY,Vector3(3.202,2.364,z)))
	_run(rails,Vector3(4.416,0,-16.5),Vector3(4.416,0,gap-1.043))
	_run(rails,Vector3(4.416,0,gap+1.043),Vector3(4.416,0,16.5))
	for end in [-16.565,16.565]:
		_run(rails,Vector3(1.612,0,end),Vector3(4.466,0,end),PI*.5)
	_repeat(parent,"CanopyPost",finish,posts)
	_repeat(parent,"Seats",finish,seats)
	_repeat(parent,"StationBoard",finish,signs)
	_repeat(parent,"Guard",finish,rails)
