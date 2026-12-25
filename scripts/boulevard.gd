extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

const INK := Color("292945")
const IVORY := Color("fff0ce")
const PINK := Color("ff416e")
const MINT := Color("22ead1")
const SUN := Color("ffb42a")
const SKY := Color("4caeff")
const PALM_HEIGHT := 4.7
const PALM_SWITCH := 104.0

var city: Node3D
var districts := preload("res://scripts/district_details.gd").new()
var _palm_mesh:ArrayMesh=preload("res://assets/detail/coconut.res")
var _distant_palm:ArrayMesh=_palm_mesh.get_meta("grove")
var _species:Array[ArrayMesh]=[_palm_mesh,preload("res://assets/detail/sabal.res"),preload("res://assets/detail/phoenix.res")]
var _palm_finish := ShaderMaterial.new()
var _stone_finish := ShaderMaterial.new()
var _wrought := StandardMaterial3D.new()
var _display := SystemFont.new()
# Same order as Frontage, with two restaurant finishes.
const CABINETS := preload("res://assets/detail/cabinets.res")
const CASE_NAMES := ["Arcade","Paris","Coast","Foundry","Exchange","Sliders","Burritos"]
const CONDENSER := preload("res://assets/detail/condenser.res")
var cooling := ShaderMaterial.new()
var motor_angle := 0.0
var cabinet_finish := ShaderMaterial.new()
var _diner_finish := ShaderMaterial.new()
const MARQUEES := preload("res://assets/detail/marquees.res")
var _neon_finish := ShaderMaterial.new()
var _drum_angle := 0.0
const AIRSHIP := preload("res://assets/detail/airship.res")
var _flight_finish := ShaderMaterial.new()
var _airship: Node3D
var _flight_time := 0.0

func _init(parent: Node3D) -> void:
	city = parent
	cooling.shader = preload("res://scripts/condenser.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		cooling.set_shader_parameter("finish_cooling_fins",load("res://assets/detail/cooling_fins.res"))
	preload("res://scripts/surface_library.gd").metal(cooling)
	cabinet_finish.shader = preload("res://scripts/shop_case.gdshader")
	cabinet_finish.set_shader_parameter("limestone",preload("res://assets/detail/limestone.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		cabinet_finish.set_shader_parameter("oak_rays",load("res://assets/detail/quartersawn.res"))
	preload("res://scripts/surface_library.gd").stone(cabinet_finish)
	preload("res://scripts/surface_library.gd").metal(cabinet_finish)
	preload("res://scripts/surface_library.gd").timber(cabinet_finish)
	_neon_finish.shader = preload("res://scripts/marquee.gdshader")
	preload("res://scripts/surface_library.gd").metal(_neon_finish)
	_flight_finish.shader = preload("res://scripts/broadcast_hull.gdshader")
	_flight_finish.set_shader_parameter("frequency", AIRSHIP.get_meta("frequency"))
	preload("res://scripts/surface_library.gd").metal(_flight_finish)
	_display.font_names = PackedStringArray(["Arial Black", "Segoe UI Black", "Arial"])
	_display.font_weight = 900
	_display.generate_mipmaps = true
	_diner_finish.shader = preload("res://scripts/diner_slider.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_diner_finish.set_shader_parameter("crust_detail",load("res://assets/detail/baked_crust.res"))
	preload("res://scripts/surface_library.gd").metal(_diner_finish)
	_wrought.vertex_color_use_as_albedo = true
	_wrought.vertex_color_is_srgb = true
	_wrought.metallic = .63
	_wrought.roughness = .41
	_stone_finish.shader = preload("res://scripts/window_surround.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_stone_finish.set_shader_parameter("finish_mill_finish",load("res://assets/detail/mill_finish.res"))
	_stone_finish.set_shader_parameter("limestone", preload("res://assets/detail/limestone.res"))
	_palm_finish.shader = preload("res://scripts/palm.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_palm_finish.set_shader_parameter("cork",load("res://assets/detail/bark_scales.res"))
		_palm_finish.set_shader_parameter("leaf_cells",load("res://assets/detail/lamella.res"))
	_palm_finish.set_shader_parameter("pinnae",preload("res://assets/detail/pinnae.res"))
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
	var craft := MeshInstance3D.new()
	craft.name = "Broadcast"
	craft.mesh = AIRSHIP
	craft.material_override = _flight_finish
	craft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_airship.add_child(craft)
	advance_flight(0.0)

func advance_flight(delta: float) -> void:
	_drum_angle = fposmod(_drum_angle + delta * TAU / 2.24, TAU)
	_neon_finish.set_shader_parameter("drum", _drum_angle)
	_flight_time = fposmod(_flight_time + delta, 214.0)
	frame_flight(_flight_time)

func frame_flight(at := _flight_time) -> void:
	var t := at * TAU / 214.0 - 0.097
	# Keep the skids clear of the high Crosstown train and Junction canopy.
	_airship.position = Vector3(71.0 * sin(t), 26.1 + 0.52 * sin(9.0 * t), -71.0 * cos(t))
	_flight_finish.set_shader_parameter("flight", at)
	_airship.rotation = Vector3(0, -t, -0.045 + 0.026 * cos(t * 13.0))

func turn_fans(delta: float) -> void:
	motor_angle = fposmod(motor_angle + delta * TAU * 1.88, TAU)
	cooling.set_shader_parameter("motor", motor_angle)
	districts.finish.set_shader_parameter("motor",motor_angle)

# The street plan puts each central shop's usable entry on local +Z.
# Finish the other elevations as display windows before the lot is batched.
func display_windows(lot: Node3D, walls: Array[Node3D], style: int, taco: bool, glass: Material) -> void:
	var model: Mesh = CABINETS.get_meta(CASE_NAMES[style + int(taco)])
	var precinct := lot.position in preload("res://scripts/motor_pool.gd").LOTS
	var bays: Array[Transform3D] = []
	var guards: Array[Transform3D] = []
	for wall in walls:
		for piece in wall.get_children():
			if not piece is MeshInstance3D or piece.mesh != city._cube: continue
			var at: Vector3 = piece.position
			# The backing panel gives the exact clear width before batching.
			# Keep the shop signs, front doors and police bays unobstructed.
			if at.y < 4.4 and is_equal_approx(at.z,4.51) and is_equal_approx(piece.scale.y,1.22):
				if not (precinct and wall.basis.z.z < -.5 and at.y < 2.):
					var fit := Basis.from_scale(Vector3(piece.scale.x/1.76,1.,1.))
					var opening: Transform3D = wall.transform*Transform3D(fit,at)
					# A separate system now frames every upper opening, including
					# the street-facing ones above the third floor.
					if at.y<2.:bays.append(opening)
					# Clear the entry signs and the occupied pavement. Retain
					# each facade's rhythm across the three upper bays.
					var pattern := posmod(roundi(lot.position.x/23.)+roundi(lot.position.z/23.),3)
					if not precinct and at.y>2. and districts.guard(style,wall.basis.z,at.x) and (pattern==0 or (pattern==1 and absf(at.x)>1.)):
						guards.append(opening)
		# A rear counter at the precincts takes the place of a display.
		if precinct and wall.basis.z.z < -.5: continue
		var frame := MeshInstance3D.new()
		frame.mesh = model
		frame.material_override = cabinet_finish
		frame.position.z = 4.5
		frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(frame)
		city.facade_batches.decal(frame, preload("res://scripts/facade_batches.gd").Kind.FIXED)
		# The rear wall and the loading side of mills have wall-mounted
		# equipment. Do not put brackets through police counter windows.
		if wall.basis.z.z < -.5 or (style == preload("res://scripts/frontage.gd").MILL and wall.basis.z.x > .5):
			var unit := MeshInstance3D.new()
			unit.mesh = CONDENSER
			unit.material_override = cooling
			unit.position = Vector3(1.342, 1.43, 4.696)
			unit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(unit)
			city.facade_batches.decal(unit, preload("res://scripts/facade_batches.gd").Kind.FIXED)
		var pane: MeshInstance3D = city.block(wall, Vector3(0,1.36,4.847), Vector3(1.15,.808,.038), city.GLASS, false)
		pane.material_override = glass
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
	if bays.is_empty(): return
	var trim := MultiMesh.new()
	trim.transform_format=MultiMesh.TRANSFORM_3D
	trim.use_custom_data=true
	trim.use_colors=true
	trim.mesh=preload("res://assets/detail/surround.res")
	trim.instance_count=bays.size()
	for i in bays.size():
		trim.set_instance_transform(i,bays[i])
		trim.set_instance_color(i,Color.WHITE)
		trim.set_instance_custom_data(i,Color(fposmod(i*.213,1.),fposmod(i*.561,1.),float(lot.position.x>46.),1.))
	var frames := MultiMeshInstance3D.new()
	frames.name="WindowSurrounds"
	frames.multimesh=trim
	frames.material_override=_stone_finish
	frames.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(frames)
	if guards.is_empty(): return
	var iron := MultiMesh.new()
	iron.transform_format = MultiMesh.TRANSFORM_3D
	iron.mesh = preload("res://assets/detail/railing.res")
	iron.instance_count = guards.size()
	var bounds: AABB = guards[0]*iron.mesh.get_aabb()
	for i in guards.size():
		var rail_bounds: AABB = guards[i]*iron.mesh.get_aabb()
		bounds = bounds.merge(rail_bounds)
		iron.set_instance_transform(i,guards[i])
	iron.custom_aabb = bounds
	var rails := MultiMeshInstance3D.new()
	rails.name = "UpperWindowGuards"
	rails.multimesh = iron
	rails.material_override = _wrought
	# Four levels end with a 24-triangle guard. Keep the ironwork
	# on the wall even when the thin pickets are below pixel size.
	rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(rails)

# Keep the street-level footprint, then change the silhouette above the awning.
# All the rectangular pieces join the existing per-lot MultiMesh batches.
func architecture(lot: Node3D, tile: Vector2i, height: float, color: Color, downtown: bool, industrial: bool, restaurant: bool, shop: int, historic := false) -> void:
	var style := posmod(tile.x * 7 + tile.y * 3, 4)
	var accent: Color = [PINK, MINT, SUN, SKY][style]
	var width := 9.53
	if historic:
		if style == 3:
			_marquee(lot, ["SPIN", "FLY", "WASH", "BEAN", "SIP", "GLASS"][shop], accent, height)
		return
	if restaurant:
		if tile in city.island.PALACES or posmod(tile.x - tile.y, 4) == 2:
			_roof_burger(lot, height)
		return
	if industrial:
		districts.foundry(city,lot,tile)
		return

	# Stepped cornices, raised pilasters, and illuminated pinstripes.
	var cap:Color = IVORY
	if downtown:
		# Keep the saturated colour on the signs and evening lights.
		# The piers are stone, with a different cast across the district.
		cap=[Color("999895"),Color("9c9990"),Color("7b858b"),Color("948777")][style]
		accent=accent.lerp(Color("edcc92"),.56)
	city.block(lot, Vector3.UP * (height + 0.08), Vector3(width, 0.2, width), cap, false)
	city.block(lot, Vector3.UP * (height + 0.29), Vector3(width + 0.11, 0.078, width + 0.11), accent, false, true)
	# The rounded bays cover the corners of the square floor plate. Keep
	# the diagonal of each pier inside the radius, clear of the glazing.
	var wrap := style in [1, 2] or tile in [Vector2i(-1, -1), Vector2i(0, -2)]
	var pier := .40 if wrap else .61
	for x: float in [-4.31, 4.31]:
		for z: float in [-4.31, 4.31]:
			var rise := height + (1.54 if downtown else (0.97 if style == 0 else 0.08))
			city.block(lot, Vector3(x, rise * 0.5 + 0.14, z), Vector3(pier, rise, pier), cap, false)
			if style == 0 or downtown:
				city.block(lot, Vector3(x, rise + 0.18, z), Vector3(0.75, 0.18, 0.75), INK, false)
				city.block(lot, Vector3(x, rise + 0.28, z), Vector3(0.48, 0.075, 0.48), accent, false, true)
				if not wrap:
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
	var cabinet := MeshInstance3D.new()
	cabinet.name = "Neon"
	cabinet.mesh = MARQUEES.get_meta(words + str(roundi(body * 100.0)))
	cabinet.material_override = _neon_finish
	ObjectValues.write(cabinet, "edging", Vector3(accent.r, accent.g, accent.b))
	ObjectValues.write(cabinet, "badge_height", body + 0.56)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(cabinet)
	var pitch := (body - 0.47) / words.length()
	for i in words.length():
		var point := Vector3(0, 0.235 + pitch * (words.length() - i - 0.5), 0.256)
		var glyph: Label3D = city._sign(anchor, words[i], point, 64, IVORY)
		glyph.font = _display
		glyph.pixel_size = minf(0.015, pitch * 0.017)
		glyph.outline_size = 0
		city.lettering.mount(glyph, 182.0)

func _roof_burger(lot: Node3D, height: float) -> void:
	var base := Vector3(0.0, height + 2.44, 2.34)
	var sculpture := MeshInstance3D.new()
	sculpture.name = "Slider"
	sculpture.position = base
	sculpture.mesh = preload("res://assets/detail/slider.res")
	sculpture.material_override = _diner_finish
	sculpture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(sculpture)
	city.register_camera_prop(lot, base, Vector3(3.3, 2.3, 3.3))

func palm_species(at: Vector3) -> int:
	# Stable by address, independent of the lot generator's random stream.
	# Keep more coconuts around the fringe of the island.
	var x:=floori(at.x/23.)
	var z:=floori(at.z/23.)
	var plot:=posmod(5*x+11*z+x*z+3*(x^z),17)
	var fringe:=Vector2(at.x,at.z).length_squared()>670.*670.
	if plot<(10 if fringe else 6):return 0
	return 1 if plot<(14 if fringe else 11) else 2

func palm_bounds(species:=0) -> AABB:
	# Both levels must use the same center when testing the changeover.
	# Leave room for the crown's displacement in the wind shader.
	return _make_palm(false,species).get_aabb().merge(_make_palm(true,species).get_aabb()).grow(0.85)

func palm(parent: Node3D, at: Vector3, size: float) -> void:
	var tree := MeshInstance3D.new()
	var point := parent.to_global(at)
	var species := palm_species(point)
	tree.mesh = _make_palm(false,species)
	tree.material_override = _palm_finish
	tree.position = at
	tree.scale = Vector3.ONE * size
	tree.rotation.y = point.x * 1.05 + point.z * 0.26
	parent.add_child(tree)
	tree.custom_aabb = palm_bounds(species)
	tree.visibility_range_end = PALM_SWITCH
	tree.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shadow:=MeshInstance3D.new()
	shadow.name="PalmShadow"
	shadow.mesh=_make_palm(true,species)
	shadow.custom_aabb=tree.custom_aabb
	shadow.material_override=_palm_finish
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow.visibility_range_end=PALM_SWITCH
	tree.add_child(shadow)
	var distant:=MeshInstance3D.new()
	distant.mesh=shadow.mesh
	distant.material_override=_palm_finish
	distant.transform=tree.transform
	distant.custom_aabb = tree.custom_aabb
	distant.visibility_range_begin = PALM_SWITCH
	distant.visibility_range_end=495.
	distant.visibility_range_end_margin=20.
	distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(distant)
	preload("res://scripts/street_detail.gd").grove(tree,distant)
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

# Outer groves and the town square share these indexed Blender surfaces.
func _make_palm(far_tree := false, species:=0) -> ArrayMesh:
	if not far_tree:return _species[species]
	return _distant_palm if species==0 else _species[species].get_meta("grove")
