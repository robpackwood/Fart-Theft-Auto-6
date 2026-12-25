extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# The two quays are bounded by the existing north/south avenues. Intersections
# between the bridge approaches become T junctions with a continuous promenade.
const AXIS := 138.0
const SPANS := [0.0,69.0,115.0,207.0,299.0,391.0,483.0,575.0]
const WALK := 6.3
const COAST := 7.3
const NORTH := -605.62
const SOUTH := 602.93
const WIDTH := 39.0

static func center(z: float) -> float:
	return AXIS+1.94*sin(z*0.032)+1.17*sin(z*0.056+0.28)

static func half_width(z: float) -> float:
	return 11.45+1.12*sin(z*.041+.51)+.94*cos(z*.019-.41)

static func coast_z(x:float, south:bool) -> float:
	var d:=x-AXIS
	return SOUTH+.121*d+.00181*d*d if south else NORTH+.2*d-.00243*d*d

static func crossing(p:Vector2) -> float:
	# Negative on the deck. The coast road follows the two mouths.
	var a := absf(p.y)
	if a>590.0:
		return absf(p.y-coast_z(p.x,p.y>0.0))-COAST
	if a<92.0:return minf(a,absf(a-69.0))-WALK
	return absf(fposmod(a-69.0,92.0)-46.0)-WALK

static func on_bridge(p:Vector2) -> bool:
	return absf(p.x-AXIS)<18.0 and crossing(p)<=0.0

static func water_depth(p:Vector2)->float:
	if absf(p.x-AXIS)>17. or absf(p.y)>647. or crossing(p)<=.0:return -100.
	return half_width(p.y)-absf(p.x-center(p.y))

static func level(z:float)->float:
	return lerpf(-2.67,-.074,smoothstep(612.,637.,absf(z)))

static func blocks(p:Vector2,r:float,entering_water:=false) -> bool:
	if absf(p.x-AXIS)>19.0+r:return false
	var edge:=crossing(p)
	var offset:=absf(p.x-AXIS)
	# Railings continue along the approaches beyond the river wall.
	if offset<16.2+r and absf(edge+.18)<r+.23:return true
	if absf(offset-10.8)<r+.56 and absf(edge+.18)<r+.56:return true
	if entering_water and edge>r+.52:return false
	return absf(p.x-center(p.y))<half_width(p.y)+r+.39 and edge>-r+.01

const RED:=Color("b63f2680")
const BLUE:=Color("28606c80")
const PEARL:=Color("e7ded180")
const BRASS:=Color("efa94c80")
const BRIDGES:=preload("res://assets/detail/crossings.res")
var steelwork:=ShaderMaterial.new()
var panel:=QuadMesh.new()
var infill:=ShaderMaterial.new()
var wire:=QuadMesh.new()
var hanger:=ShaderMaterial.new()
var quays := ShaderMaterial.new()
var current := ShaderMaterial.new()
var walk:=preload("res://scripts/river_walk.gd").new()
var decks := PackedFloat32Array()
var groups := {}
var mesh:=BoxMesh.new()

func fit_steelwork()->void:
	wire.size=Vector2.ONE
	wire.center_offset=Vector3.UP*.5
	hanger.shader=preload("res://scripts/bridge_wire.gdshader")
	panel.size=Vector2(2.7,.84)
	panel.center_offset=Vector3.UP*.57
	infill.shader=preload("res://scripts/bridge_fan.gdshader")
	infill.set_shader_parameter("iron",preload("res://assets/detail/fanlight.res"))
	steelwork.shader=preload("res://scripts/bridge_metal.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		steelwork.set_shader_parameter("steel_cable",load("res://assets/detail/wire_rope.res"))
		steelwork.set_shader_parameter("rail_mill",load("res://assets/detail/mill_scale.res"))
	const Finish:=preload("res://scripts/surface_library.gd")
	Finish.stone(steelwork)
	Finish.metal(steelwork)

func build(city: Node3D) -> void:
	var bank:=Node3D.new()
	bank.name="River"
	city.add_child(bank)
	fit_steelwork()
	const Finish:=preload("res://scripts/surface_library.gd")
	quays.shader=preload("res://scripts/quay.gdshader")
	Finish.stone(quays)
	quays.set_shader_parameter("stone",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		quays.set_shader_parameter("shore_life",load("res://assets/detail/tidemark.res"))
	quays.set_shader_parameter("relief",preload("res://assets/materials/precast_concrete_wall_nor_gl.jpg"))
	current.shader=preload("res://scripts/river_water.gdshader")
	current.set_shader_parameter("shoal",preload("res://assets/materials/shoal.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		current.set_shader_parameter("caustics",load("res://assets/detail/sun_pool.res"))
		current.set_shader_parameter("breakup",load("res://assets/detail/sea_lace.res"))
	current.set_shader_parameter("ripples",preload("res://assets/materials/sea_field.png"))
	_channel(bank)
	for z:float in SPANS:
		_bridge(z,city,bank)
		if z>0:_bridge(-z,city,bank)
	_bridge(NORTH,city,bank)
	_bridge(SOUTH,city,bank)
	for i in range(-5,7):
		# Stagger moorings, keeping all craft well clear of the piers.
		_landing(bank,1.0 if i%2==0 else -1.0,24. if i==0 else 92.*i+9.,[RED,BLUE,BRASS][posmod(i,3)])
	_landing(bank,-1.0,44.,BLUE)
	_landing(bank,1.0,-30.,BRASS)
	for side:float in [-1.,1.]:
		_edge(side)
	walk.assemble(bank)
	for key:int in groups:
		var entries:Array=groups[key]
		var batch:=MultiMesh.new()
		batch.mesh=mesh
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.instance_count=entries.size()
		for i in entries.size():
			batch.set_instance_transform(i,entries[i])
		var draw:=MultiMeshInstance3D.new()
		draw.name="Reach_%s"%key
		draw.multimesh=batch
		draw.material_override=quays
		bank.add_child(draw)
	groups.clear()

func weather(wet:bool) -> void:
	current.set_shader_parameter("storm",wet)
	quays.set_shader_parameter("storm",wet)
	steelwork.set_shader_parameter("storm",wet)
	walk.finish.set_shader_parameter("storm",wet)

func _channel(parent:Node3D) -> void:
	var v:=PackedVector3Array()
	var ix:=PackedInt32Array()
	const ACROSS := 20
	# The channel is recessed inland. Its last few metres rise to meet
	# the ocean beyond the concrete abutments of the coast roads.
	for i in 1641:
		var z:=float(i-820)*.8
		for k in ACROSS+1:
			var r:=(k*2.0/ACROSS-1.0)*(half_width(z)+.43)
			var x:=center(z)+r
			var floor_y:=level(z)
			v.append(Vector3(x,floor_y,z))
			if i>0 and k>0:
				var b:=v.size()-1
				var a:=b-1-ACROSS
				ix.append_array(PackedInt32Array([a-1,a,b,a-1,b,b-1]))
	var slots:=[]
	slots.resize(Mesh.ARRAY_MAX)
	slots[Mesh.ARRAY_VERTEX]=v
	slots[Mesh.ARRAY_INDEX]=ix
	var channel:=ArrayMesh.new()
	channel.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,slots)
	var water:=MeshInstance3D.new()
	water.name="Current"
	water.mesh=channel
	water.material_override=current
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.extra_cull_margin=.25
	parent.add_child(water)

func _slab(pos:Vector3,size:Vector3,axes:Basis) -> void:
	var batch:Array=groups.get_or_add(floori(pos.z/92.),[])
	batch.append(Transform3D(axes.scaled_local(size),pos))

func _bank(side:float,z:float) -> Vector3:
	return Vector3(center(z)+side*half_width(z),0,z)

func _edge(side:float) -> void:
	for j in range(-632,632,2):
		var a:=_bank(side,j)
		var b:=_bank(side,j+2)
		var offset:=Vector3.RIGHT*side*.245
		var m:=(a+b)*.5
		var gap:=crossing(Vector2(m.x,m.z))
		var tangent:=(b-a).normalized()
		var frame:=Basis(tangent,Vector3.UP,tangent.cross(Vector3.UP))
		_slab(m+offset-Vector3.UP*1.58,Vector3(a.distance_to(b)+.06,3.15,.62),frame)
		if gap<.94 or abs(j)>618:continue
		walk.section(a,b,side,j,gap)

func _mount(bank:Node3D,key:String,poses:Array,paint:Color)->void:
	var source:ArrayMesh=BRIDGES.get_meta(key)
	var batch:=MultiMesh.new()
	batch.mesh=source
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.instance_count=poses.size()
	for i in poses.size():batch.set_instance_transform(i,poses[i])
	var model:=MultiMeshInstance3D.new()
	model.name=key
	model.multimesh=batch
	model.material_override=steelwork
	ObjectValues.write(model, "route_paint",Vector3(paint.r,paint.g,paint.b))
	bank.add_child(model)
	preload("res://scripts/rail_civil.gd").shadow(model,source,poses)
	if key=="Rail":
		# Reuse the curved coast poses. The posts and their shadows stay
		# solid. One additional batch handles all 24 bays on this bridge.
		var inserts:=MultiMesh.new()
		inserts.mesh=panel
		inserts.transform_format=MultiMesh.TRANSFORM_3D
		inserts.instance_count=poses.size()
		for i in poses.size():inserts.set_instance_transform(i,poses[i])
		var fan:=MultiMeshInstance3D.new()
		fan.name="Pickets"
		fan.multimesh=inserts
		fan.material_override=infill
		fan.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(fan)
	elif source.has_meta("seats"):
		var seats:PackedVector2Array=source.get_meta("seats")
		var rows:=MultiMesh.new()
		rows.transform_format=MultiMesh.TRANSFORM_3D
		rows.use_custom_data=true
		rows.mesh=wire
		rows.instance_count=poses.size()*seats.size()
		var i:=0
		var cable:=key=="Suspension"
		for frame:Transform3D in poses:
			for at in seats:
				var length_m:=at.y-1.012
				var axis:=Basis.from_scale(Vector3(1.,length_m,1.))
				rows.set_instance_transform(i,frame*Transform3D(axis,Vector3(at.x,1.012,.0)))
				rows.set_instance_custom_data(i,Color(.023,.055,0.) if cable else Color(.028,.108,0.))
				i+=1
		var rods:=MultiMeshInstance3D.new()
		rods.name="Hangers"
		rods.multimesh=rows
		rods.material_override=hanger
		rods.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(rods)

static func _axis(z:float,x:float)->float:
	return coast_z(AXIS+x,z>0.)-z if absf(z)>590. else .0

# Interpolate the coastal polynomial in short bays. The deck and
# parapet use the same centreline as crossing() and the road shader.
func _bridge(z:float,city:Node3D,bank:Node3D)->void:
	decks.append(z)
	var span:=COAST if absf(z)>590. else WALK
	var cable:=z==0 or absf(z)==299.0
	var arch:=span==WALK and not cable and absf(z)!=115.0 and absf(z)!=483.0
	var paint:=RED if cable else (PEARL if arch else BLUE)
	var base:=Vector3(AXIS,0,z)
	var crossing_root:=Node3D.new()
	crossing_root.name="Bridge"+str(decks.size())
	crossing_root.position=base
	bank.add_child(crossing_root)
	var rails:=[]
	var feet:=[]
	var crown:=[]
	var portals:=[]
	var undersides:=[]
	for i in 12:
		var x:=-16.2+2.7*i
		var a:=_axis(z,x)
		var b:=_axis(z,x+2.7)
		# A shear keeps adjacent end faces flush through the bend.
		var frame:=Basis(Vector3(1.,0.,(b-a)/2.7),Vector3.UP,Vector3.BACK)
		var center:=Vector3(x+1.35,0.,(a+b)*.5)
		var slab:=Vector3(2.708,.59,span*2.-.12)
		var at:=base+center-Vector3.UP*.34
		city.shelters.add(&"Bridge",AABB(at-slab*.5,slab),frame.x.z)
		_slab(at,slab,frame)
		for side:float in [-1.,1.]:
			rails.append(Transform3D(frame,center+Vector3.BACK*(span-.18)*side))
		if i%2==0:
			var last:=_axis(z,x+5.4)
			frame.x.z=(last-a)/5.4
			frame.z.z=(span-.18)/6.12
			for side:float in [-1.,1.]:
				undersides.append(Transform3D(frame,Vector3(x+2.7,0,(a+last)*.5+side*(span-.18)*.5)))
	for side:float in [-1.,1.]:
		var mid:=Vector3.BACK*(span-.18)*side
		crown.append(Transform3D(Basis.IDENTITY,mid))
		var last:=base+mid+Vector3(16.2,0,_axis(z,16.2))
		_slab(last+Vector3.UP*.5245,Vector3(.088,1.049,.088),Basis.IDENTITY)
		for end:float in [-1.,1.]:
			var x:=10.8*end
			var foot:=mid+Vector3(x,0.,_axis(z,x))
			feet.append(Transform3D(Basis.IDENTITY,foot))
			if cable:
				if side<.0:portals.append(Transform3D(Basis(Vector3.UP,PI*.5),Vector3.RIGHT*x))
				city.register_camera_prop(city,base+foot+Vector3.UP*5.15,Vector3(.85,10.6,.85))
	_mount(crossing_root,"Rail",rails,paint)
	_mount(crossing_root,"Soffit",undersides,paint)
	_mount(crossing_root,"Cutwater",feet,paint)
	_mount(crossing_root,"Tower" if cable else "Lantern",feet,paint)
	if cable:_mount(crossing_root,"Lintel",portals,paint)
	if cable or arch:_mount(crossing_root,"Suspension" if cable else "Arch",crown,paint)

func _landing(bank:Node3D,side:float,z:float,paint:Color) -> void:
	var along:=(_bank(side,z+2)-_bank(side,z-2)).normalized()
	walk.landing(bank,_bank(side,z),along,side,paint)
