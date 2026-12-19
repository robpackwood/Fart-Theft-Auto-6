extends RefCounted

# A shared one-channel print of the block silhouettes, including street trees.
# Reuse it on every receiving surface without redrawing a forest of props into
# shadow cascades. All geometry here is static. Day and sunset each bake once.
const SIZE := 2048
const SPAN := 270.0
const HALF := Vector2.ONE * (SIZE * 0.5)

var volumes: Array[AABB] = []
var prints: Dictionary[bool, ImageTexture] = {}

func box(center: Vector3, size: Vector3) -> void:
	volumes.append(AABB(center - size * 0.5, size))

func apply(surfaces: Array, light: Vector3, dusk: bool, strength: float) -> void:
	if not prints.has(dusk):
		var cast := -Vector2(light.x, light.z) / maxf(light.y, 0.25)
		var mask := Image.create(SIZE, SIZE, false, Image.FORMAT_R8)
		for bounds in volumes:
			_stamp(mask, bounds, cast)
		mask.generate_mipmaps()
		prints[dusk] = ImageTexture.create_from_image(mask)
	for surface: ShaderMaterial in surfaces:
		surface.set_shader_parameter("street_print", prints[dusk])
		surface.set_shader_parameter("print_strength", strength)

func _stamp(mask: Image, bounds: AABB, cast: Vector2) -> void:
	var corners := PackedVector2Array()
	for i in 8:
		var at := bounds.get_endpoint(i)
		corners.append((Vector2(at.x, at.z) + at.y * cast) * (SIZE / SPAN) + HALF)
	var hull := Geometry2D.convex_hull(corners)
	if hull.size() < 4:
		return
	var box_2d := Rect2(hull[0], Vector2.ZERO)
	for point in hull:
		box_2d = box_2d.expand(point)
	for row in range(maxi(0, floori(box_2d.position.y)), mini(SIZE, ceili(box_2d.end.y))):
		var y := row + 0.5
		var left := SIZE
		var right := 0
		for i in hull.size() - 1:
			var a := hull[i]
			var b := hull[i + 1]
			if (y >= a.y) == (y >= b.y):
				continue
			var x := roundi(lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
			left = mini(left, maxi(0, x))
			right = maxi(right, mini(SIZE, x))
		if right > left:
			mask.fill_rect(Rect2i(left, row, right - left, 1), Color.WHITE)

# A second, oblique projection of the city. A pixel stores the elevation of
# the highest blocker on that light ray. This lets a runner cross into shade
# and lets the upper storeys catch light while a storefront stays in shadow.
const RANGE_M := 32.0
var roofs: Dictionary[bool, ImageTexture] = {}

func quarter_map(light: Vector3, dusk: bool) -> ImageTexture:
	if roofs.has(dusk):
		return roofs[dusk]
	var sheet := Image.create(SIZE, SIZE, false, Image.FORMAT_R8)
	var offset := -Vector2(light.x, light.z) / maxf(light.y, 0.19)
	var layer := 0.16 if not dusk else 0.10
	var active: Array[AABB] = volumes.duplicate()
	var y := layer
	while not active.is_empty() and y < RANGE_M:
		var color := Color(y / RANGE_M, 0.0, 0.0)
		var shift := offset * y
		for i in range(active.size() - 1, -1, -1):
			var item := active[i]
			if item.end.y < y:
				active.remove_at(i)
				continue
			if item.position.y > y:
				continue
			var margin := 0.17 if item.size.x > 5.0 else 0.0
			var corner := (Vector2(item.position.x, item.position.z) + shift + Vector2.ONE * margin) * (SIZE / SPAN) + HALF
			var size := (Vector2(item.size.x,item.size.z) - Vector2.ONE * 2.0 * margin) * (SIZE / SPAN)
			var rect := Rect2i(Vector2i(corner.round()), Vector2i(size.round().max(Vector2.ONE))).intersection(Rect2i(0,0,SIZE,SIZE))
			if rect.has_area():
				sheet.fill_rect(rect, color)
		y += layer
	sheet.generate_mipmaps()
	roofs[dusk] = ImageTexture.create_from_image(sheet)
	return roofs[dusk]
