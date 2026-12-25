extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0
var count:=0
var plans:={}
var doors:={}
var stock:={}
var rooms:={}
var played:=false

func _initialize()->void:call_deferred("run")
func verify(ok:bool,detail:String)->void:
	if not ok:
		failures+=1
		if failures<=18:push_error(detail)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	var c:Node3D=g.city
	var s:RefCounted=g.stores
	var all:RefCounted=s.registry
	var covered:={}
	var side_windows := {}
	var police_desks := {}
	var door_counts:={}
	var entrances:RefCounted=c.shopfronts.entrances
	var glass:RefCounted=c.counter_windows
	var clear_doors:=0
	var deli_doors:=0
	var independents:={}
	var themes:={}
	var cabinets:RefCounted=c.independent_windows
	for label: Label3D in c.find_children("EntranceDirection", "Label3D", true, false):
		var lot: Node3D = label.get_parent().get_parent()
		var key: Vector2i = all.grid(lot.position)
		var face := label.global_basis.z.round()
		verify(face != Vector3.BACK, "The entrance was covered at " + str(key))
		var faces: Array = side_windows.get_or_add(key, [])
		faces.append(face)
	for door:Dictionary in all.doors:
		var step:Vector3=door.step
		var out:Vector3=door.get("normal",Vector3.BACK)
		var tile:=Vector2i(floori(step.x/23.),floori(step.z/23.))
		if door.get("zone", "") == "landmark":
			if side_windows.has(tile):
				verify(not police_desks.has(tile) and door.trade == "Police station" and out == Vector3.FORWARD,
					"Unexpected second entry at " + str(tile))
				police_desks[tile] = true
		else:
			if side_windows.has(tile):
				verify(not covered.has(tile) and out == Vector3.BACK, "Expected one front door at " + str(tile))
			covered[tile]=true
		verify(not doors.has(step),"Duplicate "+str(step))
		doors[step]=true
		verify(all.find(step,{})==door,"Ambiguous doorstep "+door.title+str(step))
		verify(c.clear_at(step,.42),"Obstructed exit "+door.title+str(step))
		# Approach with the actual collision shape and walk across the trigger.
		var start:=step+out*.414
		var to:Vector3=c.slide(start,-out*1.04,.42)
		verify(to.distance_to(step-out*.626)<.02,"Blocked approach "+door.title+str(step))
		g.player.position=to
		s.walking=Vector2.ZERO
		s.outside(1.)
		verify(not s.crossing,"Idle triggered "+door.title)
		s.walking=-Vector2(out.x,out.z)
		s.outside(.5)
		if s.windows.in_use.has(step):
			var shop:Node3D=s.windows.in_use[step]
			var frame:Node3D=shop.get_child(0)
			var pair:=frame.get_node_or_null("Showcases") as MeshInstance3D
			if door.id>=cabinets.Indies.FIRST:
				var shelf:int=cabinets.SHELVES[door.id-cabinets.Indies.FIRST]
				independents[door.id]=true
				themes[shelf]=true
				verify(pair and pair.is_visible_in_tree() and pair.mesh==cabinets.Stock.get_meta("Arcade")
					and pair.material_override==cabinets.finishes[shelf]
					and pair.material_override.get_shader_parameter("products")==cabinets.Stock.get_meta("shelf%02d"%shelf)
					and is_equal_approx(frame.position.x,door.shift), "Window merchandise "+door.title)
			else:
				verify(not pair or not pair.visible,"Previous tenant visible "+door.title)
		var leaf:MeshInstance3D=door.door
		var residential:bool=door.kind=="home" or door.get("zone","")=="house"
		var detached:bool=residential and door.get("trade","")!="Apartment"
		var expected:Mesh=entrances.porch if detached else entrances.flat if residential else entrances.leaf
		door_counts[expected.resource_name]=door_counts.get(expected.resource_name,0)+1
		verify(leaf.mesh==expected,"Door type "+door.title)
		# Silent But Deli has its own storefront, separate from the two-bay shops.
		var furnished:bool=door in c.shops_open and door.kind!="deli"
		if door.kind=="deli" and door in c.shops_open:deli_doors+=1
		if furnished:
			clear_doors+=1
			verify(glass.pivot==leaf and leaf.material_override==glass.frame and glass.original==entrances.material
				and glass.insert.get_parent()==leaf and glass.insert.visible and glass.insert.mesh==leaf.mesh
				and glass.insert.material_override==glass.pane_finish and glass.insert.transform.is_equal_approx(Transform3D.IDENTITY),
				"Clear pane follows the hinge at "+door.title)
		else:
			verify(leaf.material_override==entrances.material,"Door finish "+door.title)
		if door.kind=="visit":
			var casing:MeshInstance3D=leaf.get_parent()
			verify(casing.mesh==(entrances.veranda if detached else entrances.surround)
				and casing.material_override==entrances.material,"Surround "+door.title)
		else:
			var shade:=leaf.get_node_or_null("Shadow") as MeshInstance3D
			verify(shade and shade.mesh==expected.get_meta("caster")
				and shade.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				and leaf.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Door shadow "+door.title)
		s.walk_in()
		if not s.inside:
			verify(false,"Could not enter "+door.title+str(step))
			continue
		verify(s.active==door,"Wrong floor "+door.title)
		count+=1
		if door.kind=="visit":
			var v:Node3D=s.visit
			verify(v.leaf.mesh==leaf.mesh and v.leaf.material_override==leaf.material_override
				and v.leaf.transform.is_equal_approx(v.CLOSED),"Door reversed inside "+door.title)
			var plan:String=v.style
			verify(g.camera.cull_mask==v.HALL and v.leaf.visible and absf(g.player.position.y-all.Relief.ground(step))<1.0,"Floor mismatch "+door.title)
			plans[plan]=plans.get(plan,0)+1
			var at:Vector3=s.on_floor
			verify(v.visible and v.model.mesh!=null and v.visitor.visible and v.sign.text==door.title.to_upper(),"Missing room "+door.title)
			for n in 16:s._step(Vector2.UP,.108)
			verify(s.inside and s.on_floor.distance_to(at)>2.5 and v.ready_at(s),"Walk to clerk "+door.title+str(s.on_floor))
			if not rooms.has(door.id):
				rooms[door.id]=true
				for i in 12:
					s.turn=TAU*i/12.
					s.tick(.016)
					var pos:=v.to_local(g.camera.position)
					verify(absf(pos.x)<4.39 and absf(pos.z)<3.92 and pos.y>.4 and pos.y<2.98,"Camera "+door.title)
				s.turn=0.
				v.interact(s)
				if door.zone!="house":
					verify(s.counter.visible and not s.catalog.is_empty(),"No trade "+door.title)
					for row in s.catalog:stock[row[0]]=true
					if plan=="vinyl" and not played:
						s.scroll(1)
						s.buy()
						verify(s.home.music_open and s.home.deck.visible,"Music desk")
						s.home.deck.close()
						s.tick(.016)
						verify(not s.home.music_open and s.home.deck.get_parent()==g.campaign.layer,"Return music deck")
						played=true
					if plan=="fashion":
						s.scroll(1)
						s.tick(.03)
						verify(g.player.visible and g.player.position.distance_to(v.position)<5.,"Changing room "+door.title)
					s.back()
			for n in 22:
				if not s.inside:break
				s._step(Vector2.DOWN,.108)
			verify(not s.inside,"No walk-out "+door.title)
			if s.inside:s.leave()
		else:s.leave()
		var landing:=step
		if door.kind=="visit":
			if not g.terrain.planar:landing.y=all.Relief.ground(step)
			verify(g.camera.cull_mask&s.visit.HALL==0 and s.visit.layers_before.is_empty(),"Interior leaked "+door.title)
		verify(g.player.position.distance_to(landing)<.07 and g.player.visible and g.game_interface.gameplay.visible,"Wrong return "+door.title+str(step))
		g.player.position=step+out*3.
		s.outside(1.)
		if furnished:
			verify(not glass.pivot and not glass.insert.visible and leaf.material_override==entrances.material,
				"Restore the solid leaf on departure from "+door.title)
		if count%250==0:
			print("Checked ",count,"   windows ",s.windows.get_child_count(),"   cached rooms ",s.visit.sets.size())
			await process_frame
	verify(clear_doors+deli_doors==c.shops_open.size() and clear_doors>0 and deli_doors==1,
		"All two-bay counters use the clear door and the deli keeps its own storefront")
	print("Door types ",door_counts)
	# The palaces and one pizzeria replace apartments. The other two replace offices with working leaves.
	var branches:int=c.island.PALACES.size()+1
	verify(door_counts=={"Flat":1074-branches,"Porch":220,"Leaf":866+branches},"Entrance coverage "+str(door_counts))
	verify(independents.size()==cabinets.Indies.SHOPS.size() and themes.size()==24,
		"Independent shop coverage "+str(independents.size())+" / "+str(themes.size()))
	var core:=0
	for x in range(-c.HALF_CITY,c.HALF_CITY):
		for y in range(-c.HALF_CITY,c.HALF_CITY):
			var tile:=Vector2i(x,y)
			if c._has_standard_building(tile):
				core+=1
				verify(covered.has(tile),"Missing city building "+str(tile))
				var faces: Array = side_windows.get(tile, [])
				var rear_window := not police_desks.has(tile)
				verify(faces.size() == (3 if rear_window else 2) and Vector3.LEFT in faces and Vector3.RIGHT in faces
					and (Vector3.FORWARD in faces) == rear_window, "Windows must only replace false doors at " + str(tile))
	for cell in c.island.lots:verify(covered.has(cell),"Missing outer building "+str(cell))
	for row in c.directory.ISLAND:
		for address:Vector4 in c.directory.signs[row[0]]:
			var location:Vector3=c.directory.position(address)
			var out:Vector3=c.directory.normal(address)
			var found:=false
			for record in all.streets.get(all.grid(location),[]):
				if record.title==row[0] and record.get("normal",Vector3.BACK)==out and record.step.distance_to(location)<3.3:found=true
			verify(found,"Orphaned sign "+row[0]+str(location))
	verify(count==all.doors.size() and count==core+c.island.lots.size()+all.highlights.size() and plans.size()>=17 and plans.has_all(["mill","plant"]),"Incomplete tour")
	verify(played and stock.has_all(["meal","listen","talk","work","blaster","hat"]),"Counter stock "+str(stock))
	verify(s.visit.sets.size()<=s.visit.MAX_ROOMS and s.windows.get_child_count()<108,"Unbounded displays or rooms")
	print("Core ",core," / island ",c.island.lots.size()," including ",c.island.suburbs.houses.size()," homes / landmark entrances ",all.highlights.size())
	print("Entered ",count," doors   ",plans,"  inventory ",stock," failures ",failures)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if failures==0:print("PASS open_city")
	quit(mini(1,failures))
