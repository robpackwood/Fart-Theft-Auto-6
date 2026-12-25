extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Paint := preload("res://scripts/road_markings.gd")
const Streets := preload("res://scripts/island_streets.gd")
var game: Driver
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, detail: String) -> void:
	if ok:
		print("OK ", detail)
	else:
		failures += 1
		push_error(detail)

func pavement() -> void:
	var city := game.city
	# Headless does not retain MultiMesh instance transforms. Check the
	# generating poses against the installed batches and their live bounds.
	var grid := Paint.new(city)
	var lanes: MultiMeshInstance3D = city.get_node("RoadMarkings_Centerlines")
	var zebra: MultiMeshInstance3D = city.get_node("RoadMarkings_Crossings")
	var blocks: int = city.HALF_CITY * 2
	var segments := blocks * (blocks + 1) * 2
	var expected: int = segments * 9 * 2 + city.signals.junctions.size() * 16
	check(grid.dashes.size() == segments * 3 and grid.crossings.size() == expected
		and lanes.multimesh.instance_count == grid.dashes.size() and zebra.multimesh.instance_count == expected
		and lanes.multimesh.mesh is PlaneMesh and lanes.multimesh.mesh == zebra.multimesh.mesh,
		"Every city block has dashes and both crossings, with one quad per stencil in two batches")
	var covered := true
	for draw: MultiMeshInstance3D in [lanes, zebra]:
		covered = covered and draw.visibility_range_end == 0.0 and draw.visibility_range_begin == 0.0
		covered = covered and draw.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for pose: Transform3D in (grid.dashes if draw == lanes else grid.crossings):
			covered = covered and draw.custom_aabb.has_point(pose.origin)
	for name in ["TactileCrossingPads", "StormGrates"]:
		covered = covered and city.get_node(name).visibility_range_end == 0.0
	check(covered, "The final detail pass preserves every district-wide pavement batch")
	var paint := {}
	for pose: Transform3D in grid.dashes + grid.crossings:
		paint[Vector2i((Vector2(pose.origin.x, pose.origin.z) * 100.0).round())] = true
	var entry := true
	var extent: float = city.BLOCK * city.HALF_CITY
	for direction in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		for offset: float in [-extent, 0.0, extent]:
			var corner: Vector3 = direction * extent + direction.cross(Vector3.UP) * offset
			var stripe: Vector3 = corner - direction * city.CROSSING_OFFSET
			var dash: Vector3 = corner - direction * 7.0
			for point: Vector3 in [stripe, dash]:
				game.camera.position = point + direction * 22.0 + Vector3.UP * 2.4
				game.camera.look_at(point)
				entry = entry and game.camera.is_position_in_frustum(point)
				entry = entry and paint.has(Vector2i((Vector2(point.x, point.z) * 100.0).round()))
	check(entry, "All four roads and corners have paint ahead of the camera outside the old culling radius")
	var outside := 0.0
	var tips := 0
	for pose: Transform3D in grid.crossings:
		if is_equal_approx(pose.origin.z, city.CROSSING_OFFSET) and absf(pose.origin.x) < 5.0:
			outside = maxf(outside, absf(pose.origin.x) + pose.basis.x.length() * 0.5)
		if is_equal_approx(pose.origin.z, 7.64) and absf(pose.origin.x - 2.12) < 0.3:
			var tip := pose * (Vector3.FORWARD * 0.5)
			if absf(tip.x - 2.12) < 0.02 and tip.z < pose.origin.z:
				tips += 1
	check(outside > 3.0 and outside < city.CROSSING_OFFSET - city.CROSSING_STRIPE.z * 0.5,
		"Perpendicular zebra stripes no longer intersect at the corners")
	check(tips == 2, "Arrow wings meet on the lane centerline toward the stop bar")

func _mid_fade(sign: Label3D) -> bool:
	# At 86% of the range the sign is halfway through its fade. Forward+
	# applies it on the GPU, so the label's own alpha must stay opaque.
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		return sign.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF \
			and is_equal_approx(sign.visibility_range_end_margin, sign.visibility_range_end * 0.28) \
			and is_equal_approx(sign.modulate.a, 1.0)
	return sign.modulate.a > 0.35 and sign.modulate.a < 0.65

func signage() -> void:
	var city := game.city
	var ready := true
	for post: Node3D in city.street_signs:
		var frame: MeshInstance3D = post.get_node("PaintedFrame")
		ready = ready and frame.mesh == city.fittings.CASTINGS.get_meta("Names") and frame.mesh.get_surface_count() == 1
		ready = ready and frame.visibility_range_end - frame.visibility_range_end_margin >= 195.0
		for label: Label3D in post.find_children("*", "Label3D", true, false):
			var reach := 82.0 if label.name.begins_with("District") else 105.0
			ready = ready and label.visibility_range_end >= reach
	check(ready and city.street_signs.size() == 81, "Street names and district plates arrive well before the next turn")
	var signals := city.signals
	var sign: Label3D = signals.walk_signs[Vector2i.ZERO][0]
	var timer: Label3D = signals.countdowns[Vector2i.ZERO][0]
	var curb: Label3D = signals.curb_symbols[Vector2i.ZERO][0]
	check(minf(sign.visibility_range_end, minf(timer.visibility_range_end, curb.visibility_range_end)) >= 46.0,
		"Signal lettering reaches two full blocks")
	game.camera.position = sign.global_position + sign.global_basis.z * sign.visibility_range_end * 0.86
	game.camera.look_at(sign.global_position)
	city.lettering.update(game.camera)
	var before := sign.modulate.a
	var message := sign.text
	signals.update(city, 8.0)
	check(message != sign.text and _mid_fade(sign) and is_equal_approx(before, sign.modulate.a),
		"A changing WALK signal retains its ongoing distance fade")
	var parking := game.shop_parking_marker
	game._update_shop_parking_marker()
	var routed := not parking.visible
	for part in parking.get_children():
		routed = routed and part.visibility_range_end >= (80.0 if part is Label3D else 110.0)
	check(routed, "Shop parking has an early approach range and stays hidden without a driving destination")

func venue_signs() -> void:
	var gate: Label3D
	var logo: Label3D
	for label: Label3D in game.midway.find_children("*", "Label3D", true, false):
		if label.text == "WIND BREAK":
			gate = label
		if label.text == "97.3":
			logo = label
	check(gate != null and gate.visibility_range_end >= 150.0 and logo != null and logo.visibility_range_end >= 130.0,
		"The gateway and wheel lettering extend beyond the small food booths")
	if not gate or not logo:
		return
	var jug: MeshInstance3D = game.backlot.can
	var ink: Label3D
	for label:Label3D in game.backlot.find_children("*","Label3D",true,false):
		if label.text=="P R O P S":ink=label
	check(ink!=null,"The props counter still has its world-space sign")
	if not ink:return
	var shared := ink.font == gate.font and gate.font != preload("res://scripts/press.gd").typeface(true)
	check(shared and gate.font.base_font.generate_mipmaps and logo.font.generate_mipmaps,
		"Signs share filtered street fonts without changing the menu typeface")
	if game.city.forward_lighting.active:
		var filtered:=true
		var all_signs:=game.find_children("*","Label3D",true,false)
		for label:Label3D in all_signs:
			var face:=label.font
			if face is FontVariation:face=face.base_font
			filtered=filtered and face!=null and face.multichannel_signed_distance_field \
				and face.msdf_size>=96 and face.generate_mipmaps \
				and label.texture_filter==BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		check(filtered and all_signs.size()>100,"World type stays sharp on signs, props and mission markers")
		check(root.oversampling_override>=2. and not preload("res://scripts/air_type.gd").BODY.multichannel_signed_distance_field,
			"Menus retain their own oversampled 2D font")
	var fading := true
	for sign: Label3D in [gate, logo, ink]:
		game.camera.position = sign.global_position + sign.global_basis.z.normalized() * sign.visibility_range_end * 0.86
		game.camera.look_at(sign.global_position)
		game.city.lettering.update(game.camera)
		fading = fading and _mid_fade(sign)
	check(fading, "Venue lettering fades as it recedes")
	var surface:=jug.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV2]
	var sides:=0
	for i in tags.size():
		if tags[i].x==7. and absf(points[i].z)>.118:
			sides|=1 if points[i].z<0. else 2
	check(sides==3 and jug.get_child_count()==0 and jug.visibility_range_end==47.,
		"Both GAS stamps are part of the mould and retire with the jug")

func hints() -> void:
	var marker := game.game_interface.gameplay.get_node("InteractionMarkers")
	var old := game.player.position
	game.camera.position = old + Vector3(0, 3, 8)
	game.camera.look_at(old + Vector3.RIGHT * 4.0)
	marker.origin = old
	marker.clock = 1.0
	marker._offer(old + Vector3.RIGHT * 9.0, 4.0, "Test")
	marker._process(0.01)
	var first: float = marker.approach
	game.player.position += Vector3.RIGHT * 0.2
	marker._process(0.01)
	check(marker.candidate.is_finite() and not marker.ready_to_act and marker.key.is_empty()
		and first > 0.0 and marker.approach > first and marker.clock > 0.9,
		"Walking locator fades between proximity scans without enabling interaction")
	game.player.position = old
	game.current_car = game.cars[0]
	marker.origin = game.current_car.position
	marker.nearest = INF
	marker._offer(marker.origin + Vector3.RIGHT * 16.0, 6.25, "Driving")
	var preview: bool = marker.heading == "Driving" and not marker.ready_to_act and marker.key.is_empty()
	marker._offer(marker.origin + Vector3.RIGHT * 2.0, 6.25, "Driving")
	check(preview and marker.ready_to_act and not marker.key.is_empty(),
		"Driving locator previews at 16 m but only offers a button inside the original bay")
	game.current_car = null

func sectors() -> void:
	var streets:={}
	var groves:={}
	for shadow:MeshInstance3D in game.city.find_children("PalmShadow","MeshInstance3D",true,false):
		var tree:=shadow.get_parent() as MeshInstance3D
		streets[tree.mesh]=true
		check(shadow.mesh==tree.mesh.get_meta("grove") and shadow.custom_aabb==tree.custom_aabb,
			"Street palm shadow matches the planted species")
	var pairs := 0
	var aligned := true
	for sector: Node in game.city.get_node("GulfOfGas").get_children():
		var near_tree := sector.get_node_or_null("Fronds") as MultiMeshInstance3D
		if not near_tree:
			continue
		var far_tree: MultiMeshInstance3D = sector.get_node("Groves")
		var proxy:MultiMeshInstance3D=sector.get_node("FrondsShadow")
		groves[near_tree.multimesh.mesh]=true
		aligned=aligned and proxy.multimesh.mesh==far_tree.multimesh.mesh and proxy.custom_aabb==far_tree.custom_aabb
		aligned=aligned and near_tree.multimesh.mesh.get_meta("grove")==far_tree.multimesh.mesh
		aligned = aligned and near_tree.custom_aabb.has_volume() and near_tree.custom_aabb == far_tree.custom_aabb
		var shift:=far_tree.visibility_range_begin
		aligned = aligned and shift >= 100.0 and shift <= 136.0
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			aligned = aligned and near_tree.visibility_range_end==0. and near_tree.get_node_or_null(near_tree.visibility_parent)==far_tree
			aligned = aligned and far_tree.visibility_range_begin_margin>=10. and far_tree.visibility_range_fade_mode==GeometryInstance3D.VISIBILITY_RANGE_FADE_DEPENDENCIES
		else:
			aligned = aligned and near_tree.visibility_range_end==shift and near_tree.visibility_parent.is_empty()
		pairs += 1
	check(streets.size()==3 and groves.size()==3,"All three palm species planted downtown and around the island")
	check(aligned and pairs > 50, "Palm detail and fallback share bounds and a single bounded changeover")
	var total := 0
	var margins := true
	for item: MultiMeshInstance3D in game.city.get_node("IslandStreets").find_children("*", "MultiMeshInstance3D", true, false):
		for kind in [Streets.KERB, Streets.LAMP, Streets.CANVAS, Streets.POOL]:
			if not item.name.begins_with(Streets.NAMES[kind] + "_"):
				continue
			var reach := item.visibility_range_end - item.visibility_range_end_margin
			margins = margins and reach > Streets.REACH[kind] and reach < Streets.REACH[kind] + 85.0
			total += 1
	check(total > 100 and margins, "Island street batches include their extent without unbounded draw ranges")

func storefronts() -> void:
	var rows := game.stores.windows
	var first: Dictionary = rows.book.fronts[0]
	var from: Vector3 = first.step + Vector3.LEFT * 130.0
	rows.update(from, {}, Vector3.ZERO)
	var installed: bool = first.door == null
	var old := game.player.position
	game.current_car = game.cars[0]
	game.player.position = from
	game.island_traffic.ahead = Vector3.RIGHT * 200.0
	game.island_traffic.velocity = Vector3.RIGHT * 2.0
	game.stores.outside(0.0)
	installed = installed and first.door == null
	game.island_traffic.velocity = Vector3.RIGHT * 26.0
	game.stores.outside(0.0)
	installed = installed and first.door != null
	game.island_traffic.ahead = Vector3.LEFT * 200.0
	game.island_traffic.velocity = Vector3.LEFT * 26.0
	game.stores.outside(0.0)
	game.current_car = null
	game.player.position = old
	check(installed and first.door == null, "Forecasted doors preload ahead of travel and respond to a reversal")
	var sizes := []
	for lap in 3:
		for side: float in [1.0, -1.0]:
			for i in range(-50, 51):
				rows.update(Vector3(side * i * 10.0, 0, 0), {}, Vector3.RIGHT * side * 155.0)
		sizes.append(rows.in_use.size() + rows.spare.size())
	print("Display pool after each round trip ", sizes)
	check(sizes[1] == sizes[2] and sizes[1] > 0 and sizes[1] < 130,
		"Driving between island edges repeatedly reuses a bounded display pool")

func loose_post() -> void:
	var objects := game.city.street_objects
	var car: Node3D = game.cars[0]
	for group: Array in objects.cells.values():
		for prop in group:
			if prop.kind != &"sign":
				continue
			var origin: Vector3 = prop.home.origin
			if not game.city._vehicle_clear(origin, origin, 0.95, game.vehicle_obstacles, null):
				continue
			var free := true
			for walker: Node3D in game.people:
				if walker.position.distance_squared_to(origin) < 2.25:
					free = false
			if not free:
				continue
			objects.strike(game, car, prop, Vector3.RIGHT * 12.0, false)
			game.camera.position = origin + Vector3.BACK * 80.0 + Vector3.UP * 3.0
			game.camera.look_at(origin)
			for tick in 126:
				objects.advance(game, 0.1)
			check(prop.asleep and prop.displaced, "A distant fallen sign stays down while its old spot is visible")
			game.camera.rotate_y(PI)
			objects.advance(game, 0.1)
			check(not prop.displaced and prop not in objects.live, "A fallen sign is reused once both positions are off camera")
			return
	check(false, "No unobstructed street sign available")

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(1953)
	game = Driver.new()
	root.add_child(game)
	game.set_process(false)
	game._start_run(true)
	pavement()
	signage()
	venue_signs()
	hints()
	sectors()
	storefronts()
	loose_post()
	game.sound.suspend()
	await preload("res://tests/audio_shutdown.gd").finish(self,game)
	if failures == 0:
		print("PASS street_visibility")
	quit(failures)
