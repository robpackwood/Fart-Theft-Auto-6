extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# One surface per model, shared by every road, district and paint job.
# Beyond the wheel-detail cutoff the wheels become part of the shell.
const BLACK:=Color("121625")
const SILVER:=Color("818988")
const LIMIT:=178.
const SHIFT:=67.
const WAGON_SHIFT:=47.
const BLEND:=5.
var shader:=ShaderMaterial.new()
var models:Dictionary={}
var tire:=CylinderMesh.new()
var box:=BoxMesh.new()
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var surface:=PackedVector2Array()
var wheel_series := 0.
var colors:=PackedColorArray()
var triangles:=PackedInt32Array()

func _init()->void:
	shader.shader=preload("res://scripts/far_vehicle.gdshader")
	shader.set_shader_parameter("wheel_faces",preload("res://assets/detail/street_wheels.res"))
	tire.radial_segments=12
	tire.rings=0
	tire.height=1.

func _add(mesh:Mesh,index:int,pose:Transform3D,style:int,ink:Color,use_vertex:=false)->void:
	var a:=mesh.surface_get_arrays(index)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var base:=points.size()
	points.append_array(pose*v)
	var normal_matrix:=pose.basis.inverse().transposed()
	var basis:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:=Vector2(float(style),wheel_series if style==5 else 0.)
	for i in v.size():
		normals.append((normal_matrix*basis[i]).normalized())
		if style==5:
			# The unit tyre has a half-metre radius. Retain its two
			# local axes across the rigid transform into chassis space.
			colors.append(Color(0.5+v[i].x,0.5+v[i].z,0.0))
		else:
			colors.append(a[Mesh.ARRAY_COLOR][i] if use_vertex and a[Mesh.ARRAY_COLOR]!=null else ink)
		surface.append(uv)
	if a[Mesh.ARRAY_INDEX]!=null:
		for n:int in a[Mesh.ARRAY_INDEX]:triangles.append(base+n)
	else:
		for n in v.size():triangles.append(base+n)

func _box(where:Vector3,scale_m:Vector3,style:int,ink:=BLACK)->void:
	_add(box,0,Transform3D(Basis.from_scale(scale_m),where),style,ink)

func _build(car:Node3D,id:int)->ArrayMesh:
	# Take the existing silhouettes and wheel locations, not a generic
	# sedan proxy. Reuse the wheels across the older and newer models.
	if id==-1:
		var cabin:MeshInstance3D=car.get_meta("cabin_glass")
		_add(cabin.mesh,0,cabin.transform,1,BLACK)
		for item in car.get_children():
			if item is MeshInstance3D and item.has_meta("deformable"):
				_add(item.mesh,0,item.transform,0,Color.WHITE)
				break
		_box(Vector3(0,1.433,.34),Vector3(1.19,.061,1.52),0)
		var bag:=car.get_node("WagonRoofRails/WagonRoofCargo") as Node3D
		var canvas:=bag.get_child(0) as MeshInstance3D
		_add(canvas.mesh,0,bag.transform*canvas.transform,2,Color("68705b"))
		for d:float in [-1.,1.]:
			_box(Vector3(.48*d,1.53,.35),Vector3(.052,.044,1.46),2,SILVER)
			_box(Vector3(0,1.562,.325+d*.555),Vector3(1.06,.029,.092),2,SILVER)
			_box(Vector3(1.04*d,1.105,-.48),Vector3(.211,.098,.111),0)
			_box(Vector3(.82*d,.552,-2.1),Vector3(.20,.063,.05),2,Color("d3963c"))
		_box(Vector3(0,.62,-2.117),Vector3(.79,.22,.10),2,BLACK)
		for slat in 3:
			_box(Vector3(0,.56+slat*.067,-2.17),Vector3(.74,.025,.02),2,SILVER)
		_box(Vector3(0,.625,-2.184),Vector3(.095,.048,.019),2,Color("b89456"))
		for d:float in [-1.,1.]:
			_box(Vector3(.809*d,1.15,.32),Vector3(.074,.481,.105),2,BLACK)
			_box(Vector3(.835*d,.93,.42),Vector3(.063,.062,2.62),2,BLACK)
			_box(Vector3(.966*d,.65,.06),Vector3(.116,.128,3.60),2,Color("382927"))
			_box(Vector3(0,.49,2.17*d),Vector3(1.76,.079,.017),2,BLACK)
			_box(Vector3(.72*d,.7,-2.09),Vector3(.43,.20,.10),3)
			_box(Vector3(.72*d,.7,2.09),Vector3(.43,.18,.10),4)
			_box(Vector3(0,.49,2.1*d),Vector3(1.95,.13,.14),2,SILVER)
	else:
		var low:MeshInstance3D=car.get_node("StreetBody")
		for i in low.mesh.get_surface_count():
			# The older cars have a sixth chrome layer. Fold it into the
			# vertex-coloured trim, keeping slot 5 for wheels on the horizon.
			var style:=2 if i==5 else i
			_add(low.mesh,i,low.transform,style,BLACK,style==2)
		var kit:=car.get_node_or_null("BodyKit") as MeshInstance3D
		if kit:_add(kit.get_meta("distant_kit",kit.mesh),0,kit.transform,2,BLACK,true)
	var mount := car.get_node("LicensePlate") as Node3D
	_box(mount.position+Vector3.BACK*.018, Vector3(.481,.158,.015),2,Color("e2dac8"))
	wheel_series = 10. if id == -1 else float(id)
	for hub:Node3D in car.get_meta("axles"):
		var at:=hub.position
		if id==-1:at.x-=signf(at.x)*.106
		var size:=.76 if id==-1 else at.y*2.
		var width:=.31 if id==-1 else .25
		var wheel:=Basis(Vector3.BACK,PI*.5)
		_add(tire,0,Transform3D(wheel*Basis.from_scale(Vector3(size,width,size)),at),5,BLACK)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=surface
	arrays[Mesh.ARRAY_INDEX]=triangles
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	points.clear()
	normals.clear()
	colors.clear()
	surface.clear()
	triangles.clear()
	return mesh

func install(car:Node3D)->void:
	var id:=-1 if car.has_meta("wagon") else int(car.get_meta("series"))
	var key:=preload("res://scripts/fleet.gd").design(car)
	if not models.has(key):models[key]=_build(car,id)
	var far:=MeshInstance3D.new()
	far.name="Horizon"
	far.mesh=models[key]
	far.material_override=shader
	far.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var near:=WAGON_SHIFT if id==-1 else SHIFT
	far.visibility_range_begin=near
	far.visibility_range_end=LIMIT
	var blend:=RenderingServer.get_current_rendering_method()=="forward_plus"
	if blend:
		far.visibility_range_begin_margin=BLEND
		far.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES
	car.add_child(far)
	for part:GeometryInstance3D in car.find_children("*","GeometryInstance3D",true,false):
		if part==car.get_meta("actor_shadow"):
			part.visibility_range_end=90.
			continue
		if part.visibility_range_begin>=near:continue
		if part.visibility_range_end==0. or part.visibility_range_end>=near:
			# The four tires sit at different distances from the camera.
			# Let the complete car replace them together, with enough
			# spare range that no axle or end panel cuts out on its own.
			part.visibility_parent=part.get_path_to(far)
			part.visibility_range_end=near+4.+(BLEND if blend else 0.)
			part.visibility_range_end_margin=0.
		if part.name==&"StreetBody":
			var bounds:=part.custom_aabb if part.custom_aabb.has_volume() else part.get_aabb()
			far.custom_aabb=part.transform*bounds
	var livery:=0
	if id!=-1:livery=ObjectValues.read(car.get_meta("cabin_glass"), "sedan_livery")
	decorate(car,livery)

static func decorate(car:Node3D,livery:int)->void:
	var part:=car.get_node_or_null("Horizon") as MeshInstance3D
	if not part:return
	var paint:Color=car.get_meta("body_color")
	ObjectValues.write(part, "lacquer",Vector4(paint.r,paint.g,paint.b,float(livery)))
