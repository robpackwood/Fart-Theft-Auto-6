extends RefCounted

# The outlying blocks are large enough to share street furniture. Keep
# one multimesh per model per sector rather than a scene per storefront.
enum { KERB, LAMP, CANVAS, SHOP, POOL, JOINERY, STEP, OPEN_SHOP, OPEN_JOINERY }
const Relief := preload("res://scripts/relief.gd")
const REACH := [209.0, 312.0, 261.0, 334.0, 198.0, 174.0, 205.0, 334.,174.]
const NAMES := ["Curb", "Streetlights", "Awnings", "Shopfronts", "LightPools", "Doorcases", "Stoops","Shopfronts_Open","Doorcases_Open"]
const INK := Color("263339")
const ALLOY := Color("889699")
const BRASS := Color("c79750")
const LIGHT := Color("ffe3aa00")
const LETTERS := Color("ffffff33")
const STRIPE := Color("ffffff66")
const BRAND := Color("ffffff99")
const CEMENT := Color("ccc4bacc")
const PAINT := [Color("932e28"), Color("165951"), Color("194869"), Color("853d41"),
	Color("41334f"), Color("954e20"), Color("25624b"), Color("2c3640")]

var _directory: RefCounted
var _sectors := {}
var _surface: SurfaceTool
var _index := 0

# Include the shop number in the parcel's glazing, using the very same
# roll as the marquee. No second random sequence or per-frame lookup.
static func frontage_bit(normal:Vector2) -> int:
	if normal.x>.5:return 1
	if normal.x<-.5:return 2
	return 4 if normal.y>.5 else 8

# Atlas order. One signed facade per shop, including corner buildings.
# The third component selects the street facing, clockwise from east.
const SHOPS:=[
	Vector3i(-1,5,0),Vector3i(0,6,2),Vector3i(-3,5,2),Vector3i(-7,1,3),
	Vector3i(-6,1,3),Vector3i(-2,5,3),Vector3i(3,5,3),Vector3i(4,5,3),
	Vector3i(0,-11,2),Vector3i(7,-1,2),Vector3i(0,-6,2),Vector3i(2,5,0),
	Vector3i(-7,-2,1),Vector3i(-1,-7,0),Vector3i(-1,7,0),Vector3i(0,-7,2),
	Vector3i(-1,-6,0),Vector3i(9,-1,2),Vector3i(2,-6,1),Vector3i(2,6,1),
	Vector3i(-9,-2,0),Vector3i(4,-7,3),Vector3i(-6,3,0),Vector3i(1,7,3)]
const FACING:=[Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]

func build(city: Node3D) -> Dictionary:
	var labels := {}
	var signed_lots:={}
	for id in SHOPS.size():
		var p:Vector3i=SHOPS[id]
		signed_lots[Vector2i(p.x,p.y)]=id
	_directory = city.directory
	var island = city.island
	var models: Array[Mesh] = [_curb(), _lamp(), _awning(), _display(true), PlaneMesh.new(), _doorcase(true), _step(),_display(true),_doorcase(true)]
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scripts/island_streets.gdshader")
	finish.set_shader_parameter("lettering", preload("res://assets/island_signs.res"))
	finish.set_shader_parameter("stone", preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 734518
	for tile: Vector2i in island.lots:
		var residential:bool=island.suburbs.houses.has(tile)
		var bounds: Rect2 = island.lots[tile]
		var center := bounds.get_center()
		var name_id:int=signed_lots.get(tile,rng.randi_range(0,23))
		labels[tile] = name_id*16
		var color := Color(PAINT[name_id % PAINT.size()], float(name_id)/23.0)
		var main:=rng.randi_range(0,1)
		if signed_lots.has(tile):
			var face:Vector2=FACING[SHOPS[name_id].z]
			_sign(center,face,bounds.size[0 if face.x else 1]*.5,color,name_id)
			labels[tile] |= frontage_bit(face)
		var side := Vector2(1 if tile.x%2==0 else -1, 1 if tile.y%2==0 else -1)
		var block := center - side*11.22
		for axis in 2:
			var normal := Vector2(side.x, 0) if axis==0 else Vector2(0, side.y)
			var across := Vector2(0, side.y) if axis==0 else Vector2(side.x, 0)
			var half := bounds.size[axis]*0.5
			# Shop signs clear all doorway and street-level navigation. A
			# separate RNG avoids shifting mission locations or traffic.
			var business := rng.randf()
			if not residential and not signed_lots.has(tile) and business < 0.21:
				_stamp(CANVAS, center+normal*half, normal, color, Vector3(1.21,1,1), half)
			var avenue := absf(block[axis]) < 0.05
			var crosses := absf(block[1-axis]) < 0.05
			var start := 6.94 if crosses else 0.0
			var end := 16.06
			var along := (start+end)*0.5
			var edge := block + normal*18.49 + across*along
			if island.Avenues.distance_to_road(edge)<13.5: continue
			# Recess the two kerbs that bracket an alley mouth. Keep the
			# original pole locations so lamps stay outside the driveway.
			if island.courts.blocks.has(Vector2i((block/46.).round())):start=3.26
			_stamp(KERB, edge+across*((start+end)*.5-along), normal, Color.WHITE, Vector3(end-start,1,1))
			if avenue:
				_stamp(KERB, block+normal*4.51+across*along, -normal, Color.WHITE, Vector3(end-start,1,1))
			# Poles sit in the furniture strip beyond the outer road
			# paint, clear of zebra crossings and the circular highway.
			if axis == main or avenue:
				var support := edge - normal*0.39
				var facing := normal
				if avenue and block[1-axis] != 0:
					support = block + normal*4.89 + across*along
					facing = -normal
				if island.inland(support) > 52.0:
					_stamp(LAMP, support, facing, color)
					_stamp(POOL, support + facing*2.81, facing, color, Vector3(3.53,1,3.03))
	# Follow the shoulder in short chords. Leave the ramps and the
	# original straight curbs free at each crossing.
	var roads:=preload("res://scripts/avenues.gd")
	for id in roads.ROUTES.size():
		var pieces:=roundi(absf(roads.ROUTES[id].y)/3.3)
		for j in pieces:
			var a:=roads.at(id,float(j)/pieces)
			var b:=roads.at(id,float(j+1)/pieces)
			var n:Vector2=(b-a).normalized().orthogonal()
			for side:float in [-1.,1.]:
				var facing:Vector2=n*side
				var edge:Vector2=(a+b)*.5-facing*4.57
				if roads.distance_to_grid(edge)<6.35:continue
				_stamp(KERB,edge,facing,Color.WHITE,Vector3(a.distance_to(b)+.06,1,1))
				if j%7!=(2 if side<0. else 5):continue
				var post:Vector2=edge-facing*.43
				_stamp(LAMP,post,facing,Color(PAINT[id],.25))
				_stamp(POOL,post+facing*2.81,facing,Color.WHITE,Vector3(3.53,1,3.03))
	var root := Node3D.new()
	root.name = "IslandStreets"
	city.add_child(root)
	var pools := Node3D.new()
	pools.name = "NightLighting"
	pools.visible = city.night
	root.add_child(pools)
	city.time_changed.connect(pools.set_visible)
	var openings:Dictionary=city.shopfronts.open_delis(city)
	for key: Vector2i in _sectors:
		var group: Dictionary = _sectors[key]
		for kind in [JOINERY,SHOP]:
			if not group.has(kind):continue
			var original:Array=group[kind]
			for j in range(original.size()-1,-1,-1):
				var at:Vector3=original[j][0].origin
				if openings.has(Vector2i((Vector2(at.x,at.z)*100.).round())):
					group.get_or_add(OPEN_SHOP if kind==SHOP else OPEN_JOINERY,[]).append(original.pop_at(j))
			if original.is_empty():group.erase(kind)
		for kind: int in group:
			var elements: Array = group[kind]
			var batch := MultiMesh.new()
			batch.mesh = models[kind]
			batch.transform_format = MultiMesh.TRANSFORM_3D
			# Compatibility multiplies vertex paint by the instance tint.
			# Set it explicitly so the material tags in alpha survive too.
			batch.use_colors = true
			batch.use_custom_data = true
			batch.instance_count = elements.size()
			var shape := batch.mesh.get_aabb()
			var bounds: AABB = elements[0][0] * shape
			for i in elements.size():
				var pose: Transform3D = elements[i][0]
				batch.set_instance_transform(i, pose)
				bounds = bounds.merge(pose * shape)
				if kind in [SHOP,JOINERY,CANVAS,STEP]:_directory.track(batch,i,pose)
				batch.set_instance_color(i, Color.WHITE)
				batch.set_instance_custom_data(i, elements[i][1])
			var draw := MultiMeshInstance3D.new()
			draw.name = "%s_%s_%s"%[NAMES[kind], key.x, key.y]
			draw.multimesh = batch
			draw.material_override = city.lamp_pool_material if kind == POOL else finish
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Visibility distance is measured to the whole batch's center.
			# Preserve the intended reach from the nearest curb or lamp.
			draw.visibility_range_end_margin = 12.0
			draw.visibility_range_end = REACH[kind] + 0.5 * bounds.size.length() + draw.visibility_range_end_margin
			(pools if kind == POOL else root).add_child(draw)
	_sectors.clear()
	return labels

func _sign(center: Vector2, outward: Vector2, half: float, color: Color, name_id: int) -> void:
	var at := center + outward * half
	_directory.on_island(name_id,at,outward)
	_stamp(SHOP, at, outward, color, Vector3.ONE, half)
	_stamp(JOINERY, at, outward, color, Vector3.ONE, half)
	var drop := Relief.altitude(center) - Relief.altitude(at)
	if drop > 0.035:
		# On the downhill side continue the doorstep into the foundation.
		# The walkable verge is at least a metre wide on every parcel.
		var depth := minf(0.79, drop * 1.18)
		_stamp(STEP, at, outward, color, Vector3(1,drop+0.18,depth), half)
	if name_id % 4 != 1:
		_stamp(CANVAS, at, outward, color, Vector3(1.11 if name_id%2 else 0.91, 1, 1), half)

func _stamp(kind: int, at: Vector2, outward: Vector2, tint: Color, scale := Vector3.ONE, wall_offset := 0.0) -> void:
	var sector := Vector2i((at/92.0).floor())
	var group: Dictionary = _sectors.get_or_add(sector, {})
	var elements: Array = group.get_or_add(kind, [])
	var orientation := Basis(Vector3.UP, atan2(outward.x,outward.y))
	var center := Vector3(at.x,-0.009 if kind == POOL else 0.0,at.y)
	# Wall fittings are level with the parcel. Road furniture follows the slope.
	center.y += Relief.altitude(at - outward * wall_offset)
	if kind==KERB or kind==POOL:
		orientation=Relief.tangent(atan2(outward.x,outward.y),Relief.gradient(at))
		if kind==POOL:center.y+=0.013
	elements.append([Transform3D(orientation * Basis.from_scale(scale),center),tint])

func _begin() -> void:
	_surface = SurfaceTool.new()
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index = 0

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_surface.set_normal((c-a).cross(b-a).normalized())
	_surface.set_color(tint)
	var points := [a,b,c,d]
	var uv := [Vector2.DOWN, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]
	for i in 4:
		_surface.set_uv(uv[i])
		_surface.add_vertex(points[i])
	for i: int in [0,1,2,2,3,0]:
		_surface.add_index(i+_index)
	_index += 4

func _box(at: Vector3, size: Vector3, tint: Color, angle := 0.0) -> void:
	var x := Vector3.RIGHT * 0.5 * size.x
	var y := Vector3(0,cos(angle),sin(angle))*0.5*size.y
	var z := Vector3(0,-sin(angle),cos(angle))*0.5*size.z
	for s: float in [-1.0,1.0]:
		var p := at + z*s
		_quad(p-x*s-y,p-x*s+y,p+x*s+y,p+x*s-y,tint)
		p = at + y*s
		_quad(p-x-z*s,p-x+z*s,p+x+z*s,p+x-z*s,tint)
		p = at + x*s
		_quad(p+z*s-y,p+z*s+y,p-z*s+y,p-z*s-y,tint)

func _curb() -> ArrayMesh:
	_begin()
	# A low bevel and flared ends retain the existing walkable terrain.
	# Variable-width ramps stay clear of the 1.3 m zebra crossings.
	var outline := [Vector2(-0.18,-0.028),Vector2(-0.117,0.087),
		Vector2(0.077,0.087),Vector2(0.126,0.044),Vector2(0.126,-0.036)]
	for i in 4:
		for j in 3:
			var u: float = [-0.5,-0.456,0.456][j]
			var v: float = [-0.456,0.456,0.5][j]
			var du := -0.096 if j==0 else 0.0
			var dv := -0.096 if j==2 else 0.0
			var p: Vector2 = outline[i]
			var q: Vector2 = outline[i+1]
			_quad(Vector3(u,q.y+du,q.x),Vector3(u,p.y+du,p.x),
				Vector3(v,p.y+dv,p.x),Vector3(v,q.y+dv,q.x),CEMENT)
	return _surface.commit()

func _display(walk_in:=false) -> ArrayMesh:
	_begin()
	# Inset enamel lettering beneath the balcony slab. The border catches
	# the sun while the canopy below leaves both lines of text exposed.
	_box(Vector3(0,2.715,0.365),Vector3(5.357,0.842,0.668),INK)
	_quad(Vector3(-2.611,2.323,0.718),Vector3(-2.611,3.107,0.718),
		Vector3(2.611,3.107,0.718),Vector3(2.611,2.323,0.718),LETTERS)
	for s: float in [-1.0,1.0]:
		_box(Vector3(0,2.715+s*0.399,0.715),Vector3(5.315,0.034,0.062),BRASS)
		_box(Vector3(s*2.637,2.715,0.715),Vector3(0.038,0.818,0.062),BRASS)
		_box(Vector3(s*0.854,1.143,0.099),Vector3(0.119,2.30,0.163),INK)
		if walk_in:continue
		_box(Vector3(s*0.163,1.098,0.217),Vector3(0.044,0.564,0.058),BRASS)
		_box(Vector3(s*0.419,0.266,0.116),Vector3(0.717,0.203,0.105),BRAND)
	if not walk_in:_box(Vector3(0,1.166,0.126),Vector3(0.06,2.29,0.116),INK)
	_box(Vector3(0,0.072,0.176),Vector3(1.913,0.142,0.359),CEMENT)
	return _surface.commit()

func _step() -> ArrayMesh:
	_begin()
	for i in 5:
		_box(Vector3(0,-0.65-i*0.195,0.218+i*0.186),Vector3(1.997,1.301,0.421),CEMENT)
	return _surface.commit()

func _doorcase(walk_in:=false) -> ArrayMesh:
	_begin()
	# Close details use a short separate batch so the enamel letters
	# and their backing can remain visible several blocks farther away.
	for s: float in [-1.0,1.0]:
		var x := 1.046*s
		_box(Vector3(x,1.142,0.155),Vector3(0.282,2.245,0.262),BRAND)
		_box(Vector3(x,0.247,0.172),Vector3(0.361,0.42,0.314),INK)
		for y: float in [0.475,1.98]:
			_box(Vector3(x,y,0.176),Vector3(0.374,0.078,0.318),BRASS)
		for dx: float in [-.078,0,.078]:
			_box(Vector3(x+dx,1.206,0.298),Vector3(0.034,1.389,0.041),BRASS)
		# Glazed wall lanterns with caps and side guards.
		_box(Vector3(x,1.587,0.332),Vector3(0.161,0.378,0.149),LIGHT)
		for dy: float in [-.187,.187]:
			_box(Vector3(x,1.587+dy,0.342),Vector3(0.253,0.057,0.216),INK)
			_box(Vector3(x+dy*0.395,1.587,0.41),Vector3(0.022,0.387,0.027),BRASS)
			if not walk_in:_box(Vector3(s*.163,1.098+dy*1.35,0.14),Vector3(0.052,0.049,0.157),BRASS)
		if not walk_in:_box(Vector3(s*.419,.166,.186),Vector3(.713,.048,.034),BRASS)
		if not walk_in:_box(Vector3(s*.419,.412,.186),Vector3(.743,.049,.038),INK)
		# Stepped wings expand the sign into the solid upper fascia.
		for i in 3:
			var width := 1.136 - i * .221
			_box(Vector3(s*(2.696+width*.5),2.986-i*.145,.182),Vector3(width,.079,.257),BRAND if i!=1 else BRASS)
	_box(Vector3(0,2.041,.146),Vector3(2.33,.094,.184),INK)
	return _surface.commit()

func _awning() -> ArrayMesh:
	_begin()
	_box(Vector3(0,2.192,0.618),Vector3(6.079,0.055,1.208),STRIPE,0.138)
	_box(Vector3(0,2.011,1.211),Vector3(6.079,0.196,0.066),STRIPE)
	_box(Vector3(0,1.922,1.216),Vector3(6.091,0.041,0.072),BRAND)
	for s: float in [-1.0,1.0]:
		_box(Vector3(s*2.947,1.919,0.576),Vector3(0.052,0.056,1.097),INK,-0.313)
	return _surface.commit()

func _lamp() -> ArrayMesh:
	_begin()
	# Tapered octagonal cast-iron standard and a cantilevered reflector.
	for i in 8:
		var a := Vector3(sin(i*PI/4.0),0,cos(i*PI/4.0))
		var b := Vector3(sin((i+1)*PI/4.0),0,cos((i+1)*PI/4.0))
		var top := Vector3.UP*4.919
		_quad(a*0.101,top+a*0.061,top+b*0.061,b*0.101,INK)
	_box(Vector3(0,0.185,0),Vector3(0.274,0.437,0.274),INK)
	_box(Vector3(0,0.452,0),Vector3(0.219,0.095,0.219),BRASS)
	_box(Vector3(0,4.719,0),Vector3(0.201,0.39,0.201),ALLOY)
	_box(Vector3(0,5.083,0.743),Vector3(0.122,0.127,1.648),INK,-0.329)
	_box(Vector3(0,4.779,0.361),Vector3(0.076,0.063,1.071),ALLOY,-0.836)
	_box(Vector3(0,5.354,1.936),Vector3(0.417,0.194,1.033),ALLOY)
	_box(Vector3(0,5.292,1.936),Vector3(0.467,0.105,1.141),INK)
	_box(Vector3(0,5.183,1.936),Vector3(0.396,0.132,0.952),LIGHT)
	return _surface.commit()
