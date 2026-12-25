extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Streamlined corners, eyebrow shades and stepped towers. Each block shares
# one vertex-colour surface so the curved details cost one draw call per lot.
const FINISH := preload("res://scripts/surface_library.gd")
const INK := Color("24203e")
const PEARL := Color("fff4d6")
const BRASS := Color("ffab45")
const MINT := Color("72ffdb")
const MELON := Color("ff5570")
const OCEAN := Color("1f466d")
const GLAZING := Color("399eb480")
const COPPER := Color("efb36ca0")
const WINDOW_BOXES := preload("res://assets/detail/windowboxes.res")
const DARK_TEAL := Color("0a4655")

var _trim := ShaderMaterial.new()
var _foliage := ShaderMaterial.new()
var _garden := ShaderMaterial.new()
var _boxes: Dictionary = {}
const BORDERS := preload("res://assets/detail/borders.res")
const GARDENS := preload("res://assets/detail/gardens.res")
var _plants: Array[ArrayMesh] = []
var wildflowers: Array[ArrayMesh] = []
var _villas: Dictionary = {}
var _mesh: SurfaceTool
var _pivot := Transform3D.IDENTITY
var _distant := false
var _index_count := 0

func _init() -> void:
	var plants: Array = GARDENS.get_meta("plants")
	_plants.assign(plants.slice(0,3))
	_plants.append_array(BORDERS.get_meta("plants"))
	wildflowers.assign(plants.slice(3))
	_garden.shader = preload("res://scripts/windowbox.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_garden.set_shader_parameter("finish_terracotta",load("res://assets/detail/terracotta.res"))
	_garden.set_shader_parameter("leaf", preload("res://assets/materials/island_tree_01_leaves_diff.jpg"))
	_garden.set_shader_parameter("relief", preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"))
	_garden.set_shader_parameter("grain", preload("res://assets/detail/limestone.res"))
	_trim.shader = preload("res://scripts/seaside.gdshader")
	_foliage.shader = preload("res://scripts/garden.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_foliage.set_shader_parameter("ribs",load("res://assets/detail/leaf_ribs.res"))
		_foliage.set_shader_parameter("petal_map",load("res://assets/detail/pollen.res"))
	_foliage.set_shader_parameter("photo",preload("res://assets/materials/island_tree_01_leaves_diff.jpg"))
	_foliage.set_shader_parameter("relief",preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"))
	FINISH.stone(_trim)
	FINISH.glass(_trim)
	FINISH.rooms(_trim)
	FINISH.metal(_trim)
	_trim.set_shader_parameter("limestone", preload("res://assets/detail/limestone.res"))

func lighting(night: bool, wet: bool, sunset := false) -> void:
	_garden.set_shader_parameter("wet", wet)
	_trim.set_shader_parameter("night", night)
	_trim.set_shader_parameter("rain", wet)
	_trim.set_shader_parameter("sunset", sunset)
	_foliage.set_shader_parameter("rain", wet)

func _begin() -> void:
	_pivot = Transform3D.IDENTITY
	_index_count = 0
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, tint: Color, lit := false) -> void:
	_index_count += 6
	_mesh.set_uv(Vector2.ZERO)
	_mesh.set_uv2(Vector2.ZERO)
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

# Straight and curved lights share one local room, even across mullions.
# The sign of the first dimension distinguishes a wrap from a flat wall.
func _pane(p: Vector3, q: Vector3, a: Vector3, b: Vector3, depth: float, width: float, start: float, end: float) -> void:
	_index_count += 6
	var lift := Vector3.UP * depth
	_mesh.set_color(GLAZING)
	_mesh.set_uv2(Vector2(width, depth))
	for k: int in [0, 1, 2, 2, 3, 0]:
		var x := start if k < 2 else end
		var y := 1. if k == 1 or k == 2 else 0.
		_mesh.set_uv(Vector2(x, y))
		_mesh.set_normal(_pivot.basis * (a if k < 2 else b))
		_mesh.add_vertex(_pivot * ((p if k < 2 else q) + lift * (y - .5)))

func _bay_window(center: Vector3, radius: float, depth: float) -> void:
	var top := Vector3.UP * depth * .5
	var a := Vector3.BACK
	var segments := 4 if _distant else 12
	for i in segments:
		var b := Vector3.BACK.rotated(Vector3.UP, (i + 1) * PI * .5 / segments)
		var p := center + a * radius
		var q := center + b * radius
		_pane(p, q, a, b, depth, -radius * PI * .5, float(i) / segments, float(i + 1) / segments)
		if _distant:
			a = b
			continue
		# The cast jambs and narrow seal close off the return at each end.
		if i == 0 or i == 11:
			var end := a if i == 0 else b
			var depth_in := .125 if radius > 1. else .08
			var middle := center + end * (radius - depth_in * .5 + .014)
			var size := Vector3(.045, depth + .043, depth_in)
			if i == 11: size = Vector3(size.z, size.y, size.x)
			_ledge(middle, size, DARK_TEAL)
		for sign_y: float in [-1., 1.]:
			var edge := top * sign_y
			var outer := .007
			var inner := .11 if radius > 1. else .033
			var v := p + a * outer + edge
			var w := q + b * outer + edge
			_face(v, w, q - b * inner + edge, p - a * inner + edge, Vector3.UP * sign_y, DARK_TEAL)
			_face(v, w, w - edge * .033, v - edge * .033, (a + b).normalized(), DARK_TEAL)
		if i == 4 or i == 8:
			var side := Vector3.UP.cross(a) * .018
			var l := p - side
			var r := p + side
			var bevel := a * .018
			_face(l - top + bevel, l + top + bevel, r + top + bevel, r - top + bevel, a, DARK_TEAL)
			_face(l - top, l + top, l + top + bevel, l - top + bevel, -side.normalized(), INK)
			_face(r - top, r + top, r + top + bevel, r - top + bevel, side.normalized(), INK)
		a = b

# A small set of reusable curved profiles gives the terraces, canopy and roof
# rooms a common visual language. Each section spans one quarter of the arc.
func _corner(center: Vector3, r: float, depth: float, tint: Color, lit := false) -> void:
	var top := Vector3.UP * depth * 0.5
	var a := Vector3.BACK
	if tint == GLAZING:
		_bay_window(center, r, depth)
		return
	var segments := 4 if _distant else 7
	for i in segments:
		var b := Vector3.BACK.rotated(Vector3.UP, (i + 1) * PI * .5 / segments)
		var p := center + a * r
		var q := center + b * r
		_face(p - top, p + top, q + top, q - top, (a + b).normalized(), tint, lit)
		if not lit:
			_face(center + top, p + top, q + top, center + top, Vector3.UP, tint)
			_face(center - top, p - top, q - top, center - top, Vector3.DOWN, tint.darkened(0.28))
		a = b

func _band(y: float, radius: float, depth: float, tint: Color, lit := false) -> void:
	const BEND := 3.33
	var start := Vector3(BEND, y, BEND)
	_corner(start, radius, depth, tint, lit)
	_ledge(Vector3(0, y, BEND + radius - 0.47), Vector3(BEND * 2.0, depth, 0.94), tint, lit)

# A rail follows the balcony edge, leaving open space above the planting.
func _guard(y: float, width: float, depth: float, metal: Color) -> void:
	const TURN := 3.33
	const RADIUS := 1.766
	_ledge(Vector3(0, y, TURN + RADIUS), Vector3(TURN * 2., depth, width), metal)
	var center := Vector3(TURN, y, TURN)
	var top := Vector3.UP * depth * .5
	var a := Vector3.BACK
	for k in 8:
		var b := Vector3.BACK.rotated(Vector3.UP, (k + 1) * PI / 16.)
		var u := center + a * (RADIUS - width * .5)
		var v := center + b * (RADIUS - width * .5)
		var w := center + b * (RADIUS + width * .5)
		var p := center + a * (RADIUS + width * .5)
		var out := (a + b).normalized()
		_face(p - top, p + top, w + top, w - top, out, metal)
		_face(u - top, u + top, v + top, v - top, -out, metal)
		_face(u + top, p + top, w + top, v + top, Vector3.UP, metal)
		_face(u - top, p - top, w - top, v - top, Vector3.DOWN, metal)
		a = b

func _balcony(y: float, light: Color) -> void:
	_band(y - 0.083, 1.95, 0.16, DARK_TEAL)
	_band(y, 2.02, 0.12, PEARL)
	_band(y + 0.072, 2.03, 0.032, light, true)
	if _distant: return
	_guard(y + .614, .065, .041, COPPER)
	_guard(y + .298, .027, .026, DARK_TEAL)
	for i in 13:
		_ledge(Vector3((i - 6) * .55, y + .328, 5.096), Vector3(.031, .55, .037), DARK_TEAL)
	for i in 5:
		var a := (i + 1) * PI / 12
		_ledge(Vector3(3.33 + 1.766 * sin(a), y + .328, 3.33 + 1.766 * cos(a)), Vector3(.031, .55, .037), DARK_TEAL)
	_flower_box(Vector3(2.329, y + .104, 5.316), "Coral")
	_flower_box(Vector3(-2.546, y + .104, 5.316), "Rose")

func _flower_box(base: Vector3, kind: String) -> void:
	if _distant: return
	if not _boxes.has(kind): _boxes[kind] = []
	_boxes[kind].append(Transform3D(_pivot.basis, _pivot * base))

func _box_batches() -> Array[MultiMesh]:
	var batches: Array[MultiMesh] = []
	for kind: String in _boxes:
		var plan := MultiMesh.new()
		plan.transform_format = MultiMesh.TRANSFORM_3D
		plan.mesh = WINDOW_BOXES.get_meta(kind)
		plan.instance_count = _boxes[kind].size()
		for i in plan.instance_count:
			plan.set_instance_transform(i, _boxes[kind][i])
		batches.append(plan)
	return batches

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
				if finish == GLAZING:
					_pane(Vector3(-half, dy, half + radius), Vector3(half, dy, half + radius), Vector3.BACK, Vector3.BACK, depth, 2. * half, 0., 1.)
				else:
					_ledge(Vector3(0, dy, half + radius - 0.26), Vector3(half * 2.0, depth, 0.52), finish, course == 4)
			if not _distant:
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

func architecture(lot: Node3D, height: float, wall: Color, business: bool, style: int, stock_id: int) -> int:
	var tile := Vector2i(floori(lot.position.x / 23.0), floori(lot.position.z / 23.0))
	var spin := tile == Vector2i(-1, -1)
	var resort := not business and (spin or tile == Vector2i(0, -2) or style == 1)
	var pavilion := 0
	if resort and tile != Vector2i(1, -3):
		pavilion = 2 if spin or tile == Vector2i(0, -2) else 1
	var key := [height, wall, business, style, pavilion, spin]
	if not _villas.has(key):
		_villas[key] = _villa(height, wall, business, style, pavilion, spin)
	var cornice := MeshInstance3D.new()
	cornice.name = "StreamlineFrontage"
	cornice.mesh = _villas[key][0]
	cornice.material_override = _trim
	ObjectValues.write(cornice, "trade_display", float(stock_id))
	cornice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(cornice)
	for plan: MultiMesh in _villas[key][1]:
		var plants := MultiMeshInstance3D.new()
		plants.name = "WindowBoxes" + plan.mesh.resource_name
		plants.multimesh = plan
		plants.material_override = _garden
		# Retain the distant flower clusters with their supporting ledge.
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lot.add_child(plants)
	return pavilion

func _villa(height: float, wall: Color, business: bool, style: int, pavilion: int, spin: bool) -> Array:
	_boxes.clear()
	_begin()
	# Keep the same outline and lit bands from a train or a high camera.
	# Both index buffers share vertices and use one draw per visible lot.
	_villa_shape(height, wall, business, style, pavilion, spin)
	var split := _index_count
	_distant = true
	_villa_shape(height, wall, business, style, pavilion, spin)
	_distant = false
	_mesh.index()
	var arrays := _mesh.commit_to_arrays()
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	arrays[Mesh.ARRAY_INDEX] = indices.slice(0, split)
	var far_indices := indices.slice(split)
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.043: far_indices})
	model.set_meta("distant_indices", far_indices.size())
	return [model, _box_batches()]

func _villa_shape(height: float, wall: Color, business: bool, style: int, pavilion: int, spin: bool) -> void:
	var rows := roundi((height - 1.3) / 1.55)
	var trim := INK if business else wall.darkened(0.36)
	var light: Color = [MELON, MINT, BRASS, Color("8cd6ff")][style]
	var rounded := pavilion != 0 or style == 2 or style == 1
	for side in 4:
		_pivot.basis = Basis(Vector3.UP, PI * side * 0.5)
		if rounded:
			# The outer face of each curved corner stays outside the
			# nine-metre footprint at the top and bottom of its arc.
			_corner(Vector3(3.72, height * 0.5 + 0.14, 3.72), 1.14, height, PEARL)
			_corner(Vector3(3.72, height + 0.13, 3.72), 1.37, 0.44, PEARL)
			for row in range(1, rows):
				var y := 1.22 + row * 1.55
				_corner(Vector3(3.72, y, 3.72), 1.178, 1.13, GLAZING)
			_corner(Vector3(3.72, 1.105, 3.72), 1.225, 1.36, GLAZING)
			for y: float in [0.31, 2.03, height + 0.22]:
				_corner(Vector3(3.72, y, 3.72), 1.333, 0.115, trim)
				_corner(Vector3(3.72, y + 0.09, 3.72), 1.36, 0.046, light, true)
		else:
			for bay: float in [-1.46, 1.46]:
				_ledge(Vector3(bay, height * 0.5 + 1.15, 4.56), Vector3(0.22, height - 2.02, 0.16), PEARL)
				if not _distant:
					_ledge(Vector3(bay, height * 0.5 + 1.15, 4.66), Vector3(0.073, height - 2.36, 0.063), trim)
		# Window brows throw a cool undercut beneath each storey.
		for row in range(1, rows):
			var y := 1.92 + 1.55 * row
			if pavilion and row == rows - 1 and (row > 1 or side != 0):
				_balcony(y - 1.297, light)
				_band(y + 0.026, 1.951, 0.119, PEARL)
				_band(y - 0.063, 1.879, 0.055, trim)
			elif rounded and not business:
				_ledge(Vector3(0, y, 4.63), Vector3(8.58, 0.088, 0.43), PEARL)
				_ledge(Vector3(0, y - 0.064, 4.615), Vector3(8.61, 0.051, 0.36), trim)
			elif not business:
				for x: float in [-2.95, 0, 2.95]:
					_ledge(Vector3(x, y, 4.66), Vector3(1.98, 0.097, 0.345), PEARL)
			if not business and row > 1 and not pavilion:
				_flower_box(Vector3(-2.95 if row % 2 else 2.95, y - 1.213, 4.932), "Ivory")
		for line in 3:
			_ledge(Vector3(0, height - 0.12 - line * 0.123, 4.56), Vector3(8.86, 0.055, 0.10), PEARL if line != 1 else trim)
		if business or style == 0:
			for i in 3:
				var rise := 0.9 + (0.68 if i == 1 else 0.0)
				_ledge(Vector3((i - 1) * 0.47, height + rise * 0.5, 4.47), Vector3(0.42, rise, 0.45), wall)
				_ledge(Vector3((i - 1) * 0.47, height + rise * 0.5, 4.71), Vector3(0.088, rise, 0.05), light, true)
		_ledge(Vector3(0, 2.019, 5.058), Vector3(8.51, 0.044, 0.054), light, true)
	if pavilion:
		_pavilion(height, wall, light, pavilion, spin)

func plant(parent: Node3D, at: Vector3, spread: float, variant: int) -> void:
	var node := MeshInstance3D.new()
	node.name = "StreetBorder"
	node.position = at
	var site := parent.to_global(at)
	node.rotation.y = site.x + site.z * 1.7
	node.scale = Vector3.ONE * spread
	node.mesh = _plants[posmod(variant, _plants.size())]
	node.custom_aabb = node.mesh.get_aabb().grow(.16)
	node.material_override = _foliage
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 58
	parent.add_child(node)
