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
		g.refill()
		check(g.delivery_time>0. and g.replay_cargo!=null,label+"starts Crave Crate Express")
		g.abandon_delivery_replay()
	g.current_car=null
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS roadside")
	quit(int(failed))
