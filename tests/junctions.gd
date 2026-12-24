extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
var failures := 0
var rendered := DisplayServer.get_name() != "headless"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok:
		print("OK ",message)
	else:
		push_error(message)
		failures += 1

func alignment(signals: Node3D) -> bool:
	for axis in 2:
		var batch: MultiMesh = signals.fixtures[axis]
		if batch.instance_count != signals.junctions.size() or not batch.use_colors:
			return false
		var silhouette:=signals.get_node("PostShadows%d"%axis) as MultiMeshInstance3D
		if silhouette.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:return false
		var shade:=silhouette.multimesh
		if shade.instance_count!=batch.instance_count or shade.mesh.surface_get_array_index_len(0)>=batch.mesh.surface_get_array_index_len(0)/4:return false
		var arrays := batch.mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for tile in signals.junctions:
			var slot: int = signals.junctions[tile]
			var post: Node3D = signals.walk_signs[tile][axis].get_parent().get_parent()
			var pose := post.transform
			if rendered and not pose.is_equal_approx(batch.get_instance_transform(slot)):
				return false
			if rendered and not pose.is_equal_approx(shade.get_instance_transform(slot)):return false
			var forward := Vector3.RIGHT if axis == 0 else Vector3.BACK
			var lenses := 0
			for i in tags.size():
				var row := roundi(tags[i].x)
				if row < 1 or row > 3:
					continue
				var facing := forward.dot(pose.basis * normals[i])
				if absf(facing) < 0.99:
					return false
				lenses |= 1 << (row-1 + (3 if facing < 0.0 else 0))
			if lenses != 63:
				return false
	return true

func overhead_fit(signals:Node3D)->bool:
	var optics:MultiMesh = signals.overhead.multimesh
	if optics.instance_count != 2*signals.junctions.size() or not optics.use_colors:return false
	var a := optics.mesh.surface_get_arrays(0)
	var points:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tags:PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var uv:PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for tile:Vector2i in signals.junctions:
		var slot:int = signals.junctions[tile]
		var center := Vector3(tile.x*23., 0, tile.y*23.)
		for axis in 2:
			var post:Node3D = signals.walk_signs[tile][axis].get_parent().get_parent()
			var arm:MeshInstance3D = post.get_node("MastArm")
			if arm.mesh != signals.ARM or arm.material_override != signals.housing:return false
			var pose := post.transform * arm.transform
			if rendered and not pose.is_equal_approx(optics.get_instance_transform(2*slot+axis)):return false
			var row_mask := 0
			for i in points.size():
				var v := pose*points[i]-center
				var n := pose.basis*normals[i]
				var row := roundi(tags[i].x)
				var align := n.x if axis==0 else n.z
				var right := Vector3.UP.cross(n)
				if absf(align)<.99 or absf(v.dot(right)-1.55)>.151:return false
				if row<1 or row>3 or absf(v.y-(5.26+.371*(row-2)))>.15:return false
				if absf(uv[i].distance_to(Vector2(.5,.5))-.5)>.002:return false
				row_mask |= 1 << (row-1 + (3 if align<0. else 0))
			if row_mask != 63:return false
	for axis in 2:
		var shadow:Mesh = signals.get_node("PostShadows%d"%axis).multimesh.mesh
		if shadow.get_aabb().end.y < 6.2 or shadow.get_aabb().size.z < 6.8:return false
	return true

func hardware_fit(signals:Node3D)->bool:
	var kit:Resource=preload("res://assets/detail/signals.res")
	for axis in 2:
		var prefix:="Crossing" if axis==0 else "Avenue"
		var batch:MultiMesh=signals.fixtures[axis]
		if batch.mesh!=kit.get_meta(prefix+"Post"):return false
		var arrays:=batch.mesh.surface_get_arrays(0)
		var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var plate:=AABB()
		var first:=true
		for k in tags.size():
			if roundi(tags[k].x)!=4:continue
			if first:
				plate.position=verts[k]
				first=false
			else:plate=plate.expand(verts[k])
		if first or plate.size.x<.18 or plate.size.z<.18:return false
		var detail:Mesh=kit.get_meta(prefix+"Trim")
		for tag:Vector2 in detail.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
			if tag.x>.5 and tag.x<6.5:return false
		for tile in signals.junctions:
			var label:Label3D=signals.curb_symbols[tile][axis]
			var post:=label.get_parent() as Node3D
			var trim:=post.get_node_or_null("SignalHardware") as MeshInstance3D
			if not trim or trim.mesh!=detail or trim.material_override!=signals.housing:return false
			if trim.visibility_range_end>26. or trim.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return false
			if label.position.distance_to(plate.get_center())>.009 or absf(label.position.x)<.23:return false
			if label.position.y<=plate.end.y or not trim.transform.is_equal_approx(Transform3D.IDENTITY):return false
	return true

func street_displays(city: Node3D) -> void:
	var cases := {}
	var units := {}
	var plates := {}
	var street: RefCounted = city.boulevard
	for wall_label: Label3D in city.find_children("EntranceDirection", "Label3D", true, false):
		var wall := wall_label.get_parent() as Node3D
		var lot := wall.get_parent() as Node3D
		var tile := Vector2i(floori(lot.position.x/city.BLOCK),floori(lot.position.z/city.BLOCK))
		var satellite:bool=tile in city.island.DINERS
		var style: int = city._frontage.style(tile,tile.x>=2 and tile.y<=0,tile.x<=-3 and tile.y<=1,satellite or (tile.x+tile.y)%3==0)
		var taco: bool = style==5 and not satellite and posmod(tile.x-tile.y,2)==1
		var key: String = street.CASE_NAMES[style+int(taco)]
		var pose := wall.global_transform
		var site := pose*Vector3(0.,0.,4.5)
		cases[Vector3i((site*100.).round())]=[pose.basis,street.CABINETS.get_meta(key)]
		plates[key]=true
		if pose.basis.z.z < -.5 or (style==3 and pose.basis.z.x > .5):
			var at := pose*Vector3(1.342,1.43,4.696)
			units[Vector3i((at*100.).round())]=[pose.basis,street.CONDENSER]
	var count:=0
	var motors:=0
	var fit:=true
	for item: MultiMeshInstance3D in city.get_node("FixedStreetDetails").get_children():
		var unit: bool = item.material_override==street.cooling
		if not unit and item.material_override!=street.cabinet_finish:continue
		var batch:=item.multimesh
		if unit:motors+=batch.instance_count
		else:count+=batch.instance_count
		var mesh:=batch.mesh
		var indices:PackedInt32Array=mesh.get_meta("indices")
		fit=fit and mesh.get_surface_count()==1 and indices.size()==3 and indices[2]<=540
		fit=fit and item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not rendered:continue
		var expected:Dictionary=units if unit else cases
		for i in batch.instance_count:
			var pose:=item.global_transform*batch.get_instance_transform(i)
			var slot:=Vector3i((pose.origin*100.).round())
			fit=fit and expected.has(slot) and pose.basis.is_equal_approx(expected[slot][0]) and mesh==expected[slot][1]
			expected.erase(slot)
	check(count==269+3*city.island.PIZZERIAS.size() and plates.size()==7 and (not rendered or cases.is_empty()), "All shop arrows retain a matching display case")
	check(motors==101+city.island.PIZZERIAS.size() and (not rendered or units.is_empty()), "Wall condensers clear the four police counters")
	check(fit, "Street models and distance levels match the original side and rear elevations")

func diner_parts(city: Node3D) -> int:
	var library: Resource=city.diner_trim.LIBRARY
	var expected:={}
	var counts:={}
	var trim: ShaderMaterial=city.diner_trim.finish
	var correct:bool=trim.get_shader_parameter("clay")==preload("res://assets/detail/stoneware.res")
	for shop:Dictionary in city.shops_open:
		if shop.kind not in ["castle","bell"]:continue
		var brand: String=String(shop.kind).capitalize()
		var lot: Node3D=shop.lot
		for side in 4:
			var facing:=Basis(Vector3.UP,side*PI*.5)
			var pose:Transform3D=lot.global_transform*Transform3D(facing,Vector3.ZERO)
			var bay:=pose*Vector3(0,0,4.5)
			var pillar:=pose*Vector3(4.28,0,4.28)
			expected[["Corner"+brand,Vector3i((pillar*100.).round())]]=pose.basis
			expected[["Front"+brand if side==0 else "Side"+brand,Vector3i((bay*100.).round())]]=pose.basis
			if side>0 and brand=="Castle":expected[["RoofCastle",Vector3i((bay*100.).round())]]=pose.basis
	for item:MultiMeshInstance3D in city.get_node("FixedStreetDetails").get_children():
		if item.material_override!=trim:continue
		var batch:=item.multimesh
		var name:=batch.mesh.resource_name
		counts[name]=counts.get(name,0)+batch.instance_count
		correct=correct and library.get_meta(name)==batch.mesh and batch.mesh.get_surface_count()==1
		if not rendered:continue
		for i in batch.instance_count:
			var pose:=item.global_transform*batch.get_instance_transform(i)
			var key:=[name,Vector3i((pose.origin*100.).round())]
			correct=correct and expected.has(key) and pose.basis.is_equal_approx(expected[key])
			expected.erase(key)
	var sides:int=counts.get("SideCastle",0)+counts.get("SideBell",0)
	print("DATA restaurants ",counts)
	check(correct and (not rendered or expected.is_empty()),"Glazed piers, gates and side signs follow their restaurant and face out")
	check(counts=={"CornerCastle":72,"CornerBell":56,"SideCastle":54,"SideBell":42,"FrontCastle":18,"FrontBell":14,"RoofCastle":54},
		"32 restaurants have 128 corners and 96 side signs")
	return sides

func shop_hardware(city: Node3D) -> int:
	var cabinets:=city.find_children("StreetAdvertising","MeshInstance3D",true,false)
	var shutters:=city.find_children("RainStop","MeshInstance3D",true,false)
	var shipments:=city.find_children("Shipment*","MeshInstance3D",true,false)
	var fittings:RefCounted=city.independent_windows
	var proper:=cabinets.size()==23
	var arrays:Array=city.BILLBOARD.surface_get_arrays(0)
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var lamps:={}
	for i in uv.size():
		if not is_equal_approx(uv[i].x,2.):continue
		var p:=vertices[i]
		proper=proper and absf(absf(p.x)-.72)<.10 and absf(p.y-2.271)<.01 and absf(p.z-.20)<.065
		lamps[signf(p.x)]=true
	for ad:MeshInstance3D in cabinets:
		proper=proper and ad.mesh==city.BILLBOARD and city.billboard_panels.values().has(ad.material_override)
	check(proper and lamps.size()==2,"All 23 cabinets have paired floodlights over their prints")
	var sites:={}
	var fitted:=shutters.size()==14 and shipments.size()==28
	for panel:MeshInstance3D in shutters:
		sites[panel.get_parent()]=0
		fitted=fitted and panel.mesh==fittings.Stock.get_meta("RainStop") and panel.material_override==fittings.cases
		fitted=fitted and panel.position.is_equal_approx(Vector3(0,0,4.50)) and panel.get_aabb().end.z<.115
	for box:MeshInstance3D in shipments:
		var lot:=box.get_parent()
		var side:=signf(box.position.x)
		fitted=fitted and box.mesh==fittings.Stock.get_meta("Shipment") and box.material_override==fittings.cases
		fitted=fitted and box.position.is_equal_approx(Vector3(side*3.2,.15,5.29))
		fitted=fitted and box.position.z+box.get_aabb().end.z<=5.545 and sites.has(lot)
		sites[lot]=sites.get(lot,0) | (1 if side<0 else 2)
	for mask:int in sites.values():fitted=fitted and mask==3
	check(fitted and sites.size()==14,"Both packing cases clear each of the 14 recessed entrances")
	# Each cast cabinet takes the place of seven painted pieces. Each
	# shutter replaces nine laths in the shared street trim batch.
	return cabinets.size()*7+shutters.size()*9

func sequence(city: Node3D) -> void:
	var signals: Node3D = city.signals
	var lamps := true
	var traffic := true
	var crossing := true
	var reflected := true
	var states := 0
	# Include both sides of the phase boundaries and the clock wrap.
	for tick in range(0,322):
		signals.time = tick*0.05+0.0001
		signals.update(city,0.0)
		for tile: Vector2i in signals.junctions:
			var center: Vector3 = Vector3(tile.x,0,tile.y)*city.BLOCK
			var slot: int = signals.junctions[tile]
			for axis in 2:
				var t := fposmod(tick*0.05+0.0001+tile.x*3+tile.y*5+axis*8,16.0)
				var active := 0 if t < 6.5 else 1 if t < 7.4 else 2
				var phase: int = signals.previous_state[axis][slot]
				states |= 1 << phase
				lamps = lamps and phase == active
				if rendered:
					lamps = lamps and roundi(signals.fixtures[axis].get_instance_custom_data(slot).r) == active
					lamps = lamps and roundi(signals.overhead.multimesh.get_instance_custom_data(2*slot+axis).r) == active
					var shade: Color = signals.pools.multimesh.get_instance_custom_data(slot*2+axis)
					# OpenGL reads the custom buffer back at half precision.
					var tint: Color = signals.COLORS[active]
					reflected = reflected and absf(shade.a-(2.53+0.24*active)) < .003
					reflected = reflected and absf(shade.r-tint.r)+absf(shade.g-tint.g)+absf(shade.b-tint.b)<.003
				var direction := Vector3.RIGHT if axis == 0 else Vector3.BACK
				var stopped: bool = signals.stop_at_red(center-direction*6.0,center)
				var reverse: bool = signals.stop_at_red(center+direction*6.0,center)
				traffic = traffic and stopped == (active != 0) and reverse == stopped
				var wait: bool = signals.pedestrian_waits(center-direction*4.6,direction*0.2)
				var walk: bool = signals.walk_signs[tile][axis].text == "WALK"
				var countdown: Label3D = signals.countdowns[tile][axis]
				crossing = crossing and wait == stopped and walk != wait and countdown.visible == (active < 2)
				if active == 1:
					crossing = crossing and countdown.text.begins_with("CLEAR")
	check(lamps and states == 7, "All three signal colours follow the cycle across 25 junctions")
	check(traffic, "Traffic from both directions obeys its visible signal")
	check(crossing, "Walk signs, curb clearance and timers agree with traffic")
	if rendered:
		check(reflected, "Wet road light matches the active lens")
	var wet: bool = city.wet
	var night: bool = city.night
	city.toggle_rain(city.get_viewport().get_camera_3d())
	city.change_time()
	check(signals.pools.visible != wet and signals.housing.get_shader_parameter("night") != night, "Rain and sunset update the entire signal network")

func run() -> void:
	# Dummy returns identity and black for every MultiMesh buffer. Test
	# actual GPU buffers as well with Test-GasCity.ps1 -CheckJunctions.
	var profile := ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(profile + "/"):
		quit(1)
		return
	if rendered and "--check-junctions" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var game := Driver.new()
	root.add_child(game)
	preload("res://tests/railway.gd").exercise(game.metro,check)
	game.set_process(false)
	var city := game.city
	if rendered:
		await RenderingServer.frame_post_draw
	check(alignment(city.signals),"All six lenses on each head face the correct lanes")
	check(overhead_fit(city.signals),"All 100 overhead heads face their own approach with the red lens on top")
	check(hardware_fit(city.signals),"Fifty sets of static fittings and exposed curb signs share the original signal posts")
	street_displays(city)
	var diner_signs:=diner_parts(city)
	var consolidated:=shop_hardware(city)
	sequence(city)
	var hardware := city.get_node("FixedStreetDetails")
	var painted := 0
	var custom_paint := 0
	var hardware_count := 0
	var posts:=0
	var lenses:=0
	var street_models:=true
	var planters:=0
	var planter_fit:=true
	var sites:={}
	var box:AABB=city.TREE_BOX.get_aabb()
	planter_fit=box.size.x<=1.37 and box.size.z<=1.38 and box.size.y<.34
	planter_fit=planter_fit and box.position.y+.28<.16 and box.end.y+.28>.45
	for tile:Vector2i in city.plates:
		sites[tile]=city.plates[tile].base+Vector3(5.81,.28,5.84)
	for item: MultiMeshInstance3D in hardware.get_children():
		if item.material_override==city.tree_box:
			planters+=item.multimesh.instance_count
			planter_fit=planter_fit and item.multimesh.mesh==city.TREE_BOX
			if rendered:
				for index in item.multimesh.instance_count:
					var pose:=item.multimesh.get_instance_transform(index)
					var tile:=Vector2i(floori(pose.origin.x/city.BLOCK),floori(pose.origin.z/city.BLOCK))
					planter_fit=planter_fit and sites.has(tile) and pose.origin.is_equal_approx(sites[tile]) and pose.basis.is_equal_approx(Basis.IDENTITY)
					sites.erase(tile)
		if item.material_override==city.streetlight_finish:
			# Each new body replaces seven enamel blocks. The single lens
			# remains in the existing array switched by the blackout sequence.
			var powered:bool=item.multimesh.mesh==city.STREETLIGHTS.get_meta("Glass")
			street_models=street_models and (powered or item.multimesh.mesh==city.STREETLIGHTS.get_meta("Downtown"))
			street_models=street_models and city.lamp_lenses.has(item)==powered
			street_models=street_models and not item.multimesh.use_custom_data
			if powered:lenses+=item.multimesh.instance_count
			else:posts+=item.multimesh.instance_count
		if item.multimesh.use_custom_data:
			painted += item.multimesh.instance_count
			if item.material_override == city.fittings.enamel and item.multimesh.use_colors:
				hardware_count += item.multimesh.instance_count
			elif item.material_override.get_shader_parameter("pigment_per_instance"):
				custom_paint += item.multimesh.instance_count
	print("DATA batched trim ",hardware_count," custom paint ",custom_paint)
	check(planter_fit and planters==city.plates.size() and (not rendered or sites.is_empty()),"All stone tree boxes fit their pavement obstacles")
	check(city.tree_box.get_shader_parameter("wet")==city.wet,"Tree boxes follow the rain switch")
	check(street_models and posts==city.plates.size() and lenses==posts,"Each lamp retains one powered lens and one permanent casing")
	check(custom_paint > 3000 and hardware_count + consolidated + posts + diner_signs > 500 and custom_paint + hardware_count == painted, "Merged street trim carries a finish for every piece")
	if rendered:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	await game.stop_title_audio()
	game.queue_free()
	await process_frame
	await create_timer(.25).timeout
	if not failures:
		print("PASS junctions")
	quit(failures)
