extends RefCounted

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

const STONE:=Color("aaa08c00")
const PALE:=Color("d9d0ba00")
const RED:=Color("b63f2680")
const BLUE:=Color("28606c80")
const LIGHT:=Color("ffe2a0ff")
const STEEL:=Color("30455780")
const PEARL:=Color("e7ded180")
const BRASS:=Color("efa94c80")
var quays := ShaderMaterial.new()
var current := ShaderMaterial.new()
var skiffs := ShaderMaterial.new()
var floating:=false
var decks := PackedFloat32Array()
var groups := {}
var mesh:=BoxMesh.new()

func build(city: Node3D) -> void:
	var bank:=Node3D.new()
	bank.name="River"
	city.add_child(bank)
	quays.shader=preload("res://scripts/quay.gdshader")
	quays.set_shader_parameter("stone",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	quays.set_shader_parameter("relief",preload("res://assets/materials/precast_concrete_wall_nor_gl.jpg"))
	current.shader=preload("res://scripts/river_water.gdshader")
	current.set_shader_parameter("ripples",preload("res://assets/materials/sea_field.png"))
	skiffs=quays.duplicate()
	skiffs.set_shader_parameter("afloat",true)
	_channel(bank)
	for side:float in [-1.,1.]:
		_edge(side)
	for z:float in SPANS:
		_bridge(z,city)
		if z>0:_bridge(-z,city)
	_bridge(NORTH,city)
	_bridge(SOUTH,city)
	for i in range(-5,7):
		# Stagger moorings, keeping all craft well clear of the piers.
		_landing(1.0 if i%2==0 else -1.0,24. if i==0 else 92.*i+9.,[RED,BLUE,BRASS][posmod(i,3)])
	_landing(-1.0,44.,BLUE)
	_landing(1.0,-30.,BRASS)
	for key:Vector2i in groups:
		var entries:Array=groups[key]
		var batch:=MultiMesh.new()
		batch.mesh=mesh
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.instance_count=entries.size()
		for i in entries.size():
			batch.set_instance_transform(i,entries[i][0])
			batch.set_instance_custom_data(i,entries[i][1])
		var draw:=MultiMeshInstance3D.new()
		draw.name="Reach_%s_%s"%[key.x,key.y]
		draw.multimesh=batch
		draw.material_override=skiffs if key.y==2 else quays
		if key.y>0:
			draw.visibility_range_end=188.0
			draw.visibility_range_end_margin=16.0
			draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bank.add_child(draw)
	groups.clear()

func weather(wet:bool) -> void:
	current.set_shader_parameter("storm",wet)
	quays.set_shader_parameter("storm",wet)
	skiffs.set_shader_parameter("storm",wet)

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

func _block(pos:Vector3,size:Vector3,color:Color,details:=false,axes:=Basis.IDENTITY) -> void:
	var batch:Array=groups.get_or_add(Vector2i(floori(pos.z/92.),2 if floating else int(details)),[])
	batch.append([Transform3D(axes.scaled_local(size),pos),color])

func _beam(a:Vector3,b:Vector3,width:float,h:float,color:Color,detail:=false) -> void:
	var x:=(b-a).normalized()
	var z:=x.cross(Vector3.UP if absf(x.y)<.99 else Vector3.FORWARD).normalized()
	_block((a+b)*.5,Vector3(a.distance_to(b)+minf(.06,width*.24),h,width),color,detail,Basis(x,z.cross(x),z))

func _upright(p:Vector3,width:float,h:float,col:Color,fine:=false) -> void:
	_block(p+Vector3.UP*(h*.5),Vector3(width,h,width),col,fine)

func _bank(side:float,z:float) -> Vector3:
	return Vector3(center(z)+side*half_width(z),0,z)

func _edge(side:float) -> void:
	for j in range(-632,632,2):
		var a:=_bank(side,j)
		var b:=_bank(side,j+2)
		var offset:=Vector3.RIGHT*side*.245
		var m:=(a+b)*.5
		var gap:=crossing(Vector2(m.x,m.z))
		_beam(a+offset-Vector3.UP*1.58,b+offset-Vector3.UP*1.58,.62,3.15,STONE)
		if gap<.94 or abs(j)>618:continue
		_beam(a,b,.59,.34,PALE)
		_beam(a+Vector3.UP*.84,b+Vector3.UP*.84,.084,.084,STEEL)
		_upright(a,.086,.87,STEEL)
		for y:float in [.36,.57]:
			_beam(a+Vector3.UP*y,b+Vector3.UP*y,.038,.038,BLUE,true)
		if j%12==0:
			_upright(a,.31,1.02,STONE)
			_upright(a+Vector3.UP*1.02,.36,.084,BRASS)
			_upright(a+Vector3.UP*1.11,.23,.28,LIGHT)
			_upright(a+Vector3.UP*1.39,.32,.09,STEEL)
			# Fender and rubbing strip on the water side of the quay.
			_upright(a-offset*.87-Vector3.UP*2.99,.27,2.86,STEEL,true)
			for y:float in [-1.9,-.68]:
				_upright(a-offset*.87+Vector3.UP*y,.29,.094,BRASS,true)
		if j%46==12 and gap>3.0:
			var foot:=a-offset
			for k:float in [-.25,.25]:
				_upright(foot+Vector3(0,-3,k),.04,3.2,BRASS,true)
			for step in 10:
				_block(foot-Vector3.UP*(.26*step),Vector3(.04,.043,.55),BRASS,true)

func _bridge(z:float,city:Node3D) -> void:
	decks.append(z)
	var ring:=absf(z)>590.0
	var span:=COAST if ring else WALK
	var cable:=z==0 or absf(z)==299.0
	var arch:=not ring and not cable and absf(z)!=115.0 and absf(z)!=483.0
	var enamel:=RED if cable else (PEARL if arch else BLUE)
	var base:=Vector3(AXIS,0,z)
	var tangent:=Vector3.RIGHT
	if ring:tangent.z=.121 if z>0.0 else .20
	var along:=tangent.normalized()
	# Box girders and a recessed soffit. The existing street shader
	# provides asphalt, painted lanes and wet patches on the upper slab.
	_beam(base-tangent*16.-Vector3.UP*.34,base+tangent*16.-Vector3.UP*.34,span*2.-.12,.59,STONE)
	for side:float in [-1.0,1.0]:
		var mid:=base+Vector3.BACK*(span-.18)*side
		var left:=mid-tangent*16.2
		var right:=mid+tangent*16.2
		_beam(left-Vector3.UP*.44,right-Vector3.UP*.44,.48,.88,STEEL)
		_beam(left-Vector3.UP*.78,right-Vector3.UP*.78,.52,.12,enamel)
		_beam(left,right,.48,.34,PALE)
		_beam(left+Vector3.UP*1.03,right+Vector3.UP*1.03,.115,.103,enamel)
		_beam(left+Vector3.UP*.52,right+Vector3.UP*.52,.076,.072,STEEL)
		for i in 25:
			var p:=left.lerp(right,i/24.)
			_upright(p,.087,1.04,STEEL)
			if i>0:
				_beam(p-tangent*1.35+Vector3.UP*.15,p+Vector3.UP*.51,.034,.043,BRASS,true)
				_beam(p-tangent*1.35-Vector3.UP*.75,p-Vector3.UP*.1,.12,.11,enamel,true)
		for end:float in [-1.,1.]:
			var foot:=mid+tangent*10.8*end
			_upright(foot-Vector3.UP*3.1,1.28,3.56,STONE)
			_upright(foot-Vector3.UP*1.25,1.59,.38,PALE)
			# Low curbs, railings and pylons stay outside the through lanes.
			var top:=10.8 if cable else 3.83
			var wide:=.81 if cable else .16
			_upright(foot,wide,top,enamel)
			_upright(foot,.93,.91,STONE)
			_upright(foot+Vector3.UP*.91,1.08,.22,PALE)
			for y:float in [top*.69,top-.15]:
				_upright(foot+Vector3.UP*y,wide+.12,.13,BRASS,true)
			_upright(foot+Vector3.UP*top,wide+.24,.36,LIGHT)
			_upright(foot+Vector3.UP*(top+.36),wide+.35,.14,STEEL)
			if cable:
				var peak:=foot+Vector3.UP*(top-.5)
				if side<0:
					_beam(peak,peak+Vector3.BACK*(span-.18)*2.0,.72,.66,RED)
					_beam(peak+Vector3.UP*.36,peak+Vector3.UP*.36+Vector3.BACK*(span-.18)*2.0,.43,.086,LIGHT)
				_beam(peak,mid+tangent*end*16.1+Vector3.UP*.22,.19,.18,STEEL)
				_beam(peak-Vector3.UP*2.72,peak+Vector3.BACK*side*-2.38,.47,.47,RED)
				city.register_camera_prop(city,foot+Vector3.UP*5.15,Vector3(.85,10.6,.85))
		if not arch and not cable:continue
		var radius:=10.8 if cable else 14.35
		var prev:=mid
		for i in 33:
			var u:=i/16.-1.
			var rise:=4.15+6.22*u*u if cable else .28+4.54*(1.-u*u)
			var point:=mid+Vector3.UP*rise+tangent*radius*u
			if i>0:
				_beam(prev,point,.20 if cable else .39,.22 if cable else .48,enamel)
				_beam(prev+Vector3.UP*.16,point+Vector3.UP*.16,.24 if cable else .44,.064,BRASS,true)
			if i%2==0:
				_upright(point+Vector3.UP*(.2 if cable else .27),.135,.13,LIGHT)
			if i%2==0 and rise>1.23:
				var foot:=point-Vector3.UP*(rise-1.02)
				_beam(foot,point,.047 if cable else .082,.06 if cable else .085,STEEL)
				_upright(foot,.119,.19,BRASS,true)
			prev=point


func _landing(side:float,z:float,paint:Color) -> void:
	const OAK:=Color("95563880")
	const TEAK:=Color("cb8c5680")
	const CORD:=Color("eed7a780")
	var wall:=_bank(side,z)
	var along:=(_bank(side,z+2)-_bank(side,z-2)).normalized()
	var out:=Vector3.UP.cross(along)*-side
	var frame:=Basis(Vector3.UP.cross(along),Vector3.UP,along)
	var dock:=wall+out*.96-Vector3.UP*2.29
	var hull:=dock+out*1.95-Vector3.UP*.38
	# Piles, timber decking and two brass mooring cleats.
	for i in range(-13,14):
		_block(dock+along*i*.22,Vector3(1.59,.12,.205),OAK if i%3 else TEAK,true,frame)
	for s:float in [-1.,1.]:
		var pile:=dock+along*s*2.68+out*.62
		_upright(pile-Vector3.UP*1.25,.19,1.77,STEEL,true)
		_upright(pile+Vector3.UP*.52,.21,.075,PEARL,true)
		_beam(pile+Vector3.UP*.29-along*.16,pile+Vector3.UP*.29+along*.16,.051,.065,BRASS,true)
		var ring:=hull-out*.68+along*s*1.55+Vector3.UP*.48
		var slack:=ring.lerp(pile,.52)-Vector3.UP*.08
		_beam(pile+Vector3.UP*.29,slack,.028,.028,CORD,true)
		_beam(slack,ring,.028,.028,CORD,true)
	for s:float in [-1.,1.]:
		var post:=dock+along*s*.25-out*.62
		_upright(post,.05,2.64,BRASS,true)
	for i in 9:
		var step:=dock+Vector3.UP*(i*.29)-out*.62
		_beam(step-along*.25,step+along*.25,.041,.048,BRASS,true)
	# A tapered, clinker-built tender with contrasting waterline and gunwale.
	floating=true
	var stations:=[Vector2(-2.23,.06),Vector2(-1.87,.46),Vector2(-1.30,.76),Vector2(-.34,.88),Vector2(.91,.86),Vector2(1.97,.69)]
	for i in range(1,stations.size()):
		var a:Vector2=stations[i-1]
		var b:Vector2=stations[i]
		var mid:Vector2=(a+b)*.5
		_block(hull+along*mid.x+Vector3.UP*.077,Vector3(mid.y*1.76,.27,b.x-a.x+.014),TEAK,true,frame)
		for s:float in [-1.,1.]:
			var left:=hull+along*a.x+out*s*a.y
			var right:=hull+along*b.x+out*s*b.y
			_beam(left+Vector3.UP*.13,right+Vector3.UP*.13,.115,.56,paint,true)
			_beam(left+Vector3.UP*.31,right+Vector3.UP*.31,.13,.058,PEARL,true)
			_beam(left+Vector3.UP*.43,right+Vector3.UP*.43,.155,.093,OAK,true)
			_beam(left+Vector3.UP*.487,right+Vector3.UP*.487,.114,.028,TEAK,true)
	for d:float in [-1.24,-.11,1.12]:
		_block(hull+along*d+Vector3.UP*.379,Vector3(1.54,.094,.31),OAK,true,frame)
		_block(hull+along*d+Vector3.UP*.43,Vector3(1.54,.02,.293),TEAK,true,frame)
	_block(hull+along*1.97+Vector3.UP*.14,Vector3(1.48,.61,.13),paint,true,frame)
	_block(hull+along*2.12+Vector3.UP*.22,Vector3(.22,.87,.22),STEEL,true,frame)
	_block(hull+along*2.09+Vector3.UP*.65,Vector3(.42,.36,.46),PEARL,true,frame)
	_block(hull+along*2.09+Vector3.UP*.6,Vector3(.44,.11,.47),RED,true,frame)
	for s:float in [-1.,1.]:
		var end:=hull+along*.21+Vector3.UP*.53
		_beam(end-out*s*.40-along*1.23,end+out*s*.39+along*.94,.05,.05,TEAK,true)
		_beam(end+out*s*.39+along*.94,end+out*s*.57+along*1.42,.15,.052,paint,true)
		_upright(hull+out*.91+along*s*.75,.17,.39,PEARL,true)
	floating=false

