extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const AudioShutdown:=preload("res://tests/audio_shutdown.gd")
const Wallet:=preload("res://scripts/wallet.gd")
var g:Driver
var errors:=0

func _initialize()->void:call_deferred("run")
func expect(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		errors+=1

func pad(button:JoyButton)->void:
	var event:=InputEventJoypadButton.new()
	event.button_index=button
	event.pressed=true
	g._input(event)

func sidewalk_service()->void:
	var s=g.city.pavement_service
	var apart:=true
	for i in s.tables.size():
		for j in i:
			if s.CREW[i]==s.CREW[j]:
				apart=apart and s.tables[i].global_position.distance_to(s.tables[j].global_position)>2.*s.RANGE
	expect(apart and s.groups.size()==5,"Five pairs can cover thirteen tables without double booking")
	expect(s.covers(0,390,false)==2 and s.covers(1,390,false)==0 and s.covers(3,760,false)==2
		and s.covers(0,1220,false)==0 and s.covers(9,45,false)==1 and s.covers(1,760,true)==0,
		"Breakfast, lunch, late service and rain use different seating")
	var camera:=Camera3D.new()
	g.add_child(camera)
	var time:float=g.Attention.now
	var phase:float=g.city.clock_minutes
	var wet:bool=g.city.wet
	g.city.clock_minutes=760
	g.city.wet=false
	var served:={}
	var serviceable:=true
	var seated:=true
	var looking:=true
	var paused:=true
	for i in s.tables.size():
		var table:MeshInstance3D=s.tables[i]
		var party=s.groups[s.CREW[i]]
		var front:=table.global_position+Vector3.UP
		camera.position=front+Vector3.BACK*5.5
		camera.look_at(front)
		for k in 29:
			g.Attention.now=15.36-fposmod(.23*i+.17,1.)*13.-(28-k)*.056
			s.attend(g.city,camera,g.Attention.now)
		seated=seated and party.served==2 and party.visible and party.global_position.is_equal_approx(table.global_position)
		seated=seated and party.players[0].active and party.players[1].active and party.drink.item.is_visible_in_tree()
		looking=looking and party.drink.lift>.99 and party.faces[1].listener.partner==party.faces[0]
		serviceable=serviceable and table.material_override==s.place_settings[2]
		for plate:MeshInstance3D in party.plates:
			served[plate.mesh]=true
			var edge:=Vector2(plate.position.x,plate.position.z).length()+.116
			serviceable=serviceable and edge<.281 and plate.visible and is_equal_approx(plate.position.y+plate.mesh.get_aabb().position.y,.778)
			serviceable=serviceable and plate.mesh==s.orders[i]
			serviceable=serviceable and plate.mesh.get("_surfaces")[0]["lods"].size()==4
		g.city.wet=true
		s.attend(g.city,camera,g.Attention.now)
		seated=seated and party.served==2
		camera.look_at(camera.position+Vector3.BACK)
		s.attend(g.city,camera,g.Attention.now)
		paused=paused and table.material_override==s.place_settings[0] and not party.visible and not party.players[0].active and not party.players[1].active and not party.drink.active
		g.city.wet=false
	expect(serviceable and served.size()==5,"Five local dishes follow the restaurant and stay on the table")
	expect(seated,"Table positions and active guests survive a weather change in shot")
	expect(looking,"One diner sips coffee while the other looks across the table")
	expect(paused,"Empty tables stop both poses and the hand modifier")
	camera.queue_free()
	g.city.wet=wet
	g.city.clock_minutes=phase
	g.Attention.now=time
	for group in s.groups:group.clear()

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	sidewalk_service()
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	story.logbook.active=""
	g.gas=10.
	var s=g.stores
	var first:={}
	for door in g.city.shops_open:
		var k:String=door.kind
		if not first.has(k) and g.city.clear_at(door.step,.4):first[k]=door
	expect(first.size()>=9 and first.has_all(["coffee","laundry","tower"]),"More types of accessible businesses")
	for kind in ["castle","bell","tailor","pranks","oven","tickets","pizza"]:
		var door:Dictionary=first[kind]
		g.player.position=door.step
		var prior:=g.camera.transform
		s.outside(1.)
		s.outside(1.)
		expect(door.door.rotation.y>1.2 and s.door_prompt.visible,"Opening "+kind)
		g.interact()
		expect(s.inside and not s.counter.visible and not g.game_interface.gameplay.visible,"Visit "+kind)
		expect(s.glazing.is_visible_in_tree() and s.glazing.get_child_count()==2 and s.active_window.is_equal_approx(Vector2(door.lot.position.x,door.lot.position.z+4.514)),"Live view to the street at "+kind)
		pad(JOY_BUTTON_Y)
		expect(not s.counter.visible,"Walk first")
		for n in 60:s._step(Vector2.UP,1./60.)
		g._process(.016)
		pad(JOY_BUTTON_Y)
		expect(s.counter.visible,"Controller opens counter")
		expect(not g._mouse_look_active(),"Counter releases the pointer")
		if kind=="castle":
			pad(JOY_BUTTON_A)
			expect(g.gas==10.,"No unpaid order")
			pad(JOY_BUTTON_DPAD_UP)
			pad(JOY_BUTTON_A)
			for n in 52:s.tick(.1)
			expect(g.wallet.balance==12 and g.wallet.packets==1,"Pack takeout orders for cash and paste")
			pad(JOY_BUTTON_DPAD_DOWN)
			pad(JOY_BUTTON_A)
			expect(g.gas==50. and g.wallet.balance==7,"Paid slider")
			g.wallet.award("Saved tips",500)
		elif kind=="bell":
			s.scroll(2)
			pad(JOY_BUTTON_A)
			expect(g.gas==100. and g.wallet.balance==489 and g.wallet.packets==2,"Meal deal")
		elif kind=="tailor":
			pad(JOY_BUTTON_A)
			s.scroll(3)
			pad(JOY_BUTTON_A)
			s.scroll(3)
			pad(JOY_BUTTON_A)
			s.scroll(1)
			expect(g.wallet.balance==339 and g.wallet.get_item("shades")==1,"Preview does not make a purchase")
		elif kind=="pranks":
			pad(JOY_BUTTON_A)
			expect(g.wallet.balance==224 and g.pranks.selected()==1,"Prank rack transaction")
		elif kind=="pizza":
			expect(s.kitchen.display.is_visible_in_tree() and s.kitchen.display.has_node("Pepperoni") and s.kitchen.display.has_node("Garden"),"Pizza Butt serves both Blender pizzas")
			g.gas=0.
			s.scroll(1)
			pad(JOY_BUTTON_A)
			expect(s.active.title=="PIZZA BUTT" and g.gas==100. and g.wallet.balance==212,"Deep dish fills the tank for $12")
		elif kind=="oven":
			s.scroll(4)
			expect(s.catalog[s.current][1]=="shift" and s._status(s.catalog[s.current])=="START","The kitchen is available before any other job")
		pad(JOY_BUTTON_B)
		pad(JOY_BUTTON_B)
		expect(not s.inside and g.player.visible and g.player.position==door.step and g.camera.transform.is_equal_approx(prior),"Back in street")
	var save:=Wallet.new()
	save.load_career()
	expect(save.owns("shades",1) and save.get_item("shades")==0,"Keep purchased shades in the closet on load")
	expect(save.packets==2 and save.balance==212 and save.get_item("hat")==1 and save.get_item("blaster")==1,"Purchases saved together")
	g.mission=10
	var van:Node3D=g.cars[0]
	var prior_position:=van.position
	g.current_car=van
	van.position=g.city.castle_stops[0]
	g.gas=30.
	g.refill()
	expect(g.inspection_time==0. and g.wallet.balance==200 and g.gas==100.,"Curb service stays in free roam")
	g.destination_map._set_pin(g.destination_map.AIR_INSPECTION,van.position)
	g.refill()
	expect(g.inspection_time>0. and g.wallet.balance==188,"Map opts into timed inspection")
	g.abandon_inspection()
	g.destination_map._set_pin("",Vector3.INF)
	g.current_car=null
	van.position=prior_position
	g.player.position=first["tickets"].step
	story.logbook.done["buns"]=true
	story.logbook.done["copies"]=true
	g.interact()
	expect(s.kitchen.display!=null and not s.kitchen.display.visible,"No stale pizza after a counter change")
	pad(JOY_BUTTON_Y)
	expect(not s.passage.active and not s.counter.visible,"Skip the entrance before approaching the clerk")
	s.on_floor.z=1.02
	pad(JOY_BUTTON_Y)
	pad(JOY_BUTTON_A)
	expect(story.race.active and not s.inside and story.logbook.active=="express","Register with the clerk and launch the story race")
	await AudioShutdown.finish(self,g)
	if errors==0:print("PASS counters")
	quit(int(errors>0))
