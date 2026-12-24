extends Control

# An untimed delivery on a closed stretch of the real city. The title scene
# is reloaded on exit, so the practice kit and car never enter the campaign.
const T:=preload("res://scripts/air_type.gd")
const Press:=preload("res://scripts/press.gd")
const Map:=preload("res://scripts/tootorial_map.gd")
const START:=Vector3(2.4,0,16.)
const ORDER:=Vector3(2.4,0,11.)
const CAR:=Vector3(2.4,0,4.)
const BAY:=Vector3(2.4,0,-33.)
const DOOR:=Vector3(4.9,0,-37.)
const STOP_RADIUS:=4.
enum {PICKUP,JUMP,BOARD,VENT,PHONE,ROUTE,DRIVE,BRAKE,EXIT,DELIVER,BELL,DONE}
var g:Node3D
var car:Node3D
var step:=-1
var bag:Node3D
var lid:MeshInstance3D
var card:Control
var action:Label
var detail:Label
var keycap:Label
var counter:Label
var pause_hint:Label
var ticks:Array[Polygon2D]=[]
var panel:ColorRect
var menu:Control
var heading:Label
var copy:Label
var primary:Button
var reference:Button
var reset:Button
var leave:Button
var chart:Map
var waiting:=false
var previous:=""
var flashed:=0.

func begin(game:Node3D)->void:
	g=game
	name="Tootorial"
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_IGNORE
	car=g.cars[0]
	car.set_meta("occupied",false)
	# Give the first-time driver room to react on this two-block run.
	var handling:Dictionary=g.SEDAN.duplicate()
	handling.merge({"name":"PRACTICE CAR","power":8.,"top":9.5},true)
	car.set_meta("handling",handling)
	# Clear the practice lane of traffic and crossing pedestrians.
	for other:Node3D in g.vehicle_obstacles:
		if other!=car and absf(other.position.x)<8.:other.hide()
	for person:Node3D in g.people:
		if absf(person.position.x)<7.:person.hide()
	g.city.weather.hold=3600.
	g.game_interface.radio_card.position.x=655.
	g.game_interface.cash_card.hide()
	g.game_interface.score_label.get_parent().hide()
	g.hud.hide()
	g.banner.hide()
	_build_card()
	_build_menu()
	chart=Map.new()
	add_child(chart)
	chart.build(g.destination_map)
	chart.confirmed.connect(func():
		_set_step(DRIVE)
		_resume())
	chart.cancelled.connect(_resume)
	bag=Node3D.new()
	g.add_child(bag)
	lid=preload("res://scripts/kitchen.gd").hot_drop(bag)
	g.city._prop_shadow(bag,Vector3.UP*.004,Vector2(.57,.57))
	_restart()

func _restart()->void:
	g.boarding.finish()
	if g.current_car:g.radio.disembark(g)
	g.current_car=null
	g.player.show()
	g.player.position=START
	g.player.rotation.y=0.
	g.reset_jump()
	g.gas=100.
	g.fart_cooldown=0.
	g.windows_open=false
	g.passenger=false
	g.cabin=0.
	g.heat=0.
	_reset_car()
	g.camera_subject=g.player
	g._center_view()
	g.update_camera(1.)
	bag.position=ORDER+Vector3.UP*g.city.street_floor(ORDER)
	lid.rotation.x=-1.72
	bag.show()
	_set_step(PICKUP)
	_resume()

func _reset_car()->void:
	g.nitrous.cut()
	g.vehicle_effects.release_driver(car)
	g.pushes.reset(car)
	car.show()
	car.position=CAR
	car.rotation=Vector3.ZERO
	car.set_meta("speed",0.)
	car.set_meta("tire_sample",CAR)
	if g.current_car:
		g.player.position=CAR
		g._center_view()

func _set_step(next:int)->void:
	if step==next:return
	step=next
	g.sound.select_tick()
	var stop:=ORDER
	var words:="PICK UP"
	var radius:=1.55
	if step in [JUMP,BOARD]:
		stop=CAR
		words="BLUE CAR"
		radius=2.45
	elif step>=DELIVER:
		stop=DOOR
		words="DROP OFF" if step==DELIVER else "DOORBELL"
	elif step>=DRIVE:
		stop=BAY
		words="PARK HERE"
		radius=STOP_RADIUS
	var marked:=step in [PICKUP,BOARD,DRIVE,BRAKE,EXIT,DELIVER,BELL]
	g.delivery_marker.visible=marked
	g.delivery_marker.position=stop
	var ring:MeshInstance3D=g.delivery_marker.get_node("DeliveryInnerRing")
	ring.scale=Vector3(radius/2.4,1.,radius/2.4)
	var sign:Label3D=g.delivery_marker.get_node("ObjectiveLabel")
	sign.text=words
	sign.font=T.HEAD
	sign.font_size=48
	sign.position.y=2.1 if step==BOARD else 1.45
	sign.outline_size=12
	g.destination_map._set_pin(words if marked else "",stop if marked else Vector3.INF)
	previous=""
	for i in ticks.size():
		ticks[i].color=T.MINT if i<step else T.SUN if i==step else Color("36435a")
	counter.text="%02d   /   %02d"%[mini(step+1,DONE),DONE]
	if step==DONE:
		_dialog("DELIVERED!","Two pizzas, one toot and no complaints.\nYour story and cash are right where you left them.")

func _build_card()->void:
	card=Press.card(self,Rect2(24,22,594,143))
	Press.strip(card,Rect2(1,4,589,138),Color("070c1ab0"),10)
	Press.strip(card,Rect2(0,0,589,138),Color("0c1427f5"),10)
	Press.strip(card,Rect2(0,0,159,33),T.SUN,6)
	T.label(card,"TOOT-ORIAL",Rect2(15,0,144,32),24,T.INK,T.HEAD)
	T.label(card,"HOT DROP",Rect2(173,1,113,30),19,T.MINT,T.NARROW)
	counter=T.label(card,"",Rect2(487,1,82,30),17,T.PAPER,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in DONE:ticks.append(Press.strip(card,Rect2(280+i*18,14,15,6),T.MINT,1.))
	Press.strip(card,Rect2(14,48,133,40),T.MINT,6)
	keycap=T.label(card,"",Rect2(17,46,128,42),23,T.INK,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	action=T.label(card,"",Rect2(161,44,408,48),33,T.PAPER,T.HEAD)
	detail=T.label(card,"",Rect2(16,92,551,35),19,Color("d9e6ff"))
	pause_hint=Press.outline(T.label(card,"",Rect2(6,144,500,30),17,T.PAPER,T.BOLD),4,T.INK)

func _device(kb:String,xbox:String,ps:="")->String:
	if not g.using_pad:return kb
	var device:=Input.get_joy_name(g.pad_device).to_lower()
	if ps!="" and ("playstation" in device or "dual" in device or "sony" in device or "ps4" in device or "ps5" in device):return ps
	return xbox

func _cue(key:String,what:String,tip:String)->void:
	var id:=key+what+tip
	if previous==id:return
	previous=id
	keycap.text=key
	action.text=what
	detail.text=tip
	T.fit(keycap,23,116.)
	T.fit(action,33,402.)
	T.fit(detail,19,544.)
	pause_hint.text=_device("Esc","Menu","Options")+"    /    Pause  •  All controls  •  Restart"

func _near(point:Vector3,radius:float)->bool:
	return Vector2(g.player.position.x-point.x,g.player.position.z-point.z).length()<=radius

func _prompt()->void:
	if g.boarding.locking():
		_cue("• • •","Getting in" if g.current_car else "Stepping out","The next tip appears when you’re ready to move.")
		return
	var move:=_device("W A S D","Left stick")
	var use:=_device("E","Y","Triangle")
	var grab:=_device("G","LB","L1")
	var foot:=_device("Hold Shift to sprint. Move the mouse to look around.","Hold L3 to sprint. Look around with the right stick.")
	var gas:=_device("W","RT","R2")
	var brake:=_device("S","LT","L2")
	var hand:=_device("Space","A","Cross")
	var speed:float=absf(car.get_meta("speed",0.))
	match step:
		PICKUP:
			if _near(ORDER,1.95):_cue(grab,"Pick up the pizzas","Use this button to inspect things and make deliveries.")
			else:_cue(move,"Walk to the pizzas",foot)
		JUMP:_cue(hand,"Try a jump-fart","It costs 16 gas. Your order comes with extra beans.")
		BOARD:
			if g.jump_time>0.:_cue(move,"Land by the blue car","Get close to a door to take the wheel.")
			elif g.nearby_car()==car:_cue(use,"Get in the blue car","This one’s yours. Take it for a spin.")
			else:_cue(move,"Walk up to the blue car",foot)
		VENT:_cue(_device("C","B","Circle"),"Open the windows","Let the air out. The pizzas need to breathe.")
		PHONE:_cue(_device("Tab","View","Share"),"Check your phone","Read the delivery request, or open the map with "+_device("M","D-pad up")+".")
		ROUTE:_cue(_device("M","D-pad up"),"Open the city map","Confirm the gold pin to start GPS guidance.")
		DRIVE:
			var tip:=_device("Steer with A / D. Follow the pink line to the green ring.","Steer with the left stick. Follow the pink line to the ring.")
			_cue(gas,"Drive to the drop-off",tip)
		BRAKE:
			if car.position.z<BAY.z-STOP_RADIUS:_cue(brake,"Reverse into the ring","Use "+gas+" to stop backing up. Park inside the green ring.")
			elif speed<.25 and not _near(BAY,STOP_RADIUS):_cue(gas,"Roll into the ring","Ease forward, then hold "+hand+" to park.")
			else:_cue(brake,"Brake inside the ring","Release the gas. Hold "+hand+" for the handbrake.")
		EXIT:_cue(use,"Get out of the car","The last few yards are on foot.")
		DELIVER:
			if _near(DOOR,2.2):_cue(grab,"Deliver the pizzas","Two extra-large Bean Lovers. Don’t forget the doorbell.")
			else:_cue(move,"Walk to the doorstep",_device("Move the mouse to look. Middle click centers the view.","Look with the right stick. Press R3 to center the view."))
		BELL:
			if _near(DOOR,3.):_cue(_device("F","RB","R1"),"Fart to ring the bell","The buzzer’s broken. Give them a courtesy toot.")
			else:_cue(move,"Return to the doorstep","The customer can’t hear you from here.")

func _build_menu()->void:
	panel=ColorRect.new()
	panel.size=size
	panel.color=Color("03081abb")
	add_child(panel)
	menu=Press.card(panel,Rect2(368,97,544,526))
	T.frame(menu,Rect2(0,0,544,526),Color("0d192e"),12,2,Color("304866"))
	Press.strip(menu,Rect2(31,25,46,5),T.SUN,2.)
	T.label(menu,"TOOT-ORIAL    /    HOT DROP",Rect2(88,10,400,32),17,T.MINT,T.NARROW)
	heading=T.label(menu,"",Rect2(31,42,490,62),51,T.PAPER,T.HEAD)
	copy=T.label(menu,"",Rect2(34,103,488,72),20,T.PAPER)
	var ui:Control=g.game_interface
	primary=ui._menu_button(menu,"RESUME","",Vector2(82,192),T.SUN)
	reference=ui._menu_button(menu,"ALL CONTROLS","5 TOPICS",Vector2(82,260),T.MINT)
	reset=ui._menu_button(menu,"START OVER","PRACTICE",Vector2(82,328),T.PAPER)
	leave=ui._menu_button(menu,"TITLE SCREEN","LEAVE",Vector2(82,396),Color("ff8593"))
	T.label(menu,"No time limit    •    Story progress is safe",Rect2(0,467,544,32),17,T.MINT,T.BODY,HORIZONTAL_ALIGNMENT_CENTER)
	var choices:Array[Button]=[primary,reference,reset,leave]
	ui._enable_menu_focus(choices)
	for i in choices.size():
		var item:=choices[i]
		item.focus_neighbor_top=item.get_path_to(choices[i-1])
		item.focus_neighbor_bottom=item.get_path_to(choices[(i+1)%choices.size()])
	primary.pressed.connect(_continue)
	reference.pressed.connect(_controls)
	reset.pressed.connect(_restart)
	leave.pressed.connect(g._return_title)

func _dialog(title:String,body:String)->void:
	g.paused=true
	card.hide()
	panel.show()
	heading.text=title
	copy.text=body
	var play:="CONTINUE" if g.campaign.logbook.started else "PLAY STORY"
	var words:="OPEN MAP" if waiting else play if step==DONE else "RESUME"
	primary.get_child(0).text=words
	primary.get_child(1).text=_device("Enter","A","Cross")
	primary.accessibility_name=words
	reset.get_child(0).text="PLAY AGAIN" if step==DONE else "START OVER"
	primary.grab_focus()

func _controls()->void:
	g.game_interface.settings_panel.controls()

func _continue()->void:
	if waiting:_open_map()
	elif step==DONE:
		get_tree().set_meta("play_after_tootorial",true)
		g._return_title()
	else:_resume()

func _resume()->void:
	waiting=false
	panel.hide()
	card.show()
	g.paused=false
	_prompt()

func toggle_pause()->void:
	if g.paused:
		if chart.visible:chart._back()
		elif step!=DONE:_resume()
	else:_dialog("PIT STOP","Take a breather or review the controls.\nYou can restart this delivery at any time.")

func _open_map()->void:
	waiting=false
	g.paused=true
	panel.hide()
	card.hide()
	_set_step(ROUTE)
	chart.display(BAY)

func handle(event:InputEvent)->bool:
	if g.leaving_run:return true
	if chart.visible:
		chart.handle(event)
		return true
	if not event.is_pressed() or event.is_echo():return false
	var key:Key=event.keycode if event is InputEventKey else KEY_NONE
	var btn:int=event.button_index if event is InputEventJoypadButton else -1
	if key==KEY_ESCAPE or btn==JOY_BUTTON_START or (g.paused and btn==JOY_BUTTON_B):
		if step==DONE:g._return_title()
		else:toggle_pause()
		return true
	if g.paused:
		if waiting and (key==KEY_M or btn==JOY_BUTTON_DPAD_UP):
			_open_map()
			return true
		return false
	if key==KEY_F1:
		toggle_pause()
		_controls()
		return true
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_MIDDLE:g._center_view()
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP:g.camera_zoom=maxf(.72,g.camera_zoom-.08)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:g.camera_zoom=minf(1.4,g.camera_zoom+.08)
	if key==KEY_V:g.close_camera=not g.close_camera
	if btn==JOY_BUTTON_RIGHT_STICK:g._center_view()
	if g.boarding.locking():return true
	if key==KEY_G or btn==JOY_BUTTON_LEFT_SHOULDER:
		if step==PICKUP and _near(ORDER,1.95):
			bag.hide()
			_set_step(JUMP)
		elif step==DELIVER and _near(DOOR,2.2):
			bag.position=DOOR+Vector3.UP*g.city.street_floor(DOOR)
			lid.rotation.x=0.
			bag.show()
			_set_step(BELL)
	elif key==KEY_SPACE or btn==JOY_BUTTON_A:
		if not g.current_car:
			g.toot(true)
			if step==JUMP and g.jump_time>0.:_set_step(BOARD)
	elif key==KEY_F or btn==JOY_BUTTON_RIGHT_SHOULDER:
		var fuel:float=g.gas
		g.toot()
		if step==BELL and _near(DOOR,3.) and g.gas<fuel:_set_step(DONE)
	elif key==KEY_E or btn==JOY_BUTTON_Y:
		if step==BOARD and g.nearby_car()==car:
			g._street_action(g._change_vehicle)
			if g.current_car==car:_set_step(VENT)
		elif step==EXIT:
			g._street_action(g._change_vehicle)
			if not g.current_car:
				g.player.rotation.y=atan2(g.player.position.x-DOOR.x,g.player.position.z-DOOR.z)
				g.camera_subject=g.player
				g._center_view()
				_set_step(DELIVER)
	elif g.current_car:
		if key==KEY_C or btn==JOY_BUTTON_B:
			g.vent()
			g.banner.hide()
			if step==VENT and g.windows_open:_set_step(PHONE)
		elif step in [PHONE,ROUTE] and (key==KEY_TAB or btn==JOY_BUTTON_BACK):
			waiting=true
			_dialog("INCOMING    /    FLO","“Two pizzas, up the street. The buzzer’s broken.\nYou’ll have to improvise.”")
		elif step in [PHONE,ROUTE] and (key==KEY_M or btn==JOY_BUTTON_DPAD_UP):_open_map()
		elif key==KEY_H or btn==JOY_BUTTON_LEFT_STICK:g.honk()
		elif key==KEY_J:g.radio.toggle(g)
		elif key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			g.radio.tune(g,-1 if key==KEY_BRACKETLEFT or btn==JOY_BUTTON_DPAD_LEFT else 1)
	return true

func _drive(dt:float)->void:
	g.update_car(dt,Vector2.ZERO)
	var speed:float=absf(car.get_meta("speed",0.))
	var at:=car.position
	if at.z<BAY.z-12. or at.z>CAR.z+9. or absf(at.x)>5.5:
		_reset_car()
		_set_step(DRIVE)
		flash("Back at the start. Follow the pink line to the ring.")
	elif _near(BAY,STOP_RADIUS) and speed<.75:
		g.vehicle_effects.release_driver(car)
		car.set_meta("speed",0.)
		g.nitrous.cut()
		_set_step(EXIT)
	elif at.z<BAY.z+maxf(3.8,speed*speed/50.+speed*.32):_set_step(BRAKE)
	else:_set_step(DRIVE)

func flash(text:String)->void:
	g.message(text,2.3)
	g.banner.position.y=196.
	flashed=2.3

func advance(dt:float)->void:
	# Use the normal movement, vehicle and camera systems without ticking
	# jobs, street encounters, collectibles, timers or career rewards.
	g.boarding.prepare()
	g.terrain.begin_step()
	g.game_time+=dt
	if step==PICKUP:
		# The box folds as the learner walks up. Never gate pickup on the pose.
		var reach:=smoothstep(.89,2.26,g.player.position.distance_to(ORDER))
		lid.rotation.x=move_toward(lid.rotation.x,-1.72*reach,dt*4.2)
	g.fart_cooldown=maxf(0.,g.fart_cooldown-dt)
	g.horn_cooldown=maxf(0.,g.horn_cooldown-dt)
	g.gas=maxf(24.,g.gas)
	g.heat=0.
	g._orbit_input(dt)
	g.vehicle_effects.advance(dt)
	g._update_wagon_wipers(dt)
	if g.boarding.locking():
		if g.current_car:g.player.position=car.position
	elif step in [DRIVE,BRAKE]:_drive(dt)
	elif not g.current_car:
		var move:=Vector2(float(g.pressed(KEY_D))-float(g.pressed(KEY_A))+g.axis(JOY_AXIS_LEFT_X),
			float(g.pressed(KEY_S))-float(g.pressed(KEY_W))+g.axis(JOY_AXIS_LEFT_Y)).limit_length()
		g._move_on_foot(move.rotated(-g.view_yaw),dt)
		var goal:=DOOR if step>=DELIVER else CAR if step==BOARD else ORDER
		if not _near(goal,20.):
			g.player.position=goal+Vector3.BACK*4.
			g.reset_jump()
			g.player.rotation.y=0.
			g._center_view()
			flash("Back on the delivery route. Head for the green ring.")
	g.radio.update(g,dt,g.current_car!=null,false)
	g.game_interface.tick_radio(dt)
	g.update_clouds(dt)
	g.update_camera(dt)
	g.city.update_weather(g.camera,g.wind)
	g.sound.mix_for(g,dt)
	g.terrain.finish_step(g)
	g.vehicle_effects.road_effects(g,dt)
	g.boarding.advance(dt)
	g.nitrous.pose(g)
	g.update_hud()
	g.hud.hide()
	g.game_interface.cash_card.hide()
	flashed=maxf(0.,flashed-dt)
	if flashed<=0.:g.banner.hide()
	_prompt()
