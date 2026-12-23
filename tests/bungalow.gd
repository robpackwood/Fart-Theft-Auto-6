extends SceneTree

class Driver extends "res://tests/test_driver.gd":
	var left:=Vector2.ZERO
	var right:=Vector2.ZERO
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_LEFT_X:return left.x
			JOY_AXIS_LEFT_Y:return left.y
			JOY_AXIS_RIGHT_X:return right.x
			JOY_AXIS_RIGHT_Y:return right.y
		return .0

var g:Driver
var h:Node3D
var s:RefCounted
var failures:=0

func _initialize()->void:call_deferred("run")

func press(code:int,pad:=false)->void:
	for down in [true,false]:
		var event:InputEvent
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what+"  "+str(s.on_floor))

func tick(n:int,move:=Vector2.ZERO)->void:
	g.left=move
	for i in n:g._process(.03333)
	g.left=Vector2.ZERO

func walk(p:Vector2)->void:
	for i in 102:
		if not s.inside:break
		var at:=Vector2(s.on_floor.x,s.on_floor.z)
		if at.distance_to(p)<.085:break
		tick(1,at.direction_to(p))
	tick(8)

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
	g.campaign.resume_streets()
	h=g.stores.home
	s=g.stores
	var area:RefCounted=g.city.island.suburbs
	var house:Dictionary=area.home
	var step:Vector3=house.step
	check(area.houses.size()>150 and area.styles.values().count(0)>22,"Residential blocks replace shops on existing lots")
	check(area.houses.values().count(0)>20 and area.houses.values().count(1)>20 and area.houses.values().count(2)>20 and area.houses.values().count(3)>20,"Four neighborhoods")
	check(g.city.district_name(step)=="Breezy Pines" and g.city.clear_at(step,.43),"Front steps are accessible")
	press(KEY_M)
	press(KEY_RIGHT)
	press(KEY_RIGHT)
	g.destination_map.atlas._process(.2)
	check(g.destination_map.atlas.waypoint==step and g.destination_map.atlas.route.size()>1,"Home is first on the places tab with a valid route")
	press(KEY_ENTER)
	check(g.destination_map.destination==step,"Home GPS sets")
	g.wallet.award("Allowance",1000)
	g.wallet.equip("hat",1,45,"Draft snapback")
	g.wallet.equip("hat",0,0,"Default")
	g.wallet.order(7,1,"Snack")
	var cash:int=g.wallet.balance
	g.gas=40.
	g.player.position=step+Vector3.BACK*.69
	g.player.rotation.y=.0
	g._center_view()
	tick(19)
	for i in 40:
		tick(1,Vector2.UP)
		if h.here:break
	check(s.inside and h.here and h.visible and h.panel.visible and not s.room.visible,"Walk through the purple door")
	if h.here:
		for i in 62:
			if not s.passage.active:break
			tick(1)
		tick(10)
		var mouse:=InputEventMouseMotion.new()
		mouse.relative=Vector2(80,30)
		g._input(mouse)
		check(is_equal_approx(s.turn,-.48) and s.peek>0.,"Mouse looks around inside without a button")
		press(KEY_C)
		g.right=Vector2(.5,.0)
		tick(7)
		g.right=Vector2.ZERO
		check(absf(s.turn)>.18,"Right stick inside")
		press(JOY_BUTTON_RIGHT_STICK,true)
		walk(Vector2(-3.54,2.24))
		walk(h.STOPS[1])
		press(JOY_BUTTON_A,true)
		var before:float=s.turn
		g._input(mouse)
		check(not g._mouse_look_active() and is_equal_approx(s.turn,before),"Closet releases the pointer and freezes the view")
		check(h.closet.visible and h.owned.size()==4 and s.wardrobe.hat.visible,"Only owned clothes are offered, with preview")
		press(JOY_BUTTON_A,true)
		press(JOY_BUTTON_B,true)
		check(g.wallet.balance==cash and g.wallet.get_item("hat")==1,"Switch outfits without buying twice")
		walk(h.STOPS[0])
		var night:bool=g.city.night
		press(KEY_E)
		tick(68)
		check(g.city.night!=night and not h.drape.visible,"Sleep and wake up at a different time")
		walk(Vector2(.1,.149))
		walk(h.STOPS[3])
		press(KEY_E)
		check(g.wallet.packets==0 and g.gas>70. and g.wallet.balance==cash,"Fridge consumes one paid packet")
		walk(h.STOPS[2])
		press(KEY_ENTER)
		check(h.music_open and g.campaign.music.visible and g.campaign.music.get_parent()==s.overlay,"Browse all records")
		g.game_interface.theme_on=true
		press(KEY_T)
		check(h.listening and not h.music_open and g.campaign.music.get_parent()==g.campaign.layer,"Keep listening after putting down the sleeve")
		press(KEY_F)
		check(h.rip>.0,"Indoor voice")
		walk(Vector2(0.,-.074))
		walk(Vector2(0.,3.497))
		tick(2,Vector2.DOWN)
		check(not h.here and not s.inside and not h.listening and g.player.position.distance_to(step)<.48,"Walk out and restore the street")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.21).timeout
	if not failures:print("PASS bungalow")
	quit(failures)
