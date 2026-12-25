extends SceneTree

const Driver := preload("res://tests/test_driver.gd")
const Oven := preload("res://scripts/dutch_oven.gd")
const Book := preload("res://scripts/shop_directory.gd")
var g:Node3D
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,label:String) -> void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		failed += 1

func button(key:JoyButton) -> void:
	var b := InputEventJoypadButton.new()
	b.pressed = true
	b.button_index = key
	g._input(b)
	g._unhandled_input(b)

func routes(start:Vector3, driving:bool) -> void:
	var book:Book = g.city.directory
	var map:Control = g.destination_map
	g.current_car = g.cars[3] if driving else null
	var missed := PackedStringArray()
	for brand:String in book.signs:
		var spot := book.nearest(g.city,brand,start)
		if not spot.is_finite():
			missed.append(brand+" (door)")
			continue
		map._set_pin(brand,spot)
		if not map.shop_curb.is_finite():missed.append(brand+" (curb)")
		map.refresh_route(start)
		if map.route.size()<2 or map.route_is_partial():
			missed.append(brand+" (approach)")
			continue
		var from := start
		for p:Vector2 in map.route:
			var to := Vector3(p.x,0,p.y)
			if not map._clear_segment(from,to,map._route_clearance()):
				missed.append("%s (segment %s to %s)" % [brand,from,to])
				break
			from = to
	print("From ",start," driving ",driving," missed ",missed)
	check(missed.is_empty(),"Routes to each nearest shop by "+("car" if driving else "foot"))
	g.current_car = null

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(6827)
	g = Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var world:Node3D = g.city
	var book:Book = world.directory
	var map:Control = g.destination_map
	var lot := world.get_node_or_null("TheDutchOven")
	check(lot!=null and lot.has_node("DutchOven") and lot.has_node("TradeSign") and
		lot.get_node("ShopNameplate").text==Book.OVEN,"Restaurant has its own enamel pot, hanging sign and lettering")
	check(book.signs.size()==42 and book.signs[Book.OVEN].size()==1 and
		world.shop_notice_locations.size()==14,"All window collectibles and island businesses are still available")
	var unique:={}
	var trades:={}
	var chains:={"PIZZA BUTT":0,"TACO HUT":0,"SLIDER PALACE":0}
	for d:Dictionary in g.stores.registry.doors:
		if d.get("zone","") in ["house","landmark","office"] or d.kind=="home":continue
		if chains.has(d.title):
			chains[d.title]+=1
			continue
		var category:String=d.get("trade",d.kind)
		if unique.has(d.title) or trades.has(category):check(false,"Duplicate "+d.title+" / "+category)
		unique[d.title]=true
		trades[category]=true
	print(unique.size()," singles and ",chains)
	check(unique.size()==14+1+24+12+preload("res://scripts/independents.gd").SHOPS.size() and chains.values().min()>1,"Unique storefronts with three refueling chains")
	for brand in book.signs:
		if not chains.has(brand) and book.signs[brand].size()!=1:check(false,"Extra sign "+brand)
	var addresses := 0
	var signs := 0
	for item in Book.ISLAND:
		addresses += book.signs[item[0]].size()
	for batch in world.get_node("IslandStreets").get_children():
		if batch.name.begins_with("Shopfronts_"):signs+=batch.multimesh.instance_count
	print("Island shop signs ",signs)
	check(addresses==signs and addresses==Book.ISLAND.size(),"Directory is built from real island storefronts")
	button(JOY_BUTTON_DPAD_UP)
	check(map.visible and map.destinations.has_node("Directory"),"D-pad up opens shop navigation")
	map.destinations.get_node("Directory").pressed.emit()
	check(map.in_directory and map.destinations.get_child_count()==book.signs.size()+1 and map.chart.preview==Oven.DOOR,"Highlight previews the restaurant without setting a pin")
	var pizzeria:Button=map.destinations.get_child(6)
	pizzeria.grab_focus()
	check(pizzeria.text=="PIZZA BUTT" and map.hint.text.contains("GAS + PASTE") and map.chart.preview.is_finite(),"Preview the nearest pizza refill")
	var deli:Button = map.destinations.get_child(2)
	deli.grab_focus()
	check(map.hint.text.contains("QUIET SANDWICHES") and deli.text==Book.DELI and not map.destination.is_finite(),"Browse Silent But Deli by slogan")
	button(JOY_BUTTON_B)
	check(map.visible and not map.in_directory and not map.chart.preview.is_finite(),"Circle returns to all destinations")
	map.destinations.get_node("Directory").pressed.emit()
	map.destinations.get_child(1).pressed.emit()
	check(not map.visible and map.destination==Oven.DOOR and map.shop_curb.is_equal_approx(Oven.CURB),"One tap pins the restaurant")
	g.current_car = g.cars[3]
	check(map._route_target()==map.shop_curb and map.guidance(Oven.CURB).contains("PARK HERE"),"Arrive at the right curb in a car")
	g.current_car = null
	check(map._route_target()==Oven.DOOR and map.guidance(Oven.DOOR).contains("DUTCH OVEN"),"Get out for the front door")
	routes(Oven.DOOR,false)
	routes(Oven.CURB,true)
	map._set_pin("",Vector3.INF)
	check(not map.has_pin() and not map.shop_curb.is_finite(),"Clear both the pedestrian and vehicle route")
	floors()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS directory")
	quit(failed)

func floors()->void:
	var seen:={}
	var chains:=0
	var singles:=0
	var deck:RefCounted=g.city.shopfronts
	var covers:Dictionary[Vector2,float]={}
	for node in g.city.get_children():
		if node is OccluderInstance3D and node.occluder is BoxOccluder3D:
			var anchor:=Vector2(node.position.x,node.position.z)
			covers[anchor]=minf(covers.get(anchor,INF),node.position.y-node.occluder.size.y*.5)
	var baked:=0
	for site:Dictionary in g.city.shops_open:
		if not deck.JOBS.has(site.style):continue
		var base:Vector3=site.lot.position
		var model:ArrayMesh=deck.suite(site.style,site.step)
		if model.resource_path==deck.cache_path(site.step) and model.get_meta("door")==site.step and model.get_meta("style")==site.style and model.has_meta("footprints"):
			baked+=1
		if covers.get(Vector2(base.x,base.z),INF)<base.y+2.329:
			check(false,"Terrain occlusion hides customers at "+str(site.step))
	check(baked==42,"Every walk-in branch has a matching packed floor with furniture contacts")
	var sample:Dictionary
	var sample_hash:=Vector3i.ZERO
	for f:Dictionary in g.stores.registry.doors:
		if f.get("zone","") in ["house","landmark","office"] or f.kind=="home":continue
		var mesh:ArrayMesh
		if f.kind=="visit":
			var kit:=preload("res://scripts/premises.gd").new()
			kit.fit_out(f)
			mesh=kit.bake()
		else:
			mesh=deck.suite(f.style,f.step)
		var arrays:=mesh.surface_get_arrays(0)
		var id:=Vector3i(hash(arrays[Mesh.ARRAY_VERTEX]),hash(arrays[Mesh.ARRAY_COLOR]),hash(arrays[Mesh.ARRAY_TEX_UV]))
		if seen.has(id):
			check(false,"Matching interiors at %s and %s"%[seen[id],f.step])
		seen[id]=f.step
		if f.kind in ["bell","castle","pizza"]:
			chains+=1
			if sample.is_empty():
				sample=f
				sample_hash=id
		else:singles+=1
	print("Inspected ",singles," one-off interiors and ",chains," fast-food branches")
	check(seen.size()==singles+chains,"Every retail address has a distinct furnished interior")
	check(deck.rooms.size()<=deck.MAX_CASHIERS and deck.recent.size()<=deck.MAX_CASHIERS,"Restaurant furniture cache stays bounded")
	var again:ArrayMesh=deck.suite(sample.style,sample.step)
	var data:=again.surface_get_arrays(0)
	check(Vector3i(hash(data[Mesh.ARRAY_VERTEX]),hash(data[Mesh.ARRAY_COLOR]),hash(data[Mesh.ARRAY_TEX_UV]))==sample_hash,"An evicted restaurant rebuilds exactly at its address")
