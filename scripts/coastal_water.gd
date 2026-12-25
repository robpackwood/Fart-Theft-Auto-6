extends RefCounted

# Narrow rings resolve the surf up close. Every sector shares its edge
# vertices with the next one, and each can be culled independently.
const SECTORS:=48
const SEGMENTS:=80
const RINGS:=83
var shipping:=preload("res://scripts/harbor_traffic.gd").new()
var moorings:ShaderMaterial
var material:=ShaderMaterial.new()
var sea_root:Node3D
var last_storm:=false
var tracked:=false

# Thin out offshore triangles at distance. Fan the last column into
# *all* of the boundary vertices so neighbouring LODs never crack,
# even when the wave shader displaces the shared edge.
func _coarse(step:int)->PackedInt32Array:
	var idx:=PackedInt32Array()
	var stride:=RINGS+1
	for i in range(0,SEGMENTS,step):
		var next:=mini(i+step,SEGMENTS)
		for j in range(0,RINGS,step):
			var end:=mini(j+step,RINGS)
			var a:=i*stride+j
			var b:=next*stride+j
			var width:=end-j
			if i==0:
				for k in width:idx.append_array([a+k,a+k+1,b])
			else:idx.append_array([a,a+width,b])
			if next==SEGMENTS:
				for k in width:idx.append_array([b+k,a+width,b+k+1])
			else:idx.append_array([b,a+width,b+width])
	return idx

# ∇depth is normal to the beach and evaluates to 1 along the
# displacement used for each metre of depth. Both meshes share it.
static func depth_gradient(island:RefCounted,angle:float,axis:Vector2)->Vector2:
	var tangent:Vector2=island.shore(angle+.0008)-island.shore(angle-.0008)
	var outward:=Vector2(tangent.y,-tangent.x)
	return outward/outward.dot(axis)

func build(root:Node3D,island:RefCounted)->void:
	sea_root=Node3D.new()
	sea_root.name="OpenOcean"
	root.add_child(sea_root)
	material.shader=preload("res://scripts/open_ocean.gdshader")
	material.set_shader_parameter("ship_wake",preload("res://assets/detail/ship_wake.res"))
	material.set_shader_parameter("hulls",preload("res://assets/detail/hulls_volume.res"))
	material.set_shader_parameter("swash",preload("res://assets/detail/swash.res"))
	material.set_shader_parameter("wind_sea",preload("res://assets/detail/wind_sea.res"))
	material.set_shader_parameter("shoal",preload("res://assets/materials/shoal.res"))
	material.set_shader_parameter("spindrift",preload("res://assets/materials/spindrift.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("impacts",load("res://assets/detail/capillary_wave.res"))
		material.set_shader_parameter("caustics",load("res://assets/detail/sun_pool.res"))
		material.set_shader_parameter("breakup",load("res://assets/detail/sea_lace.res"))
	material.set_shader_parameter("water_detail",preload("res://assets/materials/sea_field.png"))
	shipping.prepare(root,island,material)
	var stride:=RINGS+1
	var index:=PackedInt32Array()
	index.resize(6*RINGS*SEGMENTS)
	for i in SEGMENTS:
		for j in RINGS:
			var a:=i*stride+j
			var n:=(i*RINGS+j)*6
			index[n]=a
			index[n+1]=a+1
			index[n+2]=a+stride
			index[n+3]=a+stride
			index[n+4]=a+1
			index[n+5]=a+stride+1
	var levels:={.093:_coarse(3),.265:_coarse(8)}
	var distance_band:=PackedFloat32Array()
	for j in stride:
		var d:=j*.50-5.
		if j>46:d+=pow(j-46,2.)*.093
		if j>70:d+=pow(j-70,3.)*1.35
		distance_band.append(d)
	var points:=PackedVector3Array()
	var uv:=PackedVector2Array()
	points.resize((SEGMENTS+1)*stride)
	uv.resize(points.size())
	var slope:=PackedVector2Array()
	slope.resize(points.size())
	for sector in SECTORS:
		for i in SEGMENTS+1:
			var idx:=sector*SEGMENTS+i
			var angle:=TAU*(idx%(SECTORS*SEGMENTS))/float(SECTORS*SEGMENTS)
			var edge:Vector2=island.shore(angle)
			# The coast is defined in ellipse space. One unit of depth is
			# therefore a different number of metres on each bearing.
			var axis:=Vector2.from_angle(angle)
			axis/=700.*(axis/Vector2(834.,667.)).length()
			var gradient:=depth_gradient(island,angle,axis)
			for j in stride:
				var d:=distance_band[j]
				slope[i*stride+j]=gradient
				var p:=edge+axis*d
				points[i*stride+j]=Vector3(p.x,0,p.y)
				uv[i*stride+j]=Vector2(idx,d)
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_TEX_UV2]=slope
		data[Mesh.ARRAY_INDEX]=index
		var piece:=MeshInstance3D.new()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],levels)
		piece.mesh=mesh
		piece.material_override=material
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.extra_cull_margin=3.5
		piece.name="Breakers%d"%sector
		sea_root.add_child(piece)

func weather(storm:bool)->void:
	if last_storm==storm:return
	last_storm=storm
	material.set_shader_parameter("storm",storm)
	shipping.weather(storm)
	if moorings:moorings.set_shader_parameter("storm",storm)

func track(game:Node3D)->void:
	if not sea_root:return
	var eye:Vector3=game.camera.position
	var coast:float=game.city.island.inland(Vector2(eye.x,eye.z))
	shipping.track(eye,coast,game.game_time)
	game.immersion.ambience(game,coast)
	var by_river:=absf(eye.x-138.)<72.
	var splash:bool=game.immersion.active
	var near:bool=coast<90. or by_river or splash
	if not near and not tracked:return
	tracked=near
	if near:shipping.spray.set_shader_parameter("breeze",Vector2(game.wind.x,game.wind.z))
	var car:Node3D=game.current_car if near else null
	var frame:=Vector4.ZERO
	var tint:=Vector4.ZERO
	var hull:=Vector4.ZERO
	var pulse:=Vector4.ZERO
	var drift:=Vector4.ZERO
	if car:
		var col:Color=car.get_meta("body_color",Color("35739d"))
		frame=Vector4(car.position.x,car.position.y,car.position.z,1.)
		var across:=car.basis.x
		tint=Vector4(col.r,col.g,col.b,1.)
		hull=Vector4(across.x,across.z,2.26*float(car.get_meta("length_ratio",1.)),1.58 if car.has_meta("wagon") else 1.32)
	if splash:
		var entry:Vector3=game.immersion.contact
		pulse=Vector4(entry.x,entry.z,game.immersion.wet_age,game.immersion.force)
		drift=Vector4(game.immersion.direction.x,game.immersion.direction.z,game.immersion.distance_m,1.)
	for water:ShaderMaterial in [material,game.city.island.river.current]:
		water.set_shader_parameter("water_vehicle",frame)
		water.set_shader_parameter("water_hull",hull)
		water.set_shader_parameter("water_tint",tint)
		water.set_shader_parameter("water_strike",pulse)
		water.set_shader_parameter("water_drift",drift)
