extends RefCounted

# Each articulated part gets one indexed surface. UV holds the fabric treatment
# and ink weight. UV2 carries the direction around a sleeve or trouser leg.
enum { SOLID, STRIPE, JACKET, STUBBLE, METAL, LENS, HAIR, KNIT, LIP, TEETH, SOLE, THIGH, LEATHER, SKIN, COLLAR }
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var styles := PackedVector2Array()
var radial := PackedVector2Array()
var triangles := PackedInt32Array()

# Use value channels as dye variation, retaining each outfit's own hue.
static func dress(surface: ShaderMaterial, fabric: int, street:=false) -> void:
	# Each actor binds only the fabric they wear. Trousers still use denim.
	var base_color: Array[Texture2D] = [
		preload("res://assets/materials/denim_fabric_diff.jpg"),
		preload("res://assets/materials/ribbed_corduroy_diff.jpg"),
		preload("res://assets/materials/rough_linen_diff.jpg"),
		preload("res://assets/materials/poly_wool_herringbone_diff.jpg")]
	var relief: Array[Texture2D] = [
		preload("res://assets/materials/denim_fabric_nor_gl.jpg"),
		preload("res://assets/materials/ribbed_corduroy_nor_gl.jpg"),
		preload("res://assets/materials/rough_linen_nor_gl.jpg"),
		preload("res://assets/materials/poly_wool_herringbone_nor_gl.jpg")]
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("slub",load("res://assets/detail/slub.res"))
		surface.set_shader_parameter("indigo_grain",load("res://assets/detail/indigo.res"))
		surface.set_shader_parameter("nappa",load("res://assets/detail/nappa.res"))
		surface.set_shader_parameter("top_thread",load("res://assets/detail/lockstitch.res"))
		surface.set_shader_parameter("sole_relief",load("res://assets/detail/outsole.res"))
	surface.set_shader_parameter("fibre_color", base_color[fabric])
	if street:
		surface.set_shader_parameter("fold_field",preload("res://assets/detail/pressure.res"))
	else:
		surface.set_shader_parameter("rumple", preload("res://assets/materials/rumple.res"))
	surface.set_shader_parameter("weave", preload("res://assets/materials/jersey.res"))
	surface.set_shader_parameter("fibre_normal", relief[fabric])
	surface.set_shader_parameter("fibre_balance", [0.422,0.567,0.659,0.462][fabric])
	surface.set_shader_parameter("fibre_scale", [5.3,3.1,3.2,3.8][fabric])
	surface.set_shader_parameter("denim", preload("res://assets/materials/denim_fabric_diff.jpg"))
	surface.set_shader_parameter("denim_normal", preload("res://assets/materials/denim_fabric_nor_gl.jpg"))
	surface.set_shader_parameter("leather", preload("res://assets/materials/brown_leather_diff.jpg"))
	surface.set_shader_parameter("leather_normal", preload("res://assets/materials/brown_leather_nor_gl.jpg"))

func attach(parent: Node3D, finish: Material) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = bake()
	piece.material_override = finish
	parent.add_child(piece)

func bake() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = positions
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = styles
	data[Mesh.ARRAY_TEX_UV2] = radial
	data[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh

# A profile runs from the floor up. Each row is height, half width,
# half depth, then the fore/aft offset of the section.
func shape(rows: Array, tint: Color, style: int = SOLID, weight := 1.0, segments := 24, transform := Transform3D.IDENTITY) -> void:
	var start := positions.size()
	for row in rows:
		for column in segments:
			var angle := column * TAU / segments
			var out := Vector2(sin(angle), cos(angle))
			positions.append(transform * Vector3(row[1] * out.x, row[0], row[2] * out.y + row[3]))
			radial.append(out)
	_connect(start, rows.size(), segments, tint, Vector2(style, weight))

func oval(center: Vector3, radius: Vector3, tint: Color, weight := 0.0, tilt := 0.0, style: int = SOLID, segments := 14) -> void:
	var rows := []
	var count := maxi(5, segments / 2)
	for i in count + 1:
		var angle := (float(i) / count - 0.5) * (PI - 0.003)
		rows.append([sin(angle) * radius.y, cos(angle) * radius.x, cos(angle) * radius.z, 0.0])
	shape(rows, tint, style, weight, segments, Transform3D(Basis(Vector3.BACK, tilt), center))

# Curves are tessellated once at build time. Interpolate the radius with the
# same spline as the centre so the fill and silhouette round together.
func curve(points: Array, widths: Array, tint: Color, weight := 0.0, style: int = SOLID, segments := 10) -> void:
	var path := []
	var radii := []
	for i in points.size() - 1:
		var previous := maxi(0, i - 1)
		var next := mini(i + 2, points.size() - 1)
		for j in 3:
			var u := j / 3.0
			path.append(points[i].cubic_interpolate(points[i + 1], points[previous], points[next], u))
			radii.append(maxf(0.0001, cubic_interpolate(widths[i], widths[i + 1], widths[previous], widths[next], u)))
	path.append(points.back())
	radii.append(widths.back())
	sweep(path, radii, tint, weight, style, segments)

# Each column is X, bottom Y, top Y and Z. Run right to left for +Z.
func ribbon(columns: Array, tint: Color, style: int) -> void:
	var start := positions.size()
	for i in columns.size():
		var point: Vector4 = columns[i]
		var tangent: Vector4 = columns[mini(i + 1, columns.size() - 1)] - columns[maxi(0, i - 1)]
		var normal := Vector3(tangent.w, 0.0, -tangent.x).normalized()
		for j in 2:
			positions.append(Vector3(point.x, point.y if j == 0 else point.z, point.w))
			normals.append(normal)
			styles.append(Vector2(style, 0.0))
			colors.append(tint)
			radial.append(Vector2(float(i) / (columns.size() - 1), j))
		if i > 0:
			var k := start + i * 2
			triangles.append_array(PackedInt32Array([k - 2, k, k + 1, k - 2, k + 1, k - 1]))

# Tapered sweeps for curls, piping and facial lines. Transport the first
# transverse axis along the path to prevent its sections flipping.
func sweep(points: Array, widths: Array, tint: Color, weight := 0.0, style: int = SOLID, segments := 9) -> void:
	var start := positions.size()
	var axis := Vector3.RIGHT
	for row in points.size():
		var direction: Vector3 = points[mini(row + 1, points.size() - 1)] - points[maxi(0, row - 1)]
		direction = direction.normalized()
		if absf(axis.dot(direction)) > 0.995:
			axis = Vector3.UP if absf(direction.y) < 0.9 else Vector3.BACK
		axis = axis.slide(direction).normalized()
		var second := axis.cross(direction)
		for column in segments:
			var angle := column * TAU / segments
			var out := Vector2(sin(angle), cos(angle))
			positions.append(points[row] + (axis * out.x + second * out.y) * widths[row])
			radial.append(out)
	_connect(start, points.size(), segments, tint, Vector2(style, weight))

func _connect(start: int, rows: int, columns: int, tint: Color, treatment: Vector2) -> void:
	for row in rows:
		var first := start + row * columns
		for column in columns:
			var current := first + column
			var next := first + (column + 1) % columns
			var across := positions[next] - positions[first + (column + columns - 1) % columns]
			var along := positions[current + (columns if row < rows - 1 else 0)] - positions[current - (columns if row > 0 else 0)]
			normals.append(across.cross(along).normalized())
			colors.append(tint)
			styles.append(treatment)
			if row < rows - 1:
				triangles.append_array(PackedInt32Array([current, current + columns, next, next, current + columns, next + columns]))
