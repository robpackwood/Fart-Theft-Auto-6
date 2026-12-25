extends SceneTree

class Driver extends "res://tests/test_driver.gd":
	var joystick:=Vector2.ZERO
	var tilt:=.0
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_LEFT_X:return joystick.x
			JOY_AXIS_LEFT_Y:return joystick.y
			JOY_AXIS_RIGHT_Y:return tilt
		return .0

var failures:=0
var g:Driver
var map:Control
var a:Control
var c:Node

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error("FAIL "+label)
		failures+=1

func press(code:int,button:=false)->void:
	for down in [true,false]:
		var event:InputEvent
		if button:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func click(where:Vector2)->void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=where
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)

func driving_gps()->void:
	var mini=g.game_interface.gameplay.get_node("Compass").find_child("Minimap",true,false)
	var car:=g.cars[0]
	g.current_car=car
	car.position=Vector3.ZERO
	g.player.position=car.position
	g.wind=Vector3.RIGHT
	var east:=Vector3(46.,0.,0.)
	map._set_pin("Test street",east)
	g.delivery_marker.position=east
	c.gps="copies"
	c.last_position=east
	g.camera.rotation.y=PI
	var route_text:String=map.guidance(car.position)
	var plans:int=map.plans
	check(route_text.begins_with("◆") and map.route.size()>=2,"Street route ready before steering")
	# Change the heading without moving or changing the destination.
	for i in 8:
		car.rotation.y=-i*PI/4.
		mini._process(.016)
		var rotation:Transform2D=mini.chart.get_transform()
		var ahead:Vector3=car.position-car.basis.z*12.
		var right:Vector3=car.position+car.basis.x*12.
		var screen:Vector2=rotation*mini._map(ahead)
		var tile:Vector2=rotation*(mini.roads.get_transform()*mini._tile(ahead))
		check(screen.is_equal_approx(tile) and screen.is_equal_approx(mini.CENTER+Vector2.UP*12.*mini.zoom),
			"Roads and route ahead stay aligned at heading %d"%i)
		check((rotation*mini._map(right)).is_equal_approx(mini.CENTER+Vector2.RIGHT*12.*mini.zoom),
			"Right turn stays on the right at heading %d"%i)
		check(is_zero_approx(mini.pointer.rotation) and (mini.pointer.position+mini.pointer.pivot_offset).is_equal_approx(mini.CENTER),
			"Car stays centered pointing up at heading %d"%i)
		var arrow:String=["→","↗","↑","↖","←","↙","↓","↘"][i]
		g._show_objective_arrow("CHECKPOINT")
		check(map.guidance(car.position).begins_with("◆ "+arrow) and g.delivery_arrow.text.begins_with(arrow),
			"Waypoint and objective arrows follow the vehicle at heading %d"%i)
		var east_on_map:=Vector2.RIGHT.rotated(-i*PI/4.)
		check(c.alert.guide() and Vector2.UP.rotated(c.alert.nav_arrow.rotation).is_equal_approx(east_on_map),
			"Story GPS ignores the orbit camera at heading %d"%i)
		check(Vector2.RIGHT.rotated(mini.wind_arrow.rotation).is_equal_approx(east_on_map),
			"Wind follows the road at heading %d"%i)
	car.rotation.y=-PI*.5
	car.set_meta("speed",-3.)
	mini._process(.016)
	check(map.plans==plans and map.guidance(car.position).begins_with("◆ ↑"),"Reversing keeps the nose up without replanning")
	g.current_car=null
	g.player.rotation.y=.7
	mini._process(.016)
	check(is_zero_approx(mini.chart.rotation) and is_equal_approx(mini.pointer.rotation,-.7)
		and is_zero_approx(mini.wind_arrow.rotation) and map.guidance(g.player.position).begins_with("◆ →"),
		"Exiting returns to north-up pedestrian navigation")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	map=g.destination_map
	c=g.campaign
	c.play()
	c.join("buns")
	for i in 4:g._process(1./30.)
	var old:Vector3=map.destination
	var t:float=g.game_time
	press(KEY_M)
	a=map.atlas
	check(map.visible and a.visible and a.job=="buns" and a.pages[0].size()==preload("res://scripts/episodes.gd").required(),"Map opens to the active objective and also lists fresh jobs")
	check(a.waypoint==map.mission_stop() and a.waypoint.is_finite(),"Live objective is accurate")
	press(KEY_RIGHT)
	check(a.tab==1 and a.pages[1].size()>=6,"Stores are on the map")
	var service:={"PIZZA BUTT":0,"SLIDER PALACE":0,"TACO HUT":0}
	for entry:Dictionary in a.pages[1]:
		if not entry.title in service:continue
		var curb:Vector3=g.city.directory.curb(g.city,entry.title,entry.spot)
		if curb.is_finite() and g.city.clear_at(curb,1.27) and curb.distance_to(entry.spot)<10.:
			service[entry.title]+=1
	check(service=={"PIZZA BUTT":3,"SLIDER PALACE":18,"TACO HUT":14},"All 35 restaurant pins in Stores resolve to a usable curb "+str(service))
	press(KEY_DOWN)
	a._process(.2)
	check(a.index==1 and a.route.size()>0 and map.destination==old,"Preview route leaves navigation untouched")
	press(KEY_RIGHT)
	press(KEY_END)
	check(a.tab==2 and a.zoom==a.ZOOM_MIN,"Whole-island view")
	g._process(.09)
	check(g.game_time==t,"Map stops the clock")
	press(KEY_ESCAPE)
	check(not a.visible and not map.visible and old==map.destination and not g.paused,"Cancel restores play with prior destination")
	press(JOY_BUTTON_DPAD_UP,true)
	press(JOY_BUTTON_DPAD_DOWN,true)
	check(a.index==1,"Controller scrolls through the other jobs")
	press(JOY_BUTTON_A,true)
	check(a.holding and c.logbook.active=="buns","No silent checkpoint loss")
	press(JOY_BUTTON_B,true)
	check(not a.holding and a.visible,"Cancel switch keeps the map open")
	press(JOY_BUTTON_A,true)
	press(JOY_BUTTON_A,true)
	check(c.logbook.active=="" and c.logbook.steps.has("buns") and c.gps==a.job and map.has_pin(),"Switch from map saves current checkpoint and tracks the new job")
	press(JOY_BUTTON_DPAD_UP,true)
	var previous:float=a.zoom
	g.tilt=1.
	g.joystick=Vector2(-1.,.7)
	for i in 7:a._process(1./30.)
	g.tilt=.0
	g.joystick=Vector2.ZERO
	a._process(.2)
	check(a.zoom<previous and a.job=="" and a.waypoint.is_finite() and g.city.clear_at(a.waypoint,1.2),"Sticks pan and zoom to a reachable custom waypoint")
	var custom:Vector3=a.waypoint
	press(JOY_BUTTON_A,true)
	check(not map.visible and c.logbook.tracked=="" and map.has_pin() and map.destination==custom,"A pins the new street and releases the former job")
	press(KEY_M)
	check(a.waypoint==custom and a.index==-1,"Reopening shows the street pin")
	press(KEY_END)
	click(Vector2(326,45))
	check(not a.waypoint.is_finite(),"Open water cannot be pinned")
	press(KEY_ENTER)
	check(map.visible and map.destination==custom,"Invalid pin preserves old destination")
	click(a._screen(Vector2(138,3)))
	check(a.waypoint.is_finite() and g.city.clear_at(a.waypoint,1.2),"River clicks snap to a crossing")
	click(a.SET.get_center())
	check(not map.visible and map.destination==a.waypoint,"Pointer sets a pin")
	press(KEY_M)
	press(KEY_DELETE)
	check(not map.visible and not map.has_pin(),"Clear removes the pin")
	press(KEY_M)
	press(KEY_F)
	check(not a.visible and map.visible and map.destinations.has_node("Directory"),"Existing archives and all activities remain available")
	map.hide()
	c.logbook.begin("buns")
	c.logbook.complete("buns")
	c.join("copies")
	g._process(.03)
	check(map.has_pin() and map.destination==c.copies.anchor,"Meter objective survives GPS refresh")
	press(KEY_M)
	check(a.job=="copies" and a.waypoint==c.copies.anchor,"Meter location is accurate on the map")
	press(KEY_TAB)
	check(not map.visible and c.phone.visible and c.phone.current()=="copies","Shortcut opens selected job in the phone")
	press(KEY_TAB)
	c.hold()
	driving_gps()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.24).timeout
	if failures==0:print("PASS atlas")
	quit(failures)
