extends RefCounted

const INK := Color("292945")
const IVORY := Color("fff0ce")
const PINK := Color("ff416e")
const MINT := Color("22ead1")
const SUN := Color("ffb42a")
const SKY := Color("4caeff")
const PALM_HEIGHT := 4.7
const PALM_SWITCH := 104.0

var city: Node3D
var _palm_mesh: ArrayMesh
var _distant_palm:ArrayMesh
var _palm_finish := ShaderMaterial.new()
var _display := SystemFont.new()
var _sphere := SphereMesh.new()
var _tube := CylinderMesh.new()
var _airship: Node3D
var _flight_time := 0.0

func _init(parent: Node3D) -> void:
	city = parent
	_display.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	_display.font_weight = 900
	_display.generate_mipmaps = true
	_sphere.radial_segments = 24
	_sphere.rings = 10
	_tube.height = 1.0
	_tube.radial_segments = 24
	_tube.rings = 1
	_palm_finish.shader = preload("res://scripts/palm.gdshader")
	_palm_finish.set_shader_parameter("bark",preload("res://assets/materials/palm_tree_bark_diff.jpg"))
	_palm_finish.set_shader_parameter("relief",preload("res://assets/materials/palm_tree_bark_nor_gl.jpg"))
	_palm_finish.set_shader_parameter("lamina",preload("res://assets/materials/island_tree_01_leaves_diff.jpg"))
	_palm_finish.set_shader_parameter("veins",preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"))

func display_font() -> Font:
	return _display

func crossing_panels(signals: Node3D) -> void:
	for junction: Vector2i in signals.walk_signs:
		for axis in 2:
			var sign: Label3D = signals.walk_signs[junction][axis]
			var timer: Label3D = signals.countdowns[junction][axis]
			var post := sign.get_parent() as Node3D
			var frame := Node3D.new()
			frame.rotation.y = -PI * 0.25 if axis == 0 else PI * 0.75
			post.add_child(frame)
			for label in [sign, timer]:
				label.reparent(frame, false)
				label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
				label.position = Vector3(0, 2.08 if label == sign else 1.93, 0.15)
				label.pixel_size = 0.0052 if label == sign else 0.0031
				label.outline_size = 0
				label.font = _display
			city.street_shadows.box(post.global_position + Vector3.UP * 1.32, Vector3(0.13, 2.64, 0.13))
			city.street_shadows.box(post.global_position + Vector3.UP * 2.77, Vector3(0.31, 0.79, 0.31))

func broadcast_blimp() -> void:
	_airship = Node3D.new()
	_airship.name = "DraftAirship"
	city.add_child(_airship)
	var hull := _shape(_airship, _sphere, Vector3.ZERO, Vector3(15.8, 6.22, 6.12), PINK)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/broadcast_hull.gdshader")
	hull.material_override = skin
	for side: float in [-1.0, 1.0]:
		var tail := Vector3(-6.8, side * 2.0, 0)
		city.block(_airship, tail, Vector3(2.68, 2.73, 0.31), PINK, false).rotation.z = side * 0.38
		city.block(_airship, tail + Vector3.UP * side * 0.53, Vector3(2.76, 0.58, 0.40), SUN, false, true).rotation.z = side * 0.38
		var call_sign: Label3D = city._sign(_airship, "97.3", Vector3(0, 0.12, 3.43 * side), 96, IVORY)
		call_sign.rotation.y = PI if side < 0 else 0.0
		call_sign.font = _display
		call_sign.pixel_size = 0.025
		city.lettering.mount(call_sign, 475.0)
		call_sign.outline_size = 12
		call_sign.outline_modulate = INK
		city.block(_airship, Vector3(0, -1.22, 2.96 * side), Vector3(4.52, 0.19, 0.29), MINT, false, true)
		city.block(_airship, Vector3(-7.41, 0, side * 1.2), Vector3(2.86, 0.22, 3.1), PINK, false)
	var cabin := Vector3(0, -3.16, 0)
	city.block(_airship, cabin, Vector3(4.65, 1.68, 1.8), INK, false)
	for x in 4:
		city.block(_airship, cabin + Vector3((x - 1.5) * 1.07, -0.28, 0), Vector3(0.82, 0.54, 1.89), MINT, false, true)
	_shape(_airship, _sphere, Vector3(7.8, 0, 0), Vector3.ONE * 0.52, SUN, true)
	city._batch_lot(_airship, false)
	advance_flight(0.0)

func advance_flight(delta: float) -> void:
	_flight_time = fposmod(_flight_time + delta, 214.0)
	var t := _flight_time * TAU / 214.0 - 0.097
	_airship.position = Vector3(71.0 * sin(t), 22.7 + sin(9.0 * t), -71.0 * cos(t))
	_airship.rotation = Vector3(0, -t, -0.045 + 0.026 * cos(t * 13.0))

func _shape(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, tint: Color, lit := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.scale = size
	part.material_override = city.material(tint, lit)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

# The street plan puts each central shop's usable entry on local +Z.
# Finish the other elevations as display windows before the lot is batched.
func display_windows(lot: Node3D) -> void:
	var precinct := lot.position in preload("res://scripts/motor_pool.gd").LOTS
	for wall in lot.get_children():
		if wall.get_class() != "Node3D" or wall.basis.z.z > .5: continue
		var center: Array[MeshInstance3D] = []
		var glass: Material
		for piece in wall.get_children():
			if not piece is MeshInstance3D or piece.mesh != city._cube: continue
			var at: Vector3 = piece.position
			if at.y > 2. or at.z < 4.5: continue
			if is_zero_approx(at.x):
				center.append(piece)
			elif piece.material_override == city._glass or city.shop_glass.has(piece.material_override):
				glass = piece.material_override
		if center.size() != 4 or not glass: continue
		# Remove the dummy door, glazing, push bar and pavement step. Fit
		# the existing jambs with a shallow display over the solid plinth.
		for piece in center: piece.free()
		# A separate police desk and garage occupy the rear of four lots.
		if precinct and wall.basis.z.z < -.5: continue
		city.block(wall, Vector3(0,1.36,4.678), Vector3(1.28,.94,.306), INK, false)
		var pane: MeshInstance3D = city.block(wall, Vector3(0,1.36,4.847), Vector3(1.15,.808,.038), city.GLASS, false)
		pane.material_override = glass
		city.block(wall, Vector3(0,1.61,4.878), Vector3(1.16,.038,.032), INK, false)
		city.block(wall, Vector3(0,.9,4.732), Vector3(1.49,.077,.414), city.CURB, false)
		city.block(wall, Vector3(0,.68,4.64), Vector3(1.53,.35,.311), INK, false)
		# Local +Z is left or right on the sides, directly behind the rear wall.
		var direction := roundf(wall.basis.x.z)
		var words := "SHOP ENTRY" if precinct else "ENTRANCE"
		if direction == 0.: words = "ENTRY AT FRONT"
		var label: Label3D = city._sign(wall, words, Vector3(-direction*.077,.68,4.802), 44, IVORY)
		label.name = "EntranceDirection"
		label.font = display_font()
		label.pixel_size = .0029 if direction == 0. else (.0034 if precinct else .0041)
		label.outline_size = 0
		city.lettering.mount(label, 26.)
		if direction == 0.: continue
		for sign_y: float in [-1.,1.]:
			var at := Vector3(direction*.622, .68+sign_y*.041, 4.807)
			var stripe: MeshInstance3D = city.block(wall, at, Vector3(.115,.038,.021), SUN, false, true)
			stripe.rotation.z = -direction * sign_y * .82

# Keep the street-level footprint, then change the silhouette above the awning.
# All the rectangular pieces join the existing per-lot MultiMesh batches.
func architecture(lot: Node3D, tile: Vector2i, height: float, color: Color, downtown: bool, industrial: bool, restaurant: bool, shop: int, historic := false) -> void:
	if not restaurant: display_windows(lot)
	var style := posmod(tile.x * 7 + tile.y * 3, 4)
	var accent: Color = [PINK, MINT, SUN, SKY][style]
	var width := 9.53
	if historic:
		if style == 3:
			_marquee(lot, ["SPIN", "FLY", "WASH", "BEAN", "SIP", "GLASS"][shop], accent, height)
		return
	if restaurant:
		city.block(lot, Vector3.UP * (height + 0.14), Vector3(9.65, 0.066, 9.65), MINT, false, true)
		if posmod(tile.x - tile.y, 4) == 2:
			_roof_burger(lot, height)
		return
	if industrial:
		# Warehouse sawtooth skylights, with amber hazard stripes on the edges.
		for x: float in [-2.55, 0.0, 2.55]:
			var panel: MeshInstance3D = city.block(lot, Vector3(x, height + 0.72, 0), Vector3(2.61, 0.13, 8.52), INK, false)
			panel.rotation.z = 0.31
			city.block(lot, Vector3(x + 1.17, height + 0.72, 0), Vector3(0.085, 0.78, 8.50), city.GLASS, false)
			city.block(lot, Vector3(x, height + 0.72, 4.27), Vector3(2.6, 0.11, 0.10), SUN, false).rotation.z = 0.31
		for x: float in [-4.23, 4.23]:
			for z: float in [-4.23, 4.23]:
				city.block(lot, Vector3(x, height * 0.5 + 0.14, z), Vector3(0.64, height, 0.64), INK, false)
				for i in 3:
					city.block(lot, Vector3(x, 0.38 + i * 0.39, z), Vector3(0.69, 0.16, 0.69), SUN, false)
		return

	# Stepped cornices, raised pilasters, and illuminated pinstripes.
	var cap := IVORY if not downtown else Color("80d3ed")
	city.block(lot, Vector3.UP * (height + 0.08), Vector3(width, 0.2, width), cap, false)
	city.block(lot, Vector3.UP * (height + 0.29), Vector3(width + 0.11, 0.078, width + 0.11), accent, false, true)
	for x: float in [-4.31, 4.31]:
		for z: float in [-4.31, 4.31]:
			var rise := height + (1.54 if downtown else (0.97 if style == 0 else 0.08))
			city.block(lot, Vector3(x, rise * 0.5 + 0.14, z), Vector3(0.61, rise, 0.61), cap, false)
			if style == 0 or downtown:
				city.block(lot, Vector3(x, rise + 0.18, z), Vector3(0.75, 0.18, 0.75), INK, false)
				city.block(lot, Vector3(x, rise + 0.28, z), Vector3(0.48, 0.075, 0.48), accent, false, true)
				city.block(lot, Vector3(x * 1.07, rise * 0.5 + 1.0, z * 1.07), Vector3(0.09, rise - 1.80, 0.09), accent, false, true)
	if (style == 1 and downtown) or style == 3:
		# Apartment terraces on the upper floors.
		for floor_index in range(2, roundi((height - 1.30) / 1.55)):
			var floor_y := 0.59 + floor_index * 1.55
			for side: float in [-1.0, 1.0]:
				var center := Vector3(0, floor_y, 4.74 * side)
				city.block(lot, center, Vector3(8.2, 0.12, 0.48), cap, false)
				city.block(lot, center + Vector3(0, 0.37, side * 0.19), Vector3(8.18, 0.08, 0.08), INK, false)
				for bay: float in [-4.0, -1.44, 1.44, 4.0]:
					city.block(lot, center + Vector3(bay, 0.20, 0.19 * side), Vector3(0.067, 0.36, 0.06), INK, false)
	if style == 2 and tile not in [Vector2i(-1, -1), Vector2i(0, -2)]:
		for i in 3:
			var size := Vector3(3.3 - i * 0.74, 0.44, 0.45)
			city.block(lot, Vector3(0, height + 0.53 + 0.37 * i, 4.33), size, color, false)
			city.block(lot, Vector3(0, height + 0.72 + 0.37 * i, 4.59), Vector3(size.x, 0.095, 0.15), cap, false)

	if tile == Vector2i(-1, -1) or downtown and style % 2 == 1 or style == 3:
		var words: String = ["SPIN", "FLY", "WASH", "BEAN", "SIP", "GLASS"][shop]
		if downtown:
			words = ["HOTEL", "TRADE", "METRO", "PLAY"][shop]
		_marquee(lot, words, accent, height)

func _marquee(lot: Node3D, words: String, accent: Color, height: float) -> void:
	var anchor := Node3D.new()
	anchor.name = "CornerMarquee"
	anchor.position = Vector3(4.94, 2.86 if words == "SPIN" else 2.44, 4.94)
	anchor.rotation.y = PI / 4.0
	lot.add_child(anchor)
	var body := minf(5.1, height - 1.61)
	if words == "SPIN":
		body = minf(3.08, body)
	var middle := Vector3.UP * (body * 0.5)
	city.register_camera_prop(anchor, middle, Vector3(1.31, body, 0.41))
	city.block(anchor, middle, Vector3(1.31, body, 0.41), INK, false)
	city.block(anchor, middle + Vector3.BACK * 0.22, Vector3(1.16, body - 0.14, 0.075), accent, false, true)
	city.block(anchor, middle + Vector3.BACK * 0.26, Vector3(1.02, body - 0.28, 0.06), INK, false)
	var pitch := (body - 0.47) / words.length()
	for i in words.length():
		var point := Vector3(0, 0.235 + pitch * (words.length() - i - 0.5), 0.309)
		var glyph: Label3D = city._sign(anchor, words[i], point, 64, IVORY)
		glyph.font = _display
		glyph.pixel_size = minf(0.015, pitch * 0.017)
		glyph.outline_size = 0
		city.lettering.mount(glyph, 182.0)
	var disk := Vector3(0, body + 0.56, 0)
	for i in 3:
		var size := 1.55 - 0.17 * i
		var color: Color = [INK, accent, INK][i]
		_shape(anchor, _tube, disk + Vector3.BACK * (0.152 * i), Vector3(size, 0.26, size), color, i == 1).rotation.x = PI * 0.5
	var center := disk + Vector3.BACK * 0.46
	if words == "SPIN":
		# A front-loading washer. The white highlight circles the drum.
		_shape(anchor, _tube, center, Vector3(0.98, 0.15, 0.98), MINT, true).rotation.x = PI * 0.5
		_shape(anchor, _tube, center + Vector3.BACK * 0.052, Vector3(0.76, 0.15, 0.76), Color("1569a7")).rotation.x = PI * 0.5
		var drum := Node3D.new()
		anchor.add_child(drum)
		drum.position = center + Vector3.BACK * 0.158
		for i in 5:
			var d := 0.165 - 0.023 * i
			_shape(drum, _sphere, Vector3(cos(i * 0.45), sin(i * 0.45), 0) * 0.248, Vector3(d, d, 0.07), IVORY, true)
		drum.create_tween().set_loops().tween_property(drum, "rotation:z", TAU, 2.24).from(0.0)
	else:
		for i in 4:
			var ray: MeshInstance3D = city.block(anchor, center, Vector3(0.09, 0.92 if i % 2 == 0 else 0.61, 0.064), SUN, false, true)
			ray.rotation.z = i * PI / 4.0

func _roof_burger(lot: Node3D, height: float) -> void:
	# A diner sign built as a freestanding sculpture, visible from every road.
	var post := Vector3(0, height + 1.1, 2.34)
	city.block(lot, post, Vector3(0.25, 1.55, 0.25), INK, false)
	var base := post + Vector3.UP * 1.34
	var bun := Color("ffb047")
	_shape(lot, _sphere, base + Vector3.UP * 0.34, Vector3(3.2, 1.61, 3.2), bun)
	_shape(lot, _sphere, base - Vector3.UP * 0.73, Vector3(3.1, 0.72, 3.1), bun)
	_shape(lot, _tube, base - Vector3.UP * 0.40, Vector3(3.22, 0.36, 3.22), Color("773444"))
	city.block(lot, base - Vector3.UP * 0.19, Vector3(2.68, 0.13, 2.68), SUN, false, true).rotation.y = PI * 0.23
	_shape(lot, _tube, base - Vector3.UP * 0.035, Vector3(3.02, 0.21, 3.02), Color("ed433b"))
	for i in 12:
		var normal := Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0))
		_shape(lot, _sphere, base + Vector3.UP * 0.10 + normal * 1.33, Vector3(0.91, 0.29, 0.91), Color("97dc37"))
		var spread := 0.59 if i % 2 == 0 else 1.24
		var y := 0.34 + 0.81 * sqrt(1.0 - pow(spread / 1.6, 2))
		_shape(lot, _sphere, base + normal * spread + Vector3.UP * y, Vector3(0.22, 0.14, 0.13), IVORY)
	city.register_camera_prop(lot, base, Vector3(3.3, 2.3, 3.3))

func palm_bounds() -> AABB:
	# Both levels must use the same center when testing the changeover.
	# Leave room for the crown's displacement in the wind shader.
	return _make_palm().get_aabb().merge(_make_palm(true).get_aabb()).grow(0.85)

func palm(parent: Node3D, at: Vector3, size: float) -> void:
	if _palm_mesh == null:
		_palm_mesh = _make_palm()
	var tree := MeshInstance3D.new()
	tree.mesh = _palm_mesh
	tree.material_override = _palm_finish
	tree.position = at
	tree.scale = Vector3.ONE * size
	var point := parent.to_global(at)
	tree.rotation.y = point.x * 1.05 + point.z * 0.26
	parent.add_child(tree)
	tree.custom_aabb = palm_bounds()
	tree.visibility_range_end = PALM_SWITCH
	var distant:=MeshInstance3D.new()
	distant.mesh=_make_palm(true)
	distant.material_override=_palm_finish
	distant.transform=tree.transform
	distant.custom_aabb = tree.custom_aabb
	distant.visibility_range_begin = PALM_SWITCH
	distant.visibility_range_end=495.
	distant.visibility_range_end_margin=20.
	distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(distant)
	var height := PALM_HEIGHT * size
	city.register_camera_prop(parent, at + Vector3.UP * height * 0.5, Vector3(0.29, height, 0.29))
	city.street_shadows.box(point + Vector3.UP * height * 0.5, Vector3(0.18, height, 0.18))
	var crown := tree.to_global(Vector3(0.19, PALM_HEIGHT, 0))
	for i in 6:
		var offset := Vector3(cos(i * PI / 3.0), 0, sin(i * PI / 3.0))
		for j in 4:
			var shade := (1.04 - j * 0.18) * size
			city.street_shadows.box(crown + offset * size * (0.11 + j * 0.48), Vector3(shade, 0.10, shade))

func wind(draft: Vector2) -> void:
	_palm_finish.set_shader_parameter("wind", draft)

# A mature coconut palm. The rachis rises in a long arc. Each individual
# leaflet folds along a central vein and hangs further toward the tip.
func _make_palm(far_tree := false) -> ArrayMesh:
	if not far_tree and _palm_mesh: return _palm_mesh
	if far_tree and _distant_palm:return _distant_palm
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5 if far_tree else 36
	var sides := 6 if far_tree else 17
	for i in rings:
		var u := float(i)/rings
		var v := (i+1.0)/rings
		var a := _stem(u)
		var b := _stem(v)
		var r := _radius(u)
		var s := _radius(v)
		for j in sides:
			var left := float(j)/sides
			var right := (j+1.0)/sides
			var x := Vector3.RIGHT.rotated(Vector3.UP,left*TAU)
			var y := Vector3.RIGHT.rotated(Vector3.UP,right*TAU)
			var pos := [a+x*r,a+y*r,b+y*s,b+x*s]
			var tex := [Vector2(left,4.35*u),Vector2(right,4.35*u),Vector2(right,4.35*v),Vector2(left,4.35*v)]
			mesh.set_color(Color(1,1,1,0))
			for k:int in [0,1,2,0,2,3]:
				var n:=x if k==0 or k==3 else y
				mesh.set_normal(n)
				mesh.set_tangent(Plane(n.z,0,-n.x,1))
				mesh.set_uv(tex[k])
				mesh.add_vertex(pos[k])
	var crown:=_stem(1.0)
	for i in (11 if far_tree else 23):
		var angle:=float(i)*2.39996+0.134*sin(i*3.32)
		var age:=float(i)/(10.0 if far_tree else 22.0)
		var axis:=Vector3(cos(angle),0,sin(angle))
		var side:=axis.cross(Vector3.UP)
		var reach:=2.39-1.43*pow(age,3.0)+0.24*cos(i*13.53)
		var lift:=1.58+age*2.21+sin(angle*7.4)*0.34
		var curve:=3.16-1.21*age+0.23*cos(i*9.3)
		var twist:=side*0.30*sin(i*4.33)
		var tint:=Color("376535").lerp(Color("91b143"),age).darkened(0.09+0.11*sin(i*17.1))
		if i<2 and not far_tree:
			tint=Color("97804d")
			reach*=0.65
			lift*=0.52
		var count:=7 if far_tree else 39
		for j in count:
			var u:=float(j)/count
			var v:=(j+1.0)/count
			var a:=crown+axis*reach*u+Vector3.UP*(lift*u-curve*u*u)+twist*u*u
			var b:=crown+axis*reach*v+Vector3.UP*(lift*v-curve*v*v)+twist*v*v
			if not far_tree:
				var radius:=side*lerpf(0.045,0.006,u)
				_blade(mesh,a-radius,a+radius,b+radius,b-radius,tint.lightened(0.17),u,v,4.0)
				if j<3: continue
			for edge:float in [-1.0,1.0]:
				var seed:=27.45*j+angle*47.0+edge*7.03
				var length:=pow(maxf(0.0,sin(PI*(u*0.88+0.055))),0.59)*(0.61+0.079*sin(seed))
				var sweep:=axis*(0.39+u*u*0.62)+side*edge*(0.96+0.085*cos(seed))
				var tip:=sweep*length-Vector3.UP*(0.063+length*(0.44+0.49*u+0.23*cos(seed*3.7)))
				var leaf:=tint.darkened(0.078*(1.0+cos(seed*5.76)))
				if far_tree:
					_blade(mesh,a,b,b+tip*0.81,a+tip,leaf)
				else:
					# Ragged older fronds expose their ribs through split or lost leaflets.
					if age<0.35 and sin(seed*34.2)>0.82: continue
					var mid:=sweep*length*0.58-Vector3.UP*length*(0.064+0.22*u+0.13*cos(seed*3.7))
					var r:=a.lerp(b,0.97+0.18*sin(seed))
					var delta:=(b-a)*0.144
					var left:=a+mid+delta
					var right:=r+mid-delta
					var point:=a+tip+delta*2.0+axis*(0.05*cos(seed*2.9))
					_blade(mesh,a,r,right,left,leaf,0.0,0.55)
					_blade(mesh,left,right,point+delta*0.11,point,leaf,0.55,1.0)
	mesh.index()
	var result:=mesh.commit()
	if not far_tree: _palm_mesh=result
	else:_distant_palm=result
	return result

func _stem(u:float) -> Vector3:
	return Vector3(u*u*0.19+sin(u*PI)*0.18,u*PALM_HEIGHT,sin(PI*u)*0.13)

func _radius(u:float) -> float:
	return 0.171-0.061*u+0.128*pow(1.0-u,18)+0.012*cos(u*59.0)+0.089*pow(u,13.0)

func _blade(mesh:SurfaceTool, a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,
		start:=0.0, end:=1.0, offset:=2.0) -> void:
	var normal:=(b-a).cross(c-a).normalized()
	if normal.y<0.0: normal=-normal
	mesh.set_normal((normal+Vector3.UP*0.32).normalized())
	mesh.set_tangent(Plane((b-a).normalized(),1.0))
	mesh.set_color(color)
	var pos:=[a,b,c,d]
	var tex:=[Vector2(0,start),Vector2(1,start),Vector2(1,end),Vector2(0,end)]
	for k:int in [0,1,2,0,2,3]:
		mesh.set_uv(tex[k]+Vector2(offset,0.0))
		mesh.add_vertex(pos[k])
