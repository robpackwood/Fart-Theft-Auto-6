extends RefCounted

# Streamlined corners, eyebrow shades and stepped towers. Each block shares
# one vertex-colour surface so the curved details cost one draw call per lot.
const INK := Color("24203e")
const PEARL := Color("fff4d6")
const BRASS := Color("ffab45")
const BLUE := Color("21899b")
const MINT := Color("72ffdb")
const MELON := Color("ff5570")
const OCEAN := Color("1f466d")
const GLAZING := Color("399eb480")
const COPPER := Color("efb36ca0")
const TERRA := Color("ce6436")
const DARK_TEAL := Color("0a4655")

var _trim := ShaderMaterial.new()
var _foliage := ShaderMaterial.new()
var _plants: Array[ArrayMesh] = []
var _villas: Dictionary = {}
var _mesh: SurfaceTool
var _pivot := Transform3D.IDENTITY

func _init() -> void:
	_trim.shader = preload("res://scripts/seaside.gdshader")
	_foliage.shader = preload("res://scripts/garden.gdshader")
	_foliage.set_shader_parameter("photo",preload("res://assets/materials/island_tree_01_leaves_diff.jpg"))
	_foliage.set_shader_parameter("relief",preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"))
	_trim.set_shader_parameter("stucco", preload("res://assets/concrete_tile_facade_Diffuse.jpg"))

func lighting(night: bool, wet: bool, sunset := false) -> void:
	_trim.set_shader_parameter("night", night)
	_trim.set_shader_parameter("rain", wet)
	_trim.set_shader_parameter("sunset", sunset)
	_foliage.set_shader_parameter("rain", wet)

func _begin() -> void:
	_pivot = Transform3D.IDENTITY
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color, lit := false) -> void:
	_mesh.set_normal(_pivot.basis * normal)
	_mesh.set_color(Color(tint, 0.0) if lit else tint)
	for point: Vector3 in [a, b, c, c, d, a]:
		_mesh.add_vertex(_pivot * point)

func _ledge(center: Vector3, size: Vector3, tint: Color, lit := false) -> void:
	var x := Vector3.RIGHT * size.x * 0.5
	var y := Vector3.UP * size.y * 0.5
	var z := Vector3.BACK * size.z * 0.5
	for s: float in [-1.0, 1.0]:
		var edge := center + z * s
		_face(edge - x - y, edge - x + y, edge + x + y, edge + x - y, Vector3.BACK * s, tint, lit)
		edge = center + x * s
		_face(edge - z - y, edge - z + y, edge + z + y, edge + z - y, Vector3.RIGHT * s, tint, lit)
		edge = center + y * s
		_face(edge - x - z, edge - x + z, edge + x + z, edge + x - z, Vector3.UP * s, tint, lit)

func _pier(center: Vector3, radius: float, height: float, tint: Color, lit := false) -> void:
	var top := Vector3.UP * height * 0.5
	# Interior quarter is hidden inside the building.
	for i in 12:
		var a := PI * (-0.5 + i / 8.0)
		var b := a + PI / 8.0
		var v := Vector3(cos(a), 0.0, sin(a)) * radius
		var w := Vector3(cos(b), 0.0, sin(b)) * radius
		_face(center + v - top, center + v + top, center + w + top, center + w - top, (v + w).normalized(), tint, lit)
		_face(center + top, center + v + top, center + w + top, center + top, Vector3.UP, tint, lit)
		_face(center - top, center + v - top, center + w - top, center - top, Vector3.DOWN, tint, lit)

# A small set of reusable curved profiles gives the terraces, canopy and roof
# rooms a common visual language. Each section spans one quarter of the arc.
func _corner(center: Vector3, r: float, depth: float, tint: Color, lit := false) -> void:
	var top := Vector3.UP * depth * 0.5
	var a := Vector3.BACK
	var glazing := tint == GLAZING
	for i in 7:
		var b := Vector3.BACK.rotated(Vector3.UP, (i + 1) * PI / 14.0)
		var p := center + a * r
		var q := center + b * r
		_face(p - top, p + top, q + top, q - top, (a + b).normalized(), tint, lit)
		if not lit and not glazing:
			_face(center + top, p + top, q + top, center + top, Vector3.UP, tint)
			_face(center - top, p - top, q - top, center - top, Vector3.DOWN, tint.darkened(0.28))
		if glazing and i % 2 == 0:
			_face(p - top + a * 0.011, p + top + a * 0.011, p + top + a * 0.011 + (b - a) * 0.17, p - top + a * 0.011 + (b - a) * 0.17, a, INK)
		a = b

func _band(y: float, radius: float, depth: float, tint: Color, lit := false) -> void:
	const BEND := 3.33
	var start := Vector3(BEND, y, BEND)
	_corner(start, radius, depth, tint, lit)
	_ledge(Vector3(0, y, BEND + radius - 0.47), Vector3(BEND * 2.0, depth, 0.94), tint, lit)

func _balcony(y: float, light: Color, rich: bool) -> void:
	_band(y - 0.083, 1.95, 0.16, DARK_TEAL)
	_band(y, 2.02, 0.12, PEARL)
	_band(y + 0.072, 2.03, 0.032, light, true)
	_band(y + 0.55, 1.98, 0.052, COPPER)
	_band(y + 0.298, 1.95, 0.035, OCEAN)
	for i in 9:
		_ledge(Vector3((i - 4) * 0.826, y + 0.292, 5.258), Vector3(0.038, 0.506, 0.049), DARK_TEAL)
	for i in 3:
		var a := (i + 1) * PI / 8
		_ledge(Vector3(3.33 + 1.936 * sin(a), y + 0.29, 3.33 + 1.936 * cos(a)), Vector3(0.041, 0.49, 0.041), OCEAN)
	if rich:
		_flower_box(Vector3(2.45, y + 0.084, 5.19), 2.08, 0)
		_flower_box(Vector3(-2.65, y + 0.084, 5.19), 1.41, 1)

func _flower_box(base: Vector3, span: float, seed: int) -> void:
	_ledge(base + Vector3.UP * 0.125, Vector3(span, 0.25, 0.42), TERRA)
	_ledge(base + Vector3.UP * 0.23, Vector3(span + 0.067, 0.085, 0.47), PEARL)
	_ledge(base + Vector3.UP * 0.28, Vector3(span, 0.16, 0.31), Color("125149"))
	# Folded leaves sweep over the lip toward the street.
	for i in 26:
		var wave := sin((i + seed) * 16.729)
		var p := base + Vector3(((i + 0.5) / 26.0 - 0.5) * span, 0.29, 0.098)
		var c := p + Vector3(wave * 0.11, 0.13 + wave * 0.062, 0.21)
		var tip := c + Vector3(cos(i) * 0.1, 0.24 * cos(i * 4.14 + seed) - 0.12, 0.067)
		var tint: Color = [Color("88cf47cf"), Color("22aa69cf"), Color("05876ecf"), Color("ff4372cf")][i % 4]
		for s: float in [-1, 1]:
			var wing := c + Vector3(0.117 * s, -0.086, -0.026)
			_face(p, wing, tip, c, Vector3(s * 0.5, 0.6, 0.625).normalized(), tint if s < 0 else tint.darkened(0.16))
		if i % 3 == 1:
			var bloom := c + Vector3(0, 0.06, 0.028)
			for j in 5:
				var petal := Vector3.UP.rotated(Vector3.BACK, j * TAU / 5.0) * 0.116
				var wing := Vector3(petal.y, -petal.x, 0.03) * 0.41
				_face(bloom, bloom + petal * 0.61 - wing, bloom + petal, bloom + petal * 0.61 + wing, Vector3(0, 0.6, 0.8), MELON if seed else BRASS)

# Rounded glass pavilions sit on a series of setbacks. Their stepped fins
# echo the early broadcast towers in the background of the radio district.
func _pavilion(height: float, wall: Color, accent: Color, floors: int, station: bool) -> void:
	var offset := Vector3(-0.72 if station else 0.0, height + 0.33, 0.94)
	var crown := offset.y
	for level in floors:
		var y := height + 0.33 + level * 1.64
		var half := (1.86 if station else 2.26) - level * 0.36
		for side in 4:
			_pivot = Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(offset.x, y, offset.z))
			for course in 5:
				var dy: float = [0.185, 0.42, 0.95, 1.48, 1.596][course]
				var depth: float = [0.37, 0.10, 0.97, 0.12, 0.12][course]
				var radius: float = [0.93, 1.04, 0.90, 1.13, 1.07][course]
				var finish: Color = [wall, DARK_TEAL, GLAZING, PEARL, accent][course]
				_corner(Vector3(half, dy, half), radius, depth, finish, course == 4)
				_ledge(Vector3(0, dy, half + radius - 0.26), Vector3(half * 2.0, depth, 0.52), finish, course == 4)
			for column in 6:
				_ledge(Vector3((column / 2.5 - 1.0) * half, 0.954, half + 0.92), Vector3(0.056, 0.99, 0.083), DARK_TEAL)
			if level == floors - 1 and side == 0:
				_ledge(Vector3(0, 1.553, 0), Vector3(half * 2.0, 0.18, half * 2.0 + 1.94), DARK_TEAL)
				_ledge(Vector3(0, 1.54, 0), Vector3(half * 2.0 + 2.0, 0.14, half * 2.0), DARK_TEAL)
		crown = y + 1.64
	_pivot = Transform3D.IDENTITY
	for i in 5:
		var rise := 0.62 + 0.43 * (2.0 - absf(i - 2.0))
		var at := Vector3(offset.x + (i - 2) * 0.396, crown + rise * 0.5 - 0.1, offset.z + 1.15)
		_ledge(at, Vector3(0.362, rise, 0.62), PEARL)
		_ledge(at + Vector3.BACK * 0.33, Vector3(0.15, rise - 0.037, 0.063), accent, true)
	if station:
		var spire := Vector3(offset.x, crown + 1.12, offset.z + 1.12)
		_ledge(spire, Vector3(0.105, 2.94, 0.095), COPPER)
		_ledge(spire + Vector3.UP * 1.52, Vector3.ONE * 0.187, MELON, true)

func architecture(lot: Node3D, height: float, wall: Color, business: bool, diner: bool, style: int) -> int:
	var tile := Vector2i(floori(lot.position.x / 23.0), floori(lot.position.z / 23.0))
	# Both restaurant brands use this facade, including the flat-roof diners.
	if diner: lot.get_parent().boulevard.display_windows(lot)
	var spin := tile == Vector2i(-1, -1)
	var resort := not (diner or business) and (spin or tile == Vector2i(0, -2) or style == 1)
	var pavilion := 0
	if resort and tile != Vector2i(1, -3):
		pavilion = 2 if spin or tile == Vector2i(0, -2) else 1
	var key := [height, wall, business, diner, style, pavilion, spin]
	if not _villas.has(key):
		_villas[key] = _villa(height, wall, business, diner, style, pavilion, spin)
	var cornice := MeshInstance3D.new()
	cornice.name = "StreamlineFrontage"
	cornice.mesh = _villas[key]
	cornice.material_override = _trim
	cornice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cornice.visibility_range_end = 146 if pavilion else 91
	lot.add_child(cornice)
	return pavilion

func _villa(height: float, wall: Color, business: bool, diner: bool, style: int, pavilion: int, spin: bool) -> ArrayMesh:
	_begin()
	var rows := roundi((height - 1.3) / 1.55)
	var trim := BLUE if diner else (INK if business else wall.darkened(0.36))
	var light: Color = [MELON, MINT, BRASS, Color("8cd6ff")][style]
	var rounded := diner or pavilion != 0 or style == 2 or style == 1
	for side in 4:
		_pivot.basis = Basis(Vector3.UP, PI * side * 0.5)
		var corner := Vector3(4.28, 0, 4.28)
		if rounded and not diner:
			# The outer face of each curved corner stays outside the
			# nine-metre footprint at the top and bottom of its arc.
			_corner(Vector3(3.72, height * 0.5 + 0.14, 3.72), 1.14, height, PEARL)
			_corner(Vector3(3.72, height + 0.13, 3.72), 1.37, 0.44, PEARL)
			for row in range(1, rows):
				var y := 1.22 + row * 1.55
				_corner(Vector3(3.72, y, 3.72), 1.178, 1.13, GLAZING)
			_corner(Vector3(3.72, 1.105, 3.72), 1.178, 1.36, GLAZING)
			for y: float in [0.31, 2.03, height + 0.22]:
				_corner(Vector3(3.72, y, 3.72), 1.333, 0.115, trim)
				_corner(Vector3(3.72, y + 0.09, 3.72), 1.36, 0.046, light, true)
		elif diner:
			_pier(corner + Vector3.UP * (height * 0.5 + 0.14), 0.52, height, PEARL)
			for y: float in [0.29, 2.06, height - 0.26]:
				_pier(corner + Vector3.UP * y, 0.59, 0.14, trim)
				_pier(corner + Vector3.UP * (y + 0.11), 0.56, 0.055, light, true)
			_pier(corner + Vector3.UP * (height + 0.26), 0.66, 0.41, PEARL)
			_pier(corner + Vector3.UP * (height + 0.415), 0.69, 0.084, light, true)
		else:
			for bay: float in [-1.46, 1.46]:
				_ledge(Vector3(bay, height * 0.5 + 1.15, 4.56), Vector3(0.22, height - 2.02, 0.16), PEARL)
				_ledge(Vector3(bay, height * 0.5 + 1.15, 4.66), Vector3(0.073, height - 2.36, 0.063), trim)
		if diner:
			# Contrasting shop tiles and a curved illuminated ribbon.
			for y in [0.49, 1.96, 2.86]:
				if side==0 and y<2.1:continue
				_ledge(Vector3(0, y, 4.53), Vector3(8.24, 0.073, 0.05), trim)
			for x in [-3.08, 3.08]:
				for offset in [-0.09, 0.0, 0.09]:
					_ledge(Vector3(x, 2.49 + offset, 4.58), Vector3(1.87, 0.055, 0.12), BLUE if offset != 0 else MINT, offset == 0)
		else:
			# Window brows throw a cool undercut beneath each storey.
			for row in range(1, rows):
				var y := 1.92 + 1.55 * row
				if pavilion and row == rows - 1 and (row > 1 or side != 0):
					_balcony(y - 1.297, light, true)
					_band(y + 0.026, 1.951, 0.119, PEARL)
					_band(y - 0.063, 1.879, 0.055, trim)
				elif rounded:
					_ledge(Vector3(0, y, 4.63), Vector3(8.58, 0.088, 0.43), PEARL)
					_ledge(Vector3(0, y - 0.064, 4.615), Vector3(8.61, 0.051, 0.36), trim)
				else:
					for x: float in [-2.95, 0, 2.95]:
						_ledge(Vector3(x, y, 4.66), Vector3(1.98, 0.097, 0.345), PEARL)
				if not business and row > 1 and not pavilion:
					_flower_box(Vector3(-2.95 if row % 2 else 2.95, y - 1.306, 4.735), 1.77, row)
			for line in 3:
				_ledge(Vector3(0, height - 0.12 - line * 0.123, 4.56), Vector3(8.86, 0.055, 0.10), PEARL if line != 1 else trim)
			if business or style == 0:
				for i in 3:
					var rise := 0.9 + (0.68 if i == 1 else 0.0)
					_ledge(Vector3((i - 1) * 0.47, height + rise * 0.5, 4.47), Vector3(0.42, rise, 0.45), wall)
					_ledge(Vector3((i - 1) * 0.47, height + rise * 0.5, 4.71), Vector3(0.088, rise, 0.05), light, true)
		_ledge(Vector3(0, 2.019, 5.058), Vector3(8.51, 0.044, 0.054), light, true)
		# The street entrance has a working hinge and its own hardware.
		if side==0:continue
		# Recessed paired door panels, push bars and brass kick plates.
		for s in [-1.0, 1.0]:
			_ledge(Vector3(0.567 * s, 1.06, 4.697), Vector3(0.042, 1.63, 0.05), BRASS)
			_ledge(Vector3(0.27 * s, 0.373, 4.698), Vector3(0.491, 0.16, 0.035), trim)
		_ledge(Vector3(0, 1.83, 4.708), Vector3(1.14, 0.04, 0.03), BRASS)
		_ledge(Vector3(0, 1.14, 4.736), Vector3(0.064, 1.27, 0.03), INK)
	if pavilion:
		_pavilion(height, wall, light, pavilion, spin)
	_mesh.index()
	return _mesh.commit()

func plant(parent: Node3D, at: Vector3, spread: float, variant: int) -> void:
	if _plants.is_empty():
		for i in 3:
			_plants.append(_plant(i))
	var node := MeshInstance3D.new()
	node.name = "FloweringBromeliad"
	node.position = at
	var site := parent.to_global(at)
	node.rotation.y = site.x + site.z * 1.7
	node.scale = Vector3.ONE * spread
	node.mesh = _plants[posmod(variant, _plants.size())]
	node.material_override = _foliage
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 58
	parent.add_child(node)

# A rosette of arching, ribbed blades with cupped flowers above them.
# Both the shape and the vertex normals follow the bend of each surface.
func _ribbon(base: Vector3, axis: Vector3, span: float, rise: float, arc: float,
		width: float, tint: Color, petal := false) -> void:
	var side := Vector3(-axis.z,0,axis.x)
	var steps := 6 if petal else 8
	for k in steps+1:
		var t := float(k)/steps
		var curl := 0.017*t*t if petal else 0.0
		var center := base + axis*span*t + Vector3.UP*(rise*t+sin(t*PI)*arc)+side*curl
		var slope := (axis*span+Vector3.UP*(rise+arc*PI*cos(t*PI))+side*(2.0*curl)).normalized()
		var normal := slope.cross(side).normalized()
		if normal.y<0: normal = -normal
		var profile := pow(maxf(0.0,sin(t*PI)),0.56)
		if petal: profile *= 0.46+0.95*t
		var extent := width*(profile+0.024)
		if k==0: extent = width*0.049
		for wing in 3:
			var edge := wing-1.0
			var flute := edge*edge*(0.31 if petal else -0.37)
			var bend := (normal-side*edge*(0.36 if petal else -0.51)).normalized()
			_mesh.set_color(tint)
			_mesh.set_normal(bend)
			_mesh.set_tangent(Plane(side,1.0))
			_mesh.set_uv(Vector2(float(wing)*0.5,t))
			_mesh.set_uv2(Vector2(1.0 if petal else 0.0,profile))
			_mesh.add_vertex(center+(side*edge+normal*flute)*extent)

func _join_ribbon(first: int, steps: int) -> void:
	for row in steps:
		for col in 2:
			var i := first+row*3+col
			for v: int in [i,i+1,i+4,i,i+4,i+3]:
				_mesh.add_index(v)

func _plant(index: int) -> ArrayMesh:
	_begin()
	var blossom: Color = [Color("dc4f54"),Color("fab746"),Color("ed98ab")][index]
	var offset := 0
	for i in 40:
		var angle := i*2.39996+index
		var age := float(i)/40.0
		var axis := Vector3(cos(angle),0,sin(angle))
		var length := 0.23+0.332*age+0.095*sin(i*5.5)
		var height := 0.41-0.37*age+0.114*cos(i*2.93)
		var root := axis*0.103
		var leaf := Color("86ad42").lerp(Color("246339"),age).darkened(0.08+0.097*cos(i*2.39))
		_ribbon(root,axis,length,height,0.15+0.08*age,0.048+0.018*cos(i*1.7),leaf)
		_join_ribbon(offset,8)
		offset+=27
		if i%5!=0: continue
		var bloom := root+axis*(0.23+0.12*sin(i*0.34))+Vector3.UP*(0.49+0.11*cos(i*3.79+index))
		var stem_axis := (bloom-root).normalized()
		var a := stem_axis.cross(axis).normalized()
		var b := stem_axis.cross(a)
		for side: Vector3 in [a,b]:
			_mesh.set_normal(axis)
			_mesh.set_tangent(Plane(side,1))
			_mesh.set_color(Color("587b32"))
			_mesh.set_uv(Vector2.ZERO)
			_mesh.set_uv2(Vector2(2,0))
			for p: Vector3 in [root-side*0.005,root+side*0.005,bloom+side*0.004,bloom-side*0.004]:
				_mesh.add_vertex(p)
			for v: int in [0,1,2,2,3,0]: _mesh.add_index(offset+v)
			offset+=4
		var petals := 5+index
		for j in petals:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/petals+angle)
			var size := 0.091+0.013*sin(3.7*j+angle)
			var tint := blossom.lightened(0.105+0.097*cos(j*i+0.11))
			_ribbon(bloom,ray,size,0.035+0.019*cos(j*2.6+i),-0.009,0.045,tint,true)
			_join_ribbon(offset,6)
			offset+=21
			_ribbon(bloom,ray.rotated(Vector3.UP,0.57),0.032,0.024,-0.004,0.016,Color("ffbd45"),true)
			_join_ribbon(offset,6)
			offset+=21
	return _mesh.commit()
