extends RefCounted

# Rounded housings use metre-scale UVs and curved normals. The red vertex
# channel marks exposed edges where a layer of paint wears through first.
const ShaderMetal:=preload("res://scripts/enamel.gdshader")
const Steel:=preload("res://assets/materials/asphalt_07_height.jpg")
var finishes:Dictionary={}
var shells:Dictionary={}

func metal(tint:Color,age:=.46,polish:=.28)->ShaderMaterial:
	var key:=Vector3i(tint.to_rgba32(),roundi(age*100.),roundi(polish*100.))
	if not finishes.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=ShaderMetal
		mat.set_shader_parameter("grain",Steel)
		mat.set_shader_parameter("paint",tint)
		mat.set_shader_parameter("age",age)
		mat.set_shader_parameter("polish",polish)
		finishes[key]=mat
	return finishes[key]

func _ticks(radius:float,extent:float)->PackedFloat32Array:
	var inner:=extent-radius
	return PackedFloat32Array([-extent,-extent+.56*radius,-inner,inner,extent-.56*radius,extent])

func _bevel(dim:Vector3,rad:float)->ArrayMesh:
	var half_dim:=dim*.5
	var radius:=minf(rad,minf(half_dim.x,minf(half_dim.y,half_dim.z))*.97)
	var core:=half_dim-Vector3.ONE*radius
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=0
	for normal:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
		var across:=Vector3.RIGHT if normal.x==.0 else Vector3.BACK
		var up:=normal.cross(across)
		var ys:=_ticks(radius,absf(up.dot(half_dim)))
		var xs:=_ticks(radius,absf(across.dot(half_dim)))
		for y in 6:
			for x in 6:
				var corner:=normal*half_dim+up*ys[y]+across*xs[x]
				var clamped:=corner.clamp(-core,core)
				var n:=(corner-clamped).normalized()
				var p:=clamped+n*radius
				surface.set_normal(n)
				surface.set_uv(Vector2(p.dot(across),-p.dot(up)))
				surface.set_color(Color(clampf((1.-normal.dot(n))*2.3,0.,1.),0.,0.))
				surface.add_vertex(p)
				if x==5 or y==5:continue
				var i:=base+x+y*6
				for idx in [i,i+6,i+1,i+1,i+6,i+7]:surface.add_index(idx)
		base+=36
	return surface.commit()

func piece(parent:Node3D,at:Vector3,size:Vector3,rounding:float,m:Material,range_end:=80.)->MeshInstance3D:
	var key:=Vector4(size.x,size.y,size.z,rounding)
	if not shells.has(key):shells[key]=_bevel(size,rounding)
	var body:=MeshInstance3D.new()
	body.mesh=shells[key]
	body.material_override=m
	body.position=at
	body.visibility_range_end=range_end
	body.visibility_range_end_margin=2.
	if size.length()<.3:body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(body)
	return body
