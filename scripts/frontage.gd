extends RefCounted

# Each floor plan has one indexed mesh shared by every lot of that kind.
# Keep the small metalwork independent of the long-range silhouette.
enum { BRICK, MANSARD, RESORT, MILL, OFFICE, DINER }
const IRON := Color("303538")
const PATINA := Color("41655e")
const TRAVERTINE := Color("deccaf")
const BRASS := Color("ce9c59")
const CREAM := Color("f6e5c8")
const FRAME := Color("26383d")
const GLASS := Color("28445980")
const LAMP := Color("ffcf8300")
const SLATE := Color("53616d40")
const QUAD := [0, 1, 2, 2, 3, 0]

var _finish := ShaderMaterial.new()
var _attic := preload("res://scripts/roof_windows.gd").new()
var _windows := preload("res://scripts/casement_set.gd").new()
var _plans: Dictionary = {}
var _blades: Dictionary = {}
var _mesh: SurfaceTool
var _turn := Basis.IDENTITY
var _count := 0

func _init() -> void:
	_finish.shader = preload("res://scripts/frontage.gdshader")
	preload("res://scripts/surface_library.gd").roofs(_finish)
	preload("res://scripts/surface_library.gd").metal(_finish)
	preload("res://scripts/surface_library.gd").timber(_finish)
	preload("res://scripts/surface_library.gd").stone(_finish)
	_finish.set_shader_parameter("aggregate", preload("res://assets/materials/precast_concrete_wall_diff.jpg"))

func lighting(night: bool, wet: bool) -> void:
	_finish.set_shader_parameter("night", night)
	_finish.set_shader_parameter("wet", wet)
	_windows.material.set_shader_parameter("wet",wet)
	_attic.material.set_shader_parameter("wet",wet)

func skin_skyline(material: ShaderMaterial) -> void:
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("bay_profiles",preload("res://assets/detail/skyline_profiles.res"))
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		preload("res://scripts/surface_library.gd").building_layers(material)
	else:
		preload("res://scripts/surface_library.gd").stone(material)
		preload("res://scripts/surface_library.gd").glass(material)
	preload("res://scripts/surface_library.gd").rooms(material)
	material.set_shader_parameter("night_floors", preload("res://assets/interiors/night_floors.res"))
	preload("res://scripts/tower_finishes.gd").bind(material)
	material.set_shader_parameter("brick_photo", preload("res://assets/materials/factory_brick_diff.jpg"))
	material.set_shader_parameter("cement_photo", preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	material.set_shader_parameter("render_photo", preload("res://assets/materials/white_stucco_02_diff.jpg"))
	material.set_shader_parameter("clay_photo", preload("res://assets/brick_wall_001_Diffuse.jpg"))
	material.set_shader_parameter("tile_photo", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))
	material.set_shader_parameter("brick_detail", preload("res://assets/materials/factory_brick_nor_gl.jpg"))
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		material.set_shader_parameter("cement_detail", preload("res://assets/materials/precast_concrete_wall_nor_gl.jpg"))
		material.set_shader_parameter("render_detail", preload("res://assets/materials/white_stucco_02_nor_gl.jpg"))
		material.set_shader_parameter("clay_detail", preload("res://assets/brick_wall_001_nor_gl.jpg"))
		material.set_shader_parameter("tile_detail", preload("res://assets/concrete_tile_facade_nor_gl.jpg"))
	material.set_shader_parameter("facade_relief", preload("res://assets/materials/facade_relief.res"))

func style(tile: Vector2i, downtown: bool, industrial: bool, restaurant: bool) -> int:
	if restaurant:
		return DINER
	if industrial:
		return MILL
	if downtown:
		return OFFICE
	if tile in [Vector2i(-1, -1), Vector2i(0, -2)] or posmod(tile.x * 7 + tile.y * 3, 4) == 1:
		return RESORT
	# Leave clearance for the wooden water tanks and roadside billboards.
	if posmod(tile.x * 3 + tile.y, 4) != 0 and posmod(tile.x * 7 + tile.y, 4) != 0:
		return MANSARD if posmod(tile.x, 3) != 0 else RESORT
	return BRICK

func build(lot: Node3D, style_id: int, floors: int, height: float) -> void:
	var key := Vector2i(style_id, floors)
	if not _plans.has(key):
		_begin()
		for side in 4:
			_turn = Basis(Vector3.UP, side * PI * 0.5)
			if style_id in [BRICK, MANSARD]:
				_cornice(height)
				if style_id == MANSARD:
					_mansard(height, side)
			elif style_id == OFFICE:
				for x: float in [-1.47, 1.47]:
					_box(Vector3(x, 1.15 + height * 0.5, 4.68), Vector3(0.24, height - 2.05, 0.23), IRON)
					_box(Vector3(x, 1.18 + height * 0.5, 4.82), Vector3(0.13, height - 2.06, 0.073), BRASS)
		var crown := _mesh.commit() if _count > 0 else null
		_begin()
		for side in 4:
			_turn = Basis(Vector3.UP, side * PI * 0.5)
			if side != 0:_shop(style_id)
			if style_id in [BRICK, MANSARD, MILL]:
				_rain_pipe(height, style_id == MILL)
			if style_id == BRICK and side in [1, 3]:
				_fire_escape(floors)
		_plans[key] = [crown, _mesh.commit(), _windows.plan(style_id, floors)]
		_mesh = null
	_windows.mount(lot, _plans[key][2])
	if style_id==MANSARD:_attic.mount(lot,height)
	for part in 2:
		var model: ArrayMesh = _plans[key][part]
		if not model:
			continue
		var relief := MeshInstance3D.new()
		relief.name = "Rooftop" if part == 0 else "Joinery"
		relief.mesh = model
		relief.material_override = _finish
		relief.visibility_range_end = 274.0 if part == 0 else 103.0
		relief.visibility_range_end_margin = 3.0
		if part == 1:
			relief.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lot.add_child(relief)

func _begin() -> void:
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_count = 0
	_turn = Basis.IDENTITY

# Double-sided enamel trade signs read along the sidewalk. Each design
# is one cached mesh, including its wall shoe, hanger and rolled rim.
func blade(lot: Node3D, icon: String, enamel: Color) -> void:
	var key := [icon, enamel]
	if not _blades.has(key):
		_begin()
		_box(Vector3(0.776,0.508,0), Vector3(0.266,0.323,0.156), IRON)
		_box(Vector3(0.13,0.568,0), Vector3(1.43,0.063,0.079), IRON)
		_box(Vector3(0.463,0.702,0), Vector3(0.569,0.036,0.048), BRASS, 0.47)
		_box(Vector3(-0.548,0.566,0), Vector3(0.092,0.092,0.094), BRASS, PI*0.25)
		for side: float in [-1.0, 1.0]:
			_box(Vector3(0.19*side,0.478,0), Vector3(0.036,0.222,0.032), BRASS)
		for face in 2:
			_turn = Basis(Vector3.UP, face*PI)
			_ring(0.463, 0.444, 0.0, 0.055, IRON)
			_ring(0.444, 0.417, 0.055, 0.069, BRASS)
			_ring(0.417, 0.396, 0.069, 0.073, Color("ffe29100"))
			_ring(0.396, 0.0, 0.073, 0.081, enamel)
			_symbol(icon)
		_blades[key] = _mesh.commit()
		_mesh = null
	var hanger := MeshInstance3D.new()
	hanger.name = "TradeSign"
	hanger.position = Vector3(-3.23, 2.87, 5.38)
	hanger.rotation.y = PI * 0.5
	hanger.mesh = _blades[key]
	hanger.material_override = _finish
	hanger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hanger.visibility_range_end = 210.0
	lot.add_child(hanger)

func _ring(radius: float, inner: float, rear: float, front: float, tint: Color) -> void:
	var rise := Vector3.BACK * (front-rear)
	var center := Vector3.BACK * rear
	for i in 24:
		var a := center + Vector3.UP.rotated(Vector3.BACK, -i*TAU/24.0)*radius
		var b := center + Vector3.UP.rotated(Vector3.BACK, -(i+1)*TAU/24.0)*radius
		_face(a,b,b+rise,a+rise,tint)
		_face(center.lerp(a,inner/radius)+rise,a+rise,b+rise,center.lerp(b,inner/radius)+rise,tint)

# White enamel inlays stand just proud of the coloured disk.
func _stroke(points: Array, width := 0.039) -> void:
	for i in range(1, points.size()):
		var a: Vector2 = points[i-1]
		var b: Vector2 = points[i]
		var across := Vector2(a.y-b.y,b.x-a.x).normalized() * width * 0.5
		var along := (b-a).normalized() * width * 0.25
		var v := Vector3(across.x,across.y,0)
		var p := Vector3(a.x-along.x, a.y-along.y, 0.09)
		var q := Vector3(b.x+along.x, b.y+along.y, 0.09)
		_face(p-v,p+v,q+v,q-v,Color("fff0c300"))

func _symbol(icon: String) -> void:
	match icon:
		"hang":
			_stroke([Vector2(-.072,.173),Vector2(-.052,.229),Vector2(.028,.25),Vector2(.088,.197),Vector2(.077,.132),Vector2(0,.09),Vector2(0,.048),Vector2(-.284,-.115),Vector2(-.281,-.154),Vector2(.281,-.154),Vector2(.284,-.115),Vector2(0,.048)])
		"oven":
			_stroke([Vector2(-.197,-.041),Vector2(-.176,-.173),Vector2(-.131,-.218),Vector2(.131,-.218),Vector2(.176,-.173),Vector2(.197,-.041),Vector2(-.197,-.041)])
			_stroke([Vector2(-.211,.023),Vector2(-.089,.061),Vector2(.089,.061),Vector2(.211,.023)])
			_stroke([Vector2(-.057,.088),Vector2(.057,.088)])
			for side:float in [-1.,1.]:
				_stroke([Vector2(.197*side,-.09),Vector2(.263*side,-.061)])
			for x:float in [-.101,0.,.101]:
				_stroke([Vector2(x,.145),Vector2(x+.019,.18),Vector2(x-.012,.22),Vector2(x,.261)],.026)
		"cup":
			_stroke([Vector2(-.208,.059),Vector2(.141,.059),Vector2(.121,-.093),Vector2(.065,-.155),Vector2(-.12,-.155),Vector2(-.179,-.093),Vector2(-.208,.059)])
			_stroke([Vector2(.14,.042),Vector2(.233,.041),Vector2(.257,-.029),Vector2(.214,-.087),Vector2(.134,-.087)])
			_stroke([Vector2(-.219,-.224),Vector2(.154,-.224)])
			for x: float in [-.125,-.035,.055]:
				_stroke([Vector2(x,.123),Vector2(x+.021,.177),Vector2(x-.009,.232)],.028)
		"soda":
			_stroke([Vector2(-.156,.128),Vector2(-.104,-.245),Vector2(.104,-.245),Vector2(.156,.128)])
			_stroke([Vector2(-.194,.128),Vector2(.194,.128)])
			_stroke([Vector2(.048,.13),Vector2(.096,.243),Vector2(.212,.243)])
			_stroke([Vector2(-.12,-.042),Vector2(.12,-.042)],.09)
		"flight":
			_stroke([Vector2(-.147,-.226),Vector2(.194,.24)],.084)
			_stroke([Vector2(-.255,.145),Vector2(.074,.065),Vector2(.243,-.223)],.062)
			_stroke([Vector2(-.267,-.128),Vector2(-.128,-.182),Vector2(-.046,-.304)])
		"window":
			_stroke([Vector2(-.198,.217),Vector2(.198,.217),Vector2(.198,-.217),Vector2(-.198,-.217),Vector2(-.198,.217)])
			_stroke([Vector2(0,-.201),Vector2(0,.201)])
			_stroke([Vector2(-.188,.018),Vector2(.188,.018)])
		"office":
			for i in 3:
				var x := (i-1)*.145
				var top := .24 if i==1 else .121
				_stroke([Vector2(x-.073,-.201),Vector2(x-.073,top),Vector2(x+.073,top),Vector2(x+.073,-.201)],.033)
				_stroke([Vector2(x,-.114),Vector2(x,top-.073)],.026)
			_stroke([Vector2(-.27,-.201),Vector2(.27,-.201)])
		"freight":
			_stroke([Vector2(-.217,.12),Vector2(0,.241),Vector2(.217,.12),Vector2(.217,-.12),Vector2(0,-.257),Vector2(-.217,-.12),Vector2(-.217,.12),Vector2(0,.009),Vector2(.217,.12)])
			_stroke([Vector2(0,.009),Vector2(0,-.244)])
		"diner":
			_stroke([Vector2(-.246,.056),Vector2(-.179,.158),Vector2(-.089,.213),Vector2(.089,.213),Vector2(.179,.158),Vector2(.246,.056),Vector2(-.246,.056)])
			_stroke([Vector2(-.25,-.03),Vector2(.25,-.03)],.051)
			_stroke([Vector2(-.229,-.116),Vector2(-.177,-.192),Vector2(.177,-.192),Vector2(.229,-.116),Vector2(-.229,-.116)])

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_mesh.set_color(tint)
	_mesh.set_normal(_turn * (c - a).cross(b - a).normalized())
	# Face coordinates plus dimensions in metres keep worn edges consistent
	# across wide trim boards, narrow rails and the small door fittings.
	_mesh.set_uv2(Vector2(a.distance_to(d),a.distance_to(b)))
	var corners := [a,b,c,d]
	const UVS := [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]
	for i in 4:
		_mesh.set_uv(UVS[i])
		_mesh.add_vertex(_turn * corners[i])
	for i: int in QUAD:
		_mesh.add_index(_count + i)
	_count += 4

func _box(at: Vector3, size: Vector3, tint: Color, angle := 0.0) -> void:
	var x := Vector3(cos(angle), sin(angle), 0) * size.x * 0.5
	var y := Vector3(-sin(angle), cos(angle), 0) * size.y * 0.5
	var z := Vector3.BACK * size.z * 0.5
	for s: float in [-1.0, 1.0]:
		var p := at + z * s
		_face(p-x*s-y, p-x*s+y, p+x*s+y, p+x*s-y, tint)
		p = at + x * s
		_face(p+z*s-y, p+z*s+y, p-z*s+y, p-z*s-y, tint)
		p = at + y * s
		_face(p-x-z*s, p-x+z*s, p+x+z*s, p+x-z*s, tint if s > 0.0 else Color(tint.darkened(0.25), tint.a))

func _shop(style_id: int) -> void:
	var paint: Color = [PATINA, IRON, Color("235669"), IRON, Color("53453b"), Color("214874")][style_id]
	var mill := style_id == MILL
	# A deep timber surround and a divided transom over plate glass.
	for side: float in [-1.0, 1.0]:
		var x := side * 2.95
		var w := 1.76 if mill else 2.04
		for jamb: float in [-1.0, 1.0]:
			var edge := x + jamb * (w * 0.5 - 0.036)
			_box(Vector3(edge, 1.21, 4.568), Vector3(0.091, 1.22, 0.146), paint)
			_box(Vector3(edge, 1.21, 4.649), Vector3(0.027, 1.17, 0.022), TRAVERTINE if not mill else IRON)
		_box(Vector3(x, 1.615, 4.619), Vector3(w, 0.04, 0.057), paint)
		_box(Vector3(x, 1.832, 4.567), Vector3(w + 0.09, 0.093, 0.18), paint)
		_box(Vector3(x, 1.875, 4.619), Vector3(w + 0.18, 0.028, 0.122), BRASS)
		for bar: float in [-0.25, 0.25]:
			_box(Vector3(x + w * bar, 1.703, 4.615), Vector3(0.024, 0.15, 0.04), paint)
		# The middle display, lamps and direction panel belong to the
		# Blender case. Keep these two picture windows on either side.
		if not mill and style_id!=DINER:
			_box(Vector3(x, 0.389, 4.538), Vector3(w + 0.14, 0.405, 0.123), paint)
			for offset: float in [-0.5, 0.5]:
				_box(Vector3(x + offset, 0.399, 4.61), Vector3(0.88, 0.291, 0.069), paint.lightened(0.13))
				_box(Vector3(x + offset, 0.397, 4.649), Vector3(0.77, 0.19, 0.02), paint)
	if style_id==DINER:return
	_box(Vector3(0, 1.989, 4.63), Vector3(8.21, 0.11, 0.26), paint)
	_box(Vector3(0, 2.177, 5.142), Vector3(8.71, 0.032, 0.044), BRASS)

# The street door is the one players can walk up to. Keep its brassware,
# letterbox and entry phone in the existing shared joinery mesh.
func _entrance(style_id: int) -> void:
	var metal := Color("bdcace") if style_id in [DINER, MILL] else BRASS
	var lacquer := Color("294a58") if style_id in [OFFICE, DINER, RESORT] else PATINA
	for s: float in [-1.0, 1.0]:
		var x := s * 0.284
		_box(Vector3(x, 0.492, 4.729), Vector3(0.506, 0.423, 0.053), lacquer)
		_box(Vector3(x, 0.484, 4.763), Vector3(0.437, 0.265, 0.024), metal)
		_box(Vector3(x, 0.484, 4.781), Vector3(0.387, 0.223, 0.019), FRAME)
		_box(Vector3(x, 0.479, 4.794), Vector3(0.336, 0.158, 0.019), lacquer.lightened(0.09))
		_box(Vector3(x, 0.305, 4.765), Vector3(0.502, 0.051, 0.024), metal)
		_box(Vector3(x, 1.553, 4.741), Vector3(0.54, 0.037, 0.045), metal)
		for angle: float in [-0.67, 0.67]:
			_box(Vector3(x, 1.659, 4.745), Vector3(0.292, 0.021, 0.034), metal, angle)
		for y: float in [0.907, 1.245]:
			_box(Vector3(s * 0.078, y, 4.757), Vector3(0.054, 0.046, 0.106), metal)
		for y: float in [0.424, 1.053, 1.626]:
			_box(Vector3(s * 0.594, y, 4.705), Vector3(0.046, 0.107, 0.055), metal)
		if style_id != MILL:
			# Fluted panels beneath both display windows, separate from
			# the existing pavement and their solid collision plinths.
			for i in 3:
				var p := Vector3(s * 2.63 + (i-1) * 0.726, 0.422, 4.981)
				_box(p, Vector3(0.689, 0.379, 0.039), lacquer)
				_box(p + Vector3.BACK*0.024, Vector3(0.575, 0.273, 0.032), FRAME)
				_box(p + Vector3.BACK*0.046, Vector3(0.507, 0.222, 0.033), lacquer.lightened(0.09))
				_box(p + Vector3.BACK*0.073, Vector3(0.099, 0.099, 0.036), metal, PI * 0.25)
	_box(Vector3(0, 1.002, 4.72), Vector3(0.043, 1.508, 0.066), FRAME)
	_box(Vector3(0, 0.743, 4.747), Vector3(1.08, 0.048, 0.045), metal)
	_box(Vector3(0, 1.825, 4.72), Vector3(1.247, 0.074, 0.096), metal)
	# Recessed call buttons, microphone and backlit address. The office
	# sign is screwed to the porte-cochere post rather than the brickwork.
	var plate := address_position(style_id) - Vector3.BACK * 0.124
	_box(plate, Vector3(0.56, 0.261, 0.17), metal)
	_box(plate + Vector3.BACK*0.092, Vector3(0.504, 0.217, 0.036), lacquer)
	for x: float in [-0.216, 0.216]:
		_box(plate + Vector3(x,0,0.115), Vector3(0.034, 0.034, 0.014), LAMP, PI*0.25)
	var phone := Vector3(plate.x, 1.108, plate.z)
	_box(phone, Vector3(0.284, 0.474, 0.168), FRAME)
	_box(phone + Vector3.BACK*0.081, Vector3(0.248, 0.434, 0.029), metal)
	for i in 6:
		_box(phone + Vector3(0,0.077+i*0.021,0.101), Vector3(0.168, 0.01, 0.017), IRON)
	for i in 3:
		_box(phone + Vector3(-0.035,-0.013-i*0.068,0.106), Vector3(0.119, 0.045, 0.02), CREAM)
		_box(phone + Vector3(0.064,-0.013-i*0.068,0.115), Vector3(0.041, 0.041, 0.044), LAMP if i==0 else FRAME)

func address_position(style_id: int) -> Vector3:
	return Vector3(-1.27,1.56,5.042) if style_id == OFFICE else Vector3(-1.317,1.56,4.703)

func _rain_pipe(height: float, mill: bool) -> void:
	var x := 3.889 if mill else 4.23
	var paint := IRON if mill else PATINA
	# Rolled collector lip, tapered hopper, straight run and kick-out shoe.
	# All sections stay in the existing shared joinery draw.
	var run:=[Vector3(.183,4.825,.063),Vector3(.215,4.792,.062),
		Vector3(.264,4.711,.055),Vector3(.327,4.681,.054),Vector3(height-.35,4.681,.054),
		Vector3(height-.185,4.681,.137),Vector3(height-.082,4.681,.137),
		Vector3(height-.069,4.681,.151),Vector3(height-.043,4.681,.151)]
	for j in 10:
		var a:=TAU*j/10.
		var b:=TAU*(j+1)/10.
		var radial:=Vector3(sin(a),0.,cos(a))
		var edge:=Vector3(sin(b),0.,cos(b))
		for i in range(1,run.size()):
			var bottom:Vector3=run[i-1]
			var top:Vector3=run[i]
			var p:=Vector3(x,bottom.x,bottom.y)
			var q:=Vector3(x,top.x,top.y)
			_face(p+radial*bottom.z,q+radial*top.z,q+edge*top.z,p+edge*bottom.z,BRASS if i==1 or i>=7 else paint)
	for i in range(ceili((height-.79)/1.55)):
		var y:=.411+i*1.55
		_box(Vector3(x,y,4.575),Vector3(.09,.047,.174),IRON)
		_box(Vector3(x,y,4.681),Vector3(.128,.037,.124),BRASS)
		_box(Vector3(x,y,4.749),Vector3(.038,.026,.016),IRON)

func _cornice(height: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in range(floori(height / 0.36)):
			_box(Vector3(s * 4.345, 0.323 + i * 0.36, 4.499), Vector3(0.47 if i % 2 else 0.35, 0.337, 0.106), TRAVERTINE)
	_box(Vector3(0, height - 0.31, 4.527), Vector3(9.22, 0.072, 0.191), TRAVERTINE)
	for i in 21:
		_box(Vector3((i - 10) * 0.427, height - 0.157, 4.595), Vector3(0.151, 0.179, 0.195), TRAVERTINE)
	_box(Vector3(0, height - 0.005, 4.654), Vector3(9.745, 0.139, 0.44), TRAVERTINE)
	_box(Vector3(0, height + 0.14, 4.715), Vector3(9.854, 0.15, 0.435), PATINA)
	_box(Vector3(0, height + 0.265, 4.773), Vector3(9.958, 0.12, 0.414), CREAM)

func _mansard(height: float, side: int) -> void:
	var y := height + 0.31
	_face(Vector3(-4.941, y, 4.941), Vector3(-4.0, y + 1.502, 4.0),
		Vector3(4.0, y + 1.502, 4.0), Vector3(4.941, y, 4.941), SLATE)
	_box(Vector3(0, y + 1.495, 3.998), Vector3(8.196, 0.094, 0.215), IRON)
	if side == 0:
		_box(Vector3(0, y + 1.436, 0), Vector3(8.01, 0.11, 8.01), IRON)

func _fire_escape(floors: int) -> void:
	for row in range(1, floors):
		var y := 0.61 + row * 1.55
		var s := -1.0 if row % 2 else 1.0
		_box(Vector3(0, y, 4.935), Vector3(3.952, 0.102, 0.82), IRON)
		for rail: float in [0.17, 0.75]:
			_box(Vector3(0, y + rail, 5.329), Vector3(3.963, 0.046, 0.047), IRON)
			for x: float in [-1.961, 1.961]:
				_box(Vector3(x, y + rail, 4.94), Vector3(0.046, 0.041, 0.82), IRON)
		for i in 19:
			_box(Vector3((i - 9) * 0.217, y + 0.383, 5.325), Vector3(0.026, 0.73, 0.03), IRON)
		if row < floors - 1:
			for i in 10:
				_box(Vector3(s * (i - 4.5) * 0.218, y + (i + 0.5) * 0.155, 4.976), Vector3(0.254, 0.035, 0.594), IRON)
			for dy: float in [0, 0.69]:
				_box(Vector3(0, y + 0.775 + dy, 5.257), Vector3(2.706, 0.072, 0.058), IRON, s * 0.618)
