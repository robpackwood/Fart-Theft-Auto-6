extends Node3D

# Official courier events run inside the street simulation. Race distance
# is measured between consecutive gates, never by the crow-flies distance
# to the finish. A recovery costs time and returns to the last earned gate.
const Book:=preload("res://scripts/episodes.gd")
const Routes:=preload("res://scripts/race_routes.gd")
const Line:=preload("res://scripts/race_line.gd")
const Entry:=preload("res://scripts/race_entry.gd")
enum {OFF, GRID, COUNT, GO, RESULT}
const RECOVERY:=1.65

var g:Node3D
var active:=false
var id:=""
var spec:Dictionary
var line:=Line.new()
var roster:Array[Entry]=[]
var cars:Dictionary={}
var phase:=OFF
var count:=0.
var last_beat:=0
var waiting:=0.
var launch:=0.
var freezing:=0.
var target:=0
var place:=1
var best:=0
var score_ms:=0
var personal:=false
var won:=false
var assist:=false
var expanded:=false
var loss_recorded:=false
var in_front:=false
var bonus:=false
var previous_camera:=false
var first_win:=false
var board:=preload("res://scripts/race_broadcast.gd").new()
var player:Entry
var slow:=.0
var gap:=.0
var furniture:=preload("res://scripts/race_furniture.gd").new()
var detours:Dictionary={}

# Keep the oncoming lane open on narrow connectors. Only new trips use
# this list. Existing vehicles stay on their routes, including at junctions.
func _divert()->void:
	detours.clear()
	for mid:Vector3 in g.island_traffic.grid.values():
		var p:=Line.flat(mid)
		var m:=line.nearest(p,.0,line.length)
		var offset:=p-line.point(m)
		if offset.length_squared()>30.*30.:continue
		if offset.dot(Line.right(line.direction(m)))<.0 or absf(offset.length()-23.)>1. or line.turn_at(m-26.)-m<26.:
			detours[mid]=true

func keep_clear(at:Vector3,avoid:=.0)->bool:
	for entry in roster:
		if entry.car.position.distance_squared_to(at)<avoid*avoid:return true
	return false

func setup(host:Node3D)->void:
	g=host
	add_child(furniture)
	board.build(self)
	hide()

func modal()->bool:
	return active and (phase!=GO or expanded)

var outlook:={}

func _lights()->void:
	var damp:bool=spec.lights=="rain"
	g.city.weather.select(g.city,g.camera,g.city.weather.STORM if damp else g.city.weather.BREEZE)
	g.city.set_lighting(false,spec.lights=="sunset")

func enter(event:String)->void:
	id=event
	spec=Routes.EVENTS[id]
	line.set_event(id)
	previous_camera=g.close_camera
	if outlook.is_empty():outlook=g.city.weather.save_front()
	active=true
	bonus=id=="dock" and Book.evidence(g.campaign.logbook.done)==3
	_lights()
	_divert()
	_grid()

func _borrow(i:int)->Node3D:
	var series:int=spec.player if i==0 else spec.opponents[i-1]
	var key:="loan-"+id if i==0 else "courier-"+id+str(i)
	if cars.has(key):return cars[key]
	var car:Node3D=g.make_car(Vector3.ZERO,Color(spec.paint[i]),false,series,"MARTY" if not i else spec.rivals[i-1])
	car.name="Race_"+key
	# Competitors stay in the physical collision list, but are never
	# available through the parked-car interaction.
	if i>0:g.cars.erase(car)
	cars[key]=car
	return car

func _clear()->void:
	for entry in roster:entry.retire(g)
	roster.clear()
	player=null

func _grid()->void:
	_clear()
	phase=GRID
	expanded=false
	board.hover=0
	first_win=not g.campaign.logbook.done.has(id)
	waiting=.0
	launch=.0
	freezing=.0
	gap=.0
	count=3.
	slow=.0
	place=1
	target=0
	loss_recorded=false
	won=false
	score_ms=0
	personal=false
	best=g.campaign.logbook.best.get(id,0)
	assist=int(g.campaign.logbook.failed.get(id,0))>=2
	g.close_camera=true
	g.mission=14
	g.pursuit.reset(g)
	g.heat=.0
	g.nitrous.cut()
	g.gas=maxf(g.START_RESERVE,g.gas)
	if id=="dock":g.gas=100. if bonus else minf(66.,g.gas)
	g.camera_shake=.0
	g.horn_cooldown=.0
	g.fart_cooldown=.0
	g.street_guide.cancel()
	g.wedding.ui.clear_call()
	g.wedding.ui.comic.hide()
	g.banner.hide()
	g.message_time=.0
	for i in spec.opponents.size()+1:
		var entry:=Entry.new()
		var vehicle:=_borrow(i)
		entry.setup(g,line,vehicle,i,spec)
		roster.append(entry)
		if not i:player=entry
		vehicle.hide()
		if entry.pilot:
			entry.pilot.pace=.78 if assist else 1.
	if not _align():
		# A grid blocked by a pile-up is recoverable from the phone.
		player.car.show()
		g.campaign.hold()
		g.message("Grid blocked. Let traffic clear, then join from the phone.",3.)
		return
	place=roster.size() if spec.opponents.size()==2 else 1
	in_front=false
	furniture.load_course(line)
	show()
	_target()
	g.camera_subject=null
	g._center_view()
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
	g.sound.suspend()
	g.sound.select_tick()
	g.sound.voices.announce("ready",id=="dock")

func _vacant(entry:Entry,station:float,lane:float)->bool:
	var pos:=Line.street(line.point(station,lane))
	var heading:=Line.heading(line.direction(station))
	if not g.city.car_fits(pos,heading,g.vehicle_obstacles,entry.car,pos,g.people):return false
	# car_fits permits motion out of overlapping footprints. Grid spots
	# must be unoccupied even if the borrowed car had another heading.
	for vehicle in g.vehicle_obstacles:
		if vehicle!=entry.car and vehicle.visible and vehicle.position.distance_squared_to(pos)<6.1:return false
	return true

func _align()->bool:
	# Move the entire formation in unison when the front row is occupied.
	# Leave enough distance to approach and earn the first gate.
	var stagger:=-6.45 if roster.size()==3 else .0
	for offset:float in [.0,-5.8,5.8,-11.6,11.6,-17.4,17.4,-23.2,23.2,-29.,29.,-34.8,-40.6,-46.4,-52.2,-58.]:
		if offset>line.gate[0]-16.:continue
		var fits:=true
		for entry in roster:
			entry.start=offset+(stagger if entry==player else .0)
			if not _vacant(entry,entry.start,entry.home):
				fits=false
				break
		if not fits:continue
		for entry in roster:
			entry.car.show()
			entry.reset(g,entry.start,entry.home)
		return true
	# Independent slots on a congested approach.
	for entry in roster:
		if not _place(entry,.0):return false
		entry.car.show()
	return true

func _place(entry:Entry,mark:float)->bool:
	for i in 25:
		var station:=mark+(i%2*2.-1.)*ceili(i*.5)*5.4
		if station>minf(mark+10.8,line.gate[entry.gate]-9.) or station<maxf(-65.,mark-58.):continue
		for offset:float in [entry.home,-entry.home,.0]:
			if not _vacant(entry,station,offset):continue
			entry.reset(g,station,offset)
			entry.start=station
			return true
	return false

func begin_count()->void:
	if phase!=GRID:return
	phase=COUNT
	g.update_camera(1.)
	board.hover=0
	board.refresh()
	last_beat=4
	count=3.
	waiting=.0
	g.wedding.ui.clear_call()

func _go()->void:
	phase=GO
	launch=.91
	g.wedding.tour.audio.ding(2)
	g.sound.voices.announce("go_go_go" if bonus or id=="final" else "go",id=="dock")
	if bonus:
		g.nitrous.arm(g)
		g.nitrous.tap=1.84
	for entry in roster:
		if entry.slot>0:entry.delay+=.14+.11*entry.slot
	g.update_camera(1.)

func step_menu(dt:float)->void:
	board.queue_redraw()
	if expanded:return
	waiting+=minf(dt,.1)
	if phase in [GRID,RESULT]:_camera()
	if phase==COUNT:
		count-=minf(.1,dt)
		if count<=.0:
			_go()
		elif ceili(count)!=last_beat:
			last_beat=ceili(count)
			g.sound.race_chime(4-last_beat)
			g.sound.voices.announce(str(last_beat),id=="dock")
	g.city.update_weather(g.camera,g.wind)

func _camera()->void:
	var camera:Camera3D=g.camera
	var car:Node3D=player.car
	var wave:=sin(.29*waiting)
	var front:=phase==GRID and roster.size()==2
	var focus:=car.position+Vector3.UP*(.79+.045*wave)
	var offset:=Vector3(2.17+.49*wave,1.18+.26*cos(.32*waiting),-6.6+.6*wave) if front else Vector3(2.52+.58*wave,1.95+.42*sin(.51*waiting),5.91+.5*wave)
	camera.position=car.position+car.basis*offset
	camera.look_at(focus,Vector3.UP)
	camera.rotate_object_local(Vector3.UP,.247)
	camera.fov=41.5
	camera.h_offset=.0
	camera.v_offset=.0

func _target()->void:
	if player.done:return
	target=player.gate
	furniture.advance(target)
	var mark:=line.gate[target]
	var nav:Control=g.destination_map
	nav._set_pin(nav.ACTIVE_MISSION,Line.street(line.point(mark)))

func steer(dt:float)->void:
	if phase!=GO:return
	launch=maxf(.0,launch-dt)
	freezing=maxf(.0,freezing-dt)
	for i in range(1,roster.size()):
		var other:=roster[i]
		if (other.recent>5.35 or other.parked>7.) and not other.done and not g.rollovers.is_active(other.car):
			_recover(other)
		other.move(g,dt)

func _recover(entry:Entry)->bool:
	if entry.done:return false
	var mark:=line.previous(entry.gate)
	if entry.gate>0 and line.turn[entry.gate-1]!=0:mark+=7.
	if not _place(entry,mark):return false
	entry.resets+=1
	if entry==player:
		g.nitrous.cut()
		g.gas=maxf(42.,g.gas)
		g.heat=.0
		g.pursuit.reset(g)
		g.banner.hide()
		freezing=RECOVERY
		g.sound.race_chime(1)
	else:entry.delay=.57
	return true

func recover(sank:=false)->void:
	if not active or phase!=GO or player.done or (freezing>.0 and not sank):return
	if not _recover(player):
		if sank:_grid()
		else:g.message("Traffic on the line. Try again in a moment.",1.9)

func gate_fuel(turn:bool)->float:
	return (14. if turn else 6.)*lerpf(.65,1.,g.preparation())

func tick(dt:float)->void:
	if not active or phase!=GO:return
	if g.current_car!=player.car:
		recover(true)
		return
	var car:=player.car
	car.set_meta("wake_velocity",-car.basis.z*float(car.get_meta("speed",.0)))
	var crossed:=player.measure(dt)
	if crossed and not player.done:
		_target()
		g.gas=minf(100.,g.gas+gate_fuel(line.turn[player.gate-1]!=0))
		g.wedding.tour.audio.ding(player.gate%3)
	place=1
	gap=INF
	for i in range(1,roster.size()):
		var other:=roster[i]
		other.measure(dt)
		if other.done:
			if not player.done or other.stamp<player.stamp:place+=1
		elif not player.done and other.progress>player.progress:place+=1
		gap=minf(gap,player.progress-other.progress)
	in_front=place==1
	if player.done:
		_result()
		return
	if player.recent>2.5 or player.parked>2.7:slow+=dt
	else:slow=.0

func _result()->void:
	phase=RESULT
	board.hover=0
	waiting=.0
	score_ms=maxi(1,roundi(player.stamp*1000.))
	won=place==1
	personal=won and (best==0 or score_ms<best)
	g.sound.suspend()
	g.nitrous.cut()
	g.destination_map._set_pin("",Vector3.INF)
	g.campaign.chat([])
	if won:
		g.campaign.finish(id,score_ms)
		g.wedding.tour.audio.pop()
		g.sound.voices.announce("new_highscore" if personal and best>0 else ("congratulations" if id=="final" else "you_win"),id=="dock")
	else:
		g.campaign.logbook.loss(id)
		loss_recorded=true
		g.sound.race_chime(0)

func again()->void:
	if not active:return
	if phase==RESULT and won:g.campaign.replay_here(id)
	g._street_action(_grid)

func return_to_city()->void:
	if not active:return
	if not won:g.campaign.hold()
	else:
		g._street_action(retire)
		g.campaign.resume_streets()

func retire()->void:
	if not active:return
	if phase!=RESULT:g.sound.voices.cut()
	active=false
	detours.clear()
	phase=OFF
	expanded=false
	board.refresh()
	hide()
	player.car.set_meta("speed",.0)
	g.vehicle_effects.release_driver(player.car)
	g.close_camera=previous_camera
	g.city.weather.resume(g.city,g.camera,outlook)
	g.city.sync_clock()
	g.nitrous.cut()
	_clear()
	g.mission=10
	g.destination_map._set_pin("",Vector3.INF)
	g.update_camera(1.)
	g.update_hud()

func input(event:InputEvent)->bool:
	if not active or g.paused or g.destination_map.visible or g.photo_mode.active or g.immersion.active or g.game_interface.choice_overlay.visible or g.game_interface.shop.visible or g.game_interface.settings_panel.visible:return false
	var key:=-1
	var btn:=-1
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	if event is InputEventJoypadButton and event.pressed:btn=event.button_index
	var accept:=key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] or btn==JOY_BUTTON_A
	var cancel:=key==KEY_ESCAPE or btn in [JOY_BUTTON_START,JOY_BUTTON_B]
	if event is InputEventMouseMotion:
		board.hover=board.choice(board.get_local_mouse_position())
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var action:=board.choice(board.get_local_mouse_position())
		if action==1:accept=true
		if action==2:
			if phase==GRID:
				g.campaign.open_phone(id)
				return true
			if won:key=KEY_R
			else:cancel=true
	if phase==GO and (expanded or key==KEY_M or btn==JOY_BUTTON_DPAD_UP):
		if not expanded or accept or cancel or key==KEY_M or btn==JOY_BUTTON_DPAD_UP:
			expanded=not expanded
			if expanded:
				g.sound.suspend()
				g.radio.update(g,0.,true,true)
				g.nitrous.surge.stream_paused=true
			board.refresh()
		return true
	if phase==GO:
		if key in [KEY_N,KEY_R,KEY_K,KEY_Q,KEY_U] or btn==JOY_BUTTON_X:return true
		if key==KEY_G or btn==JOY_BUTTON_LEFT_SHOULDER:
			g._street_action(recover)
			return true
		if key==KEY_E or btn==JOY_BUTTON_Y:
			g.message("Stay in the race car. Put the job on hold from your phone to leave.",2.)
			return true
		return false
	match phase:
		GRID:
			if accept:begin_count()
			elif cancel:g._toggle_pause()
		COUNT:
			if cancel:g._toggle_pause()
		RESULT:
			if waiting<.33:return true
			if key==KEY_R or btn==JOY_BUTTON_Y:again()
			elif cancel or (accept and won):return_to_city()
			elif accept:again()
	return true
