extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		failed=true

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	seed(6827)
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var world=g.city
	var map=g.destination_map
	var book=world.directory
	check(book.signs["SLIDER PALACE"].size()==18 and book.signs["TACO HUT"].size()==14,"Three new branches and 29 original diners")
	check(ResourceLoader.exists(g.sound.voices.source("PU Pay put a fart meter outside Slider Palace. Give it a little test toot.")),"Flo's first gas tax line is voiced")
	var car:Node3D=g.cars[3]
	g.current_car=car
	g.mission=10
	g.campaign.live=true
	g.campaign.logbook.start()
	g.wallet.balance=100
	check(book.signs["PIZZA BUTT"].size()==3,"Three new Pizza Butt locations")
	var roofs:=world.find_children("PizzaRoof","MeshInstance3D",true,false)
	check(roofs.size()==world.island.PIZZERIAS.size(),"Every Pizza Butt has a roof")
	for roof:MeshInstance3D in roofs:
		var facade:Node3D=roof.get_parent()
		var letters:Label3D=facade.get_node("ShopNameplate")
		var shape:=roof.mesh.get_aabb()
		check(letters.text=="PIZZA BUTT" and letters.position.z>shape.size.x*.5,"Front lettering clears the eaves")
		check(roof.mesh==preload("res://assets/detail/pizza-butt.res") and roof.mesh.get_meta("indices").size()==3 and absf(shape.end.y-world.island.PIZZA_HEIGHT)<.02,"Shared three-level roof matches the camera and skyline")
	for tile:Vector2i in world.island.PIZZERIAS:
		var center:=Vector3(tile.x+.5,0.,tile.y+.5)*23.
		var door:=center+Vector3.BACK*6.1
		var label:="Pizza Butt "+str(tile)+" "
		car.position=center+Vector3(-46.,0.,11.5)
		var pin:Vector3=book.nearest(world,"PIZZA BUTT",car.position)
		check(pin.is_equal_approx(door) and world.restaurants[door]=="PIZZA BUTT" and not world.castle_stops.has(door),label+"own brand and nearest door")
		map._set_pin("PIZZA BUTT",pin)
		map.refresh_route(car.position)
		check(map.shop_curb.is_finite() and world.clear_at(map.shop_curb,1.27) and map.shop_curb.distance_to(door)<10. and map.route.size()>1 and not map.route_is_partial(),label+"drivable curb route")
		car.position=map.shop_curb
		var before:int=g.wallet.balance
		g.gas=11.
		car.set_meta("speed",5.)
		g.refill()
		check(g.gas==11. and g.wallet.balance==before,label+"stop before ordering")
		car.set_meta("speed",0.)
		g.refill()
		check(g.gas==100. and g.wallet.balance==before-12 and g.inspection_time==.0 and g.delivery_time==.0,label+"paid refill without starting a job")
	for tile:Vector2i in world.island.PALACES:
		var center:=Vector3(tile.x+.5,0.,tile.y+.5)*23.
		var door:=center+Vector3.BACK*6.1
		var start:=center+Vector3(-46.,0,11.5)
		var label:=str(tile)+" "
		car.position=start
		car.set_meta("speed",0.)
		g.player.position=Vector3.ZERO
		check(map._nearest_restaurant().is_equal_approx(door),label+"nearest pin follows the car")
		check(world.clear_at(door,.44) and not world.clear_at(center,.44),label+"walk-in entrance and solid walls")
		check(world.castle_stops.has(door) and world.restaurants.has(door),label+"registered curb service")
		for name:String in [map.NEAREST_PALACE,map.AIR_INSPECTION,"SLIDER PALACE"]:
			map._set_pin(name,door)
			map.refresh_route(start)
			check(map.shop_curb.is_finite() and world.clear_at(map.shop_curb,1.27) and map.shop_curb.distance_to(door)<10. and map.route.size()>1 and not map.route_is_partial(),label+name+" reaches the curb")
		map._set_pin(map.AIR_INSPECTION,door)
		car.position=map.shop_curb
		g.player.position=car.position
		g.gas=14.
		g.inspection_time=.0
		g.refill()
		check(g.inspection_time>0. and g.gas==100.,label+"starts Air inspection")
		g.inspection_time=.0
		map._select_delivery(3)
		g.stores.outside(.016)
		check(g.stores.door_prompt.visible and g.stores.directions.text.contains("Start delivery"),label+"replay shows the curb action")
		g.refill()
		check(g.delivery_time>0. and g.replay_cargo!=null,label+"starts Crave Crate Express")
		g.abandon_delivery_replay()
	g.current_car=null
	# Classic Run at the Bean Ave / Muffle St entrance with no room to buy anything.
	var shop=g.stores
	g.campaign.logbook.active="classic"
	g.mission=3
	g.player.position=Vector3(-11.5,0,40.46)
	g.gas=100.
	g.wallet.packets=g.wallet.POCKET_LIMIT
	var cash:int=g.wallet.balance
	g.using_pad=false
	shop.outside(.1)
	check(shop.door_prompt.visible and shop.directions.text.contains("[Q] in a car") and shop.directions.text.contains("full tank"),"Door explains how to start when full")
	g.using_pad=true
	shop.outside(.1)
	check(shop.directions.text.contains("[X / Square]"),"Controller shows its curb button")
	check(shop.enter(),"The restaurant stays open during pickup")
	shop.passage.finish()
	shop.menu()
	for item in [0,3]:
		shop.current=item
		shop.buy()
		check(shop.feedback.text.contains("No purchase needed") and shop.feedback.text.contains("[X / Square]"),"Full gas and full pockets both point outside")
	shop.leave()
	shop.passage.finish()
	g.current_car=car
	car.position=Vector3(-11.5,0,46.)
	g.player.position=car.position
	shop.outside(.1)
	check(shop.door_prompt.visible and shop.directions.text.contains("Start delivery"),"Driver sees the start action at the curb")
	var key:=InputEventKey.new()
	key.keycode=KEY_Q
	key.pressed=true
	root.push_input(key,true)
	shop.outside(.1)
	check(g.delivery_time>0. and not shop.door_prompt.visible,"Q starts the timer and clears the pickup prompt")
	check(g.wallet.balance==cash and g.gas==100. and g.wallet.packets==g.wallet.POCKET_LIMIT,"No purchase or inventory space needed")
	await preload("res://tests/audio_shutdown.gd").finish(self,g)
	if not failed:print("PASS roadside")
	quit(int(failed))
