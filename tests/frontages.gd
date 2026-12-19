extends RefCounted

static func exercise(game: Node3D, check: Callable) -> void:
	var city: Node3D = game.city
	var clear: bool = not city.shop_nameplates.is_empty() and not city.restaurant_signs.is_empty()
	var signs := {}
	var details := true
	var marquee_letters := 0
	for plate: Label3D in city.shop_nameplates:
		clear = clear and plate.visibility_range_end >= 100.0 and plate.font.generate_mipmaps
		var lot := plate.get_parent()
		var blade := lot.get_node_or_null("TradeSign") as MeshInstance3D
		var trim := lot.get_node_or_null("Joinery") as MeshInstance3D
		if blade and blade.mesh and trim and trim.mesh:
			signs[blade.mesh] = true
		else:
			details = false
		var marquee := lot.get_node_or_null("CornerMarquee")
		if marquee:
			for piece in marquee.get_children():
				if piece is Label3D:
					marquee_letters += 1
					clear = clear and piece.visibility_range_end >= 150.0
	for restaurant: Label3D in city.restaurant_signs:
		clear = clear and restaurant.visibility_range_end >= 100.0
	for ad: Label3D in city.billboard_letters:
		clear = clear and ad.visibility_range_end >= 75.0
	check.call(clear and marquee_letters > 0, "Store names, billboards and marquee letters span several city blocks")
	# Each anchor and the Dutch Oven now occurs once. Verify reuse on
	# the repeated restaurant lots instead of requiring duplicate shops.
	check.call(details and signs.size() == city.ANCHORS.size() + 1 and signs.size() == city.shop_nameplates.size(),
		"Every anchor and the Dutch Oven have distinct projecting signs and joinery")
	_repeated_fronts(city, check)

	var fronts := 0
	var doorcases := 0
	var long_range := true
	for part in city.get_node("IslandStreets").get_children():
		if part.name.begins_with("Shopfronts_"):
			fronts += part.multimesh.instance_count
			long_range = long_range and part.visibility_range_end >= 230.0
		elif part.name.begins_with("Doorcases_"):
			doorcases += part.multimesh.instance_count
	check.call(long_range and fronts > 0 and fronts == doorcases,
		"Every outer shop has a detailed doorcase and a longer-range sign")
	_towers(city, check)
	_fade(game, check)

static func _repeated_fronts(city: Node3D, check: Callable) -> void:
	var counts := {"bell": 0, "castle": 0}
	var shells := {}
	var blades := {}
	var shared := true
	for shop: Dictionary in city.shops_open:
		if not counts.has(shop.kind):
			continue
		counts[shop.kind] += 1
		var shell: Mesh = city.shopfronts.shells.get(shop.style)
		var mounted := false
		for part in shop.lot.get_children():
			if part is MeshInstance3D and part.mesh == shell and shell != null:
				mounted = true
				shells[shell] = true
		shared = shared and mounted
		if shop.kind == "castle":
			var blade := shop.lot.get_node_or_null("TradeSign") as MeshInstance3D
			if blade and blade.mesh:
				blades[blade.mesh] = true
			else:
				shared = false
	check.call(shared and counts.bell > 1 and counts.castle > 1 and shells.size() == 2 and blades.size() == 1,
		"Each chain reuses its own mounted facade mesh and all White Castles share one projecting sign")

static func _towers(city: Node3D, check: Callable) -> void:
	var glass: Array = city.tower_glass.values()
	var installed := {}
	var full_range := true
	for lot in city.get_children():
		for panes in lot.get_children():
			if panes is MultiMeshInstance3D and panes.material_override in glass:
				installed[panes.material_override.get_shader_parameter("coating")] = true
				full_range = full_range and panes.visibility_range_end == 0.0 and panes.multimesh.instance_count > 36
	check.call(glass.size() == 6 and installed.size() == 6 and not installed.has(null),
		"Six distinct reflective coatings are installed on the downtown towers")
	check.call(full_range and installed.size() == 6, "Tower window batches keep the full draw range of their walls")

	for slot in [&"cladding_colors", &"glazing_colors", &"trim_colors"]:
		var swatches: Variant = city.skyline_buildings.get_shader_parameter(slot)
		var shades := {}
		if swatches is PackedVector4Array and swatches.size() == 16:
			for c: Vector4 in swatches:
				# Count visibly different RGB values, ignoring grays and tiny rounding differences.
				if maxf(c.x,maxf(c.y,c.z)) - minf(c.x,minf(c.y,c.z)) > 0.10:
					shades[Vector3i((Vector3(c.x,c.y,c.z)*15.0).round())] = true
		check.call(shades.size() >= 10, "Island buildings bind 16 varied finishes for " + String(slot))

	var paired := true
	for surface in ["brick", "clay", "tile", "cement", "render"]:
		var rgb := city.skyline_buildings.get_shader_parameter(surface + "_photo") as Texture2D
		var normal := city.skyline_buildings.get_shader_parameter(surface + "_detail") as Texture2D
		paired = paired and rgb != null and normal != null and rgb.get_size() == normal.get_size() and rgb.get_width() >= 2048
	check.call(paired, "Five paired high-resolution wall color and normal maps")
	var relief := city.skyline_buildings.get_shader_parameter("facade_relief") as Texture2DArray
	check.call(relief != null and relief.get_layers() == 3 and relief.get_width() == 2048 and relief.has_mipmaps(),
		"Both brick scans and the stone tiles have mipmapped occlusion, roughness and height")

static func _fade(game: Node3D, check: Callable) -> void:
	# Use an isolated sign and camera to leave the running city's view and
	# time-of-day colours intact. Headless exercises the Compatibility path.
	var lettering := preload("res://scripts/lettering.gd").new()
	var camera := Camera3D.new()
	var label := Label3D.new()
	game.add_child(camera)
	game.add_child(label)
	lettering.mount(label, 118.0)
	var previous := 1.0
	var gradual := true
	for distance in range(20, 119):
		camera.position = Vector3.BACK * distance
		lettering.update(camera)
		var ink := label.modulate.a
		if ink > previous or previous - ink > 0.08 or (distance <= 75 and ink < 0.99):
			gradual = false
		previous = ink
	camera.position = Vector3.BACK * 25.0
	lettering.update(camera)
	check.call(gradual and previous < 0.02 and label.modulate.a > 0.99 and label.outline_modulate.a > 0.99,
		"Sign letters stay solid across the old cutoff, fade smoothly and recover on return")
	label.free()
	camera.free()
