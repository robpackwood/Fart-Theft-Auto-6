extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

static func districts(city:Node3D, check:Callable)->void:
	var kit=city.boulevard.districts
	var sills:=0
	var hinges:=true
	for site:Dictionary in city.shops_open:
		if site.style in [0,8,16] or not city.shopfronts.JOBS.has(site.style):continue
		var mounted=site.lot.get_node_or_null("ChromeRecess0")
		if not mounted:mounted=site.lot.get_node_or_null("BrassRecess0")
		if not mounted:
			hinges=false
			continue
		sills+=1
		var fit:Transform3D=mounted.transform
		var verts:PackedVector3Array=mounted.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p:=fit*v
			if absf(p.x)<.81 and p.y>.163:hinges=false
	check.call(sills>=30 and hinges,"Splayed jambs leave full clearance for the animated door")
	var machinery:=Vector3i.ZERO
	var inside:=true
	var meters:=0
	var hoists:=0
	var clear:=true
	for part:MeshInstance3D in city.find_children("*","MeshInstance3D",true,false):
		if part.material_override!=kit.finish:continue
		var shape:=part.mesh
		if shape in [kit.FLUE,kit.DISH,kit.FAN]:
			var footprint:=part.transform*shape.get_aabb()
			inside=inside and footprint.position.y>2.9 and footprint.position.x>-4.4 and footprint.end.x<4.4 and footprint.position.z>-4.4 and footprint.end.z<4.4
			if shape==kit.FLUE:
				machinery.x+=1
				inside=inside and is_equal_approx(roundf(part.position.x/2.55)*2.55,part.position.x) and part.get_parent().has_node("NorthLights")
			if shape==kit.DISH:machinery.y+=1
			if shape==kit.FAN:machinery.z+=1
		if shape==kit.SWITCH:
			meters+=1
			var point:=part.to_global(shape.get_aabb().get_center())
			clear=clear and not city.clear_at(point,.19)
			var lot:=part.get_parent()
			for side in 4:
				var post:=lot.get_node_or_null("FoundryFrame"+str(side))
				clear=clear and post!=null and post.mesh==kit.FRAME
		if shape==kit.HOIST:
			hoists+=1
			clear=clear and shape.get_aabb().position.y>2.53 and absf(part.position.z)<4.51
	check.call(machinery.x>=4 and machinery.y>=2 and machinery.z>=8 and inside,"Rooftop units fit the correct roof decks, flues, links and fans %s"%machinery)
	var fan:=0
	var rotor:PackedVector2Array=kit.FAN.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	for mark in rotor:
		if is_equal_approx(mark.x,11.):fan+=1
	check.call(fan>=24 and fan<rotor.size()/2,"Only the blades of the exhaust unit spin")
	check.call(meters>=5 and hoists>=2 and clear,"Mill frames, power cabinets and overhead pulleys preserve sidewalk clearance")
	var levels:=true
	var mounted:={}
	var docks:=true
	var site_counts:={}
	var goods:Dictionary=city.island.courts.LOADS
	for piece:MultiMeshInstance3D in city.find_children("*","MultiMeshInstance3D",true,false):
		if piece.material_override!=kit.finish:continue
		var model:=piece.multimesh
		var shape:=model.mesh
		var sizes:PackedInt32Array=shape.get_meta("indices")
		if goods.has(piece.name):
			site_counts[piece.name]=int(site_counts.get(piece.name,0))+model.instance_count
			docks=docks and shape==goods[piece.name] and sizes[0]>sizes[1] and sizes[1]>sizes[2] and sizes[2]<1540 and piece.visibility_range_end>=150.
			if DisplayServer.get_name()=="headless":continue
			for i in model.instance_count:
				var pose:=model.get_instance_transform(i)
				var place:=pose.origin
				var t:=Vector2i(floori(place.x/23.),floori(place.z/23.))
				var tag:int=city.island.courts.deliveries.get(t,0)
				docks=docks and tag>=4 and pose.basis.z.is_equal_approx(Basis(Vector3.UP,(tag%4)*PI*.5).z)
				if piece.name!=&"LoadingAprons":
					docks=docks and absf(place.y-city.island.Relief.ground(place))<.02 and not city.clear_at(place,.15)
				else:
					docks=docks and absf(place.y-city.island.Relief.ground(place))<.12 and pose.basis.determinant()>.92
			continue
		mounted[shape]=int(mounted.get(shape,0))+model.instance_count
		levels=levels and sizes[0]>sizes[1] and sizes[1]>sizes[2] and sizes[2]<1450
		# Godot's dummy renderer discards MultiMesh transforms. The district
		# capture reruns this check with the actual Metal and GL buffers.
		if DisplayServer.get_name()=="headless":continue
		for i in model.instance_count:
			var at:=model.get_instance_transform(i)
			var extents:=at*shape.get_aabb()
			levels=levels and model.custom_aabb.grow(.001).encloses(extents)
			levels=levels and at.basis.determinant()>.999 and extents.position.y>=1.62
			if shape==kit.FLIGHT:
				var landings:MultiMesh=piece.get_parent().get_node("IronLanding").multimesh
				var matches:=0
				for j in landings.instance_count:
					var step:=landings.get_instance_transform(j).origin
					var rise:=step.y-at.origin.y
					if step.distance_to(at.origin)<2.36 and (absf(rise)<.01 or absf(rise-1.55)<.01):matches+=1
				levels=levels and matches==2
	for mesh:ArrayMesh in [kit.LANDING,kit.FLIGHT,kit.SHADE,kit.FINS,kit.BALCONY]:
		levels=levels and int(mounted.get(mesh,0))>0
	print("DATA dock sets ",site_counts)
	check.call(docks and site_counts.size()==goods.size() and site_counts.get(&"LoadingAprons",0)==city.island.courts.deliveries.size(),"Physical loading docks have three LODs and share ground and obstacle positions")
	print("DATA upper floors ",kit.counts)
	check.call(levels,"District fittings have five model families and consistent levels and landings")
	var budget:=true
	for mesh:ArrayMesh in [kit.FRAME,kit.HOIST,kit.SWITCH]:
		var counts:PackedInt32Array=mesh.get_meta("indices")
		budget=budget and counts.size()==3 and counts[0]<16000 and counts[0]>counts[1] and counts[1]>counts[2]
		budget=budget and mesh.get_surface_count()==1 and mesh.get_aabb().has_volume()
	check.call(budget,"Each industrial fitting has one surface and three decreasing triangle budgets")

static func _terraces(city:Node3D,check:Callable)->void:
	var cafes=city.pavement_service
	var registered:=true
	var space:=true
	var brands:={}
	for table:MeshInstance3D in cafes.tables:
		var lot:=table.get_parent()
		var bounds:AABB=table.transform*table.mesh.get_aabb()
		var top:=table.to_global(Vector3.UP*.75)
		var view:Vector3=city.camera_clearance(top+Vector3.BACK*1.23,top)
		registered=registered and not city.clear_at(top,.1) and view.z>top.z+.3
		registered=registered and absf(bounds.position.y-city.street_floor(top))<.005
		space=space and bounds.end.x<-.975 and bounds.position.z>4.68 and bounds.end.z<5.5
		space=space and city.prop_path_clear(lot.to_global(Vector3(-3.,0,6.37)),lot.to_global(Vector3(0,0,6.37)),.36)
		space=space and city.prop_path_clear(lot.to_global(Vector3(.0,0,7.)),lot.to_global(Vector3(.0,0,4.96)),.41)
		for site:Dictionary in city.shops_open:
			if site.lot==lot:brands[site.title]=true
	check.call(registered and cafes.tables.size()==13 and brands.size()==5,"Every bistro has grounded chairs, a physical table and a camera stop")
	check.call(space,"Curb walking lanes and doorways stay open beside all thirteen tables")

static func exercise(game: Node3D, check: Callable) -> void:
	_terraces(game.city,check)
	districts(game.city,check)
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
	_advertising(city, check)
	_roadside(city, check)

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
	_rooftops(game, check)
	_fade(game, check)

static func _repeated_fronts(city: Node3D, check: Callable) -> void:
	var counts := {"bell": 0, "castle": 0, "pizza": 0}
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
	check.call(shared and counts.bell > 1 and counts.castle > 1 and counts.pizza == city.island.PIZZERIAS.size() and shells.size() == 3 and blades.size() == 1,
		"Each chain reuses its own mounted facade mesh and all Slider Palaces share one projecting sign")

static func _roadside(city: Node3D, check: Callable) -> void:
	var cabinets:=city.find_children("StreetAdvertising", "MeshInstance3D", true, false)
	var prints:={}
	var placed:bool=cabinets.size()==23 and city.billboard_letters.size()==46
	var clear:=true
	var stages:PackedInt32Array=city.BILLBOARD.get_meta("indices")
	for cabinet:MeshInstance3D in cabinets:
		placed=placed and cabinet.mesh==city.BILLBOARD and cabinet.position.is_equal_approx(Vector3(-2.65,0,6.58))
		var paint:ShaderMaterial=cabinet.material_override
		placed=placed and city.billboard_panels.values().has(paint)
		var photo:ImageTexture=paint.get_shader_parameter("studio")
		placed=placed and photo.get_size()==Vector2(640,640)
		prints[photo]=true
	for i in city.billboard_letters.size():
		var words:Label3D=city.billboard_letters[i]
		var cabinet:=words.get_parent().get_node("StreetAdvertising") as MeshInstance3D
		var center:=cabinet.to_local(words.global_position)
		var width:=words.font.get_string_size(words.text,HORIZONTAL_ALIGNMENT_LEFT,-1,words.font_size).x*words.pixel_size
		clear=clear and center.x-width*.5>-.39 and center.x+width*.5<1.09
		clear=clear and absf(center.z-.086)<.0001 and center.y>(1.9 if i%2==0 else 1.55)
		var plate:=city.BILLBOARD.get_meta("print%02d"%((i/2)%13)) as Texture2D
		clear=clear and cabinet.material_override.get_shader_parameter("studio")==plate
	check.call(placed and prints.size()==13 and stages.size()==3 and stages[2]<=300,
		"All 23 street cabinets share one mesh and carry 13 studio prints")
	check.call(clear,"All live headlines and captions fit beside the correct artwork")

static func _advertising(city: Node3D, check: Callable) -> void:
	var signs:=city.find_children("CornerMarquee","Node3D",true,false)
	var panels:={}
	var fits:=true
	for anchor:Node3D in signs:
		var cabinet:=anchor.get_node_or_null("Neon") as MeshInstance3D
		if not cabinet or not cabinet.mesh:
			fits=false
			continue
		var letters:=""
		var lo:=INF
		var hi:=0.
		for glyph in anchor.get_children():
			if glyph is Label3D:
				letters+=glyph.text
				lo=minf(lo,glyph.position.y)
				hi=maxf(hi,glyph.position.y)
				fits=fits and glyph.position.z>.25 and glyph.position.z<.26 and glyph.visibility_range_end>=150.
		if letters.is_empty():
			fits=false
			continue
		var key:=letters+str(roundi((hi+lo)*100.))
		panels[key]=cabinet.mesh
		var hub:float=ObjectValues.read(cabinet, "badge_height")
		fits=fits and cabinet.mesh==city.boulevard.MARQUEES.get_meta(key)
		fits=fits and is_equal_approx(hub,hi+lo+.56) and absf(cabinet.mesh.get_aabb().end.y-hub-.784)<.002
	check.call(fits and signs.size()==15 and panels.size()==9, "All fifteen marquee housings match the letters, height and badge on each corner")
	var diners:=city.find_children("Slider","MeshInstance3D",true,false)
	var mounted:bool=diners.size()==7+city.island.PALACES.size()
	for sign:MeshInstance3D in diners:
		var origin:Vector3=sign.get_parent().position
		var tile:=Vector2i(floori(origin.x/23.),floori(origin.z/23.))
		var roof:float=city.plates[tile].shaft+.015
		var bolt:=sign.position.y+sign.mesh.get_aabb().position.y
		mounted=mounted and sign.mesh==preload("res://assets/detail/slider.res")
		mounted=mounted and bolt<roof and bolt>roof-.04 and city.castle_stops.has(origin+Vector3(0.,0.,6.1))
	check.call(mounted, "Downtown and roadside slider sculptures sit on their roof anchor plates")

static func _towers(city: Node3D, check: Callable) -> void:
	var glass: Array = city.tower_glass.values()
	var crowns:=city.find_children("OfficeCrown","MeshInstance3D",true,false)
	var envelope:=true
	var apertures:=0
	for crown:MeshInstance3D in crowns:
		var lot:=crown.get_parent() as Node3D
		var cell:=Vector2i(floori(lot.position.x/23.),floori(lot.position.z/23.))
		var windows:=lot.get_node_or_null("OfficeBays") as MultiMeshInstance3D
		var beacon:=lot.get_node_or_null("ObstructionLight") as MeshInstance3D
		if not windows or not beacon or not city.tower_tops.has(cell):
			envelope=false
			continue
		var family:String=city.office_shell.NAMES[cell]
		var assets:Resource=city.office_shell.PARTS
		var surfaces:=windows.multimesh
		var style:Array=city._tower_style(cell)
		var floors:int=city.plates[cell].floors-city.plates[cell].podium
		var boundary:float=city.tower_tops[cell]
		var expected:int=4*style[4]*floors
		apertures+=surfaces.instance_count
		envelope=envelope and surfaces.mesh==assets.get_meta(family+"Bay") and surfaces.instance_count==expected
		envelope=envelope and crown.mesh==assets.get_meta(family+"Roof") and crown.mesh.get_meta("motors").size()==2
		envelope=envelope and is_equal_approx(crown.position.y+1.75,boundary)
		envelope=envelope and crown.get_aabb().end.y+crown.position.y<beacon.get_aabb().position.y+beacon.position.y
		envelope=envelope and beacon.get_aabb().end.y+beacon.position.y<boundary
		envelope=envelope and crown.material_override==city.office_shell.surface and windows.material_override==crown.material_override
		envelope=envelope and beacon.mesh==assets.get_meta("Marker") and beacon.material_override==city.tower_beacon
		envelope=envelope and not lot.has_node("RoofWaterTank")
		for shell:Mesh in [surfaces.mesh,crown.mesh,beacon.mesh]:
			var counts:PackedInt32Array=shell.get_meta("indices")
			envelope=envelope and counts.size()==3 and counts[0]==shell.surface_get_array_index_len(0) and counts[0]>counts[1] and counts[1]>counts[2] and counts[2]>0
	check.call(crowns.size()==6 and envelope and apertures==328,"Tower fittings, rooftop plant and warning lights fit all six office shafts")
	var installed := {}
	var full_range := true
	for lot in city.get_children():
		for panes in lot.get_children():
			if panes is MultiMeshInstance3D and panes.material_override is ShaderMaterial and panes.material_override in glass:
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

	var finishes_ok := true
	var gl := RenderingServer.get_current_rendering_method()=="gl_compatibility"
	for surface in ["brick", "clay", "tile", "cement", "render"]:
		var rgb := city.skyline_buildings.get_shader_parameter(surface + "_photo") as Texture2D
		finishes_ok = finishes_ok and rgb != null and rgb.get_width() >= 2048
		if not gl or surface=="brick":
			var normal := city.skyline_buildings.get_shader_parameter(surface + "_detail") as Texture2D
			finishes_ok = finishes_ok and normal != null and rgb.get_size()==normal.get_size()
	check.call(finishes_ok, "Five high-resolution wall scans and all normal maps used by this renderer")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		var sections:=city.skyline_buildings.get_shader_parameter("bay_profiles") as Texture2DArray
		var edges:=city.island._trim.get_shader_parameter("edge_strips") as Texture2DArray
		check.call(sections!=null and sections.get_layers()==10 and sections.get_width()==1024 and sections.has_mipmaps(),
			"Outer windows share the nine casings and three sash profiles")
		check.call(edges!=null and edges.get_layers()==6 and edges.get_height()==256 and edges.has_mipmaps(),
			"Slabs share four cornice shapes and two screen profiles")
		var sheets:=city.island._trim.get_shader_parameter("cap_sheet") as Texture2D
		check.call(sheets!=null and sheets==city.office_shell.surface.get_shader_parameter("cap_sheet"),
			"Outer and inner roofs share the mineral roofing sheet")
	var relief := city.skyline_buildings.get_shader_parameter("facade_relief") as Texture2DArray
	check.call(relief != null and relief.get_layers() == 3 and relief.get_width() == 2048 and relief.has_mipmaps(),
		"Both brick scans and the stone tiles have mipmapped occlusion, roughness and height")

static func _fade(game: Node3D, check: Callable) -> void:
	# Use an isolated sign and camera to leave the running city's view and
	# time-of-day colours intact. Headless retains the requested renderer.
	var lettering := preload("res://scripts/lettering.gd").new()
	var camera := Camera3D.new()
	var label := Label3D.new()
	game.add_child(camera)
	game.add_child(label)
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		lettering.mount(label, 118.0)
		check.call(label.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			and is_equal_approx(label.visibility_range_end, 118.0)
			and is_equal_approx(label.visibility_range_end_margin, 118.0 * 0.28),
			"Forward+ fades the sign on the GPU over the last 28 percent of its range")
		# Verify the scripted fallback as well, on a fresh sign.
		label.free()
		label = Label3D.new()
		game.add_child(label)
		lettering._native_fade = false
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

static func _rooftops(game:Node3D,check:Callable)->void:
	var city:Node3D=game.city
	var found:={}
	var correct:=true
	var landmark:=false
	var plans:={}
	var print_map:=preload("res://assets/detail/roof_marks.res")
	for deck:ShaderMaterial in city.roof_materials.values():
		var index:int=deck.get_shader_parameter("deck_kind")
		correct=correct and deck.get_shader_parameter("equipment")==print_map
		plans[index]=true
	check.call(correct and plans.size()==5 and plans.has(-1) and print_map.get_layers()==4,"The tower podium and four equipment plans have distinct roof finishes")
	for kind:String in ["NorthLights","Chillers","Tank","Extractor"]:
		var units:=city.find_children(kind,"MeshInstance3D",true,false)
		found[kind]=units.size()
		correct=correct and not units.is_empty()
		for unit:MeshInstance3D in units:
			correct=correct and unit.mesh==city.office_shell.EQUIPMENT.get_meta(kind)
			correct=correct and unit.material_override==city.office_shell.surface and unit.visibility_range_end==0.
			var lot:=unit.get_parent()
			if kind=="Tank":
				landmark=landmark or unit.to_global(Vector3(0,1.48,.74)).is_equal_approx(city.skyline_photo_target)
				lot=lot.get_parent()
			if kind=="NorthLights":
				correct=correct and not lot.has_node("Chillers") and not lot.has_node("RoofWaterTank")
			elif kind=="Chillers":
				var counts:PackedInt32Array=unit.mesh.get_meta("indices")
				correct=correct and unit.mesh.get_meta("motors").size()==4 and counts[2]<=3600 and counts[2]<counts[1]
			else:
				correct=correct and lot.has_node("Chillers")
			correct=correct and not lot.has_node("OfficeCrown")
	print("DATA Roof equipment ",found)
	check.call(correct,"Factory glazing and condensers have separate roofs and shared materials")
	var tour:Node=game.photo_tour
	var stop:int=tour.TITLES.find(tour.SKYLINE_TITLE)
	landmark=landmark and stop>=0 and stop<tour.shots.size() and tour.shots[stop]==city.skyline_photo_target
	if landmark:
		var original:int=tour.index
		tour.index=stop
		var camera:=Camera3D.new()
		game.add_child(camera)
		var at:Vector3=city.skyline_photo_target
		camera.look_at_from_position(at+Vector3(1.2,1.6,4.4),at)
		landmark=tour.framing_hint(camera).is_empty()
		camera.free()
		tour.index=original
	check.call(landmark,"The rain reserve still lines up with the skyline photo tour and has a clear camera angle")
	var count:=0
	var batches:=true
	for bank:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("AirHandlers","MultiMeshInstance3D",true,false):
		count+=bank.multimesh.instance_count
		batches=batches and bank.multimesh.mesh==city.island.HANDLER and bank.material_override==city.office_shell.surface
	var racks:=0
	for bank:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("SolarRacks","MultiMeshInstance3D",true,false):
		racks+=bank.multimesh.instance_count
	print("DATA outer roofs ",count," handlers, ",racks," solar racks")
	check.call(batches and count>1200 and racks>300 and city.island.HANDLER.get_meta("motors").size()==3,
		"Outer roofs use shared three-fan equipment throughout the island")
