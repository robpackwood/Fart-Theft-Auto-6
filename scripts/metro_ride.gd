extends Node

# Passenger positions stay in track space. Only the train's travel axis
# changes during a ride. All three coaches share one walkable floor.
const Line:=preload("res://scripts/metro_line.gd")
const Change:=preload("res://scripts/story_change.gd")
const T:=preload("res://scripts/air_type.gd")
var hud:=preload("res://scripts/metro_signs.gd").new()
var job:=preload("res://scripts/brown_line.gd").new()
var layer:=CanvasLayer.new()
var network:Node3D
var g:Node3D
var active:=false
var aboard:=false
var crossing:=false
var exit_next:=false
var line:Line
var stop:Dictionary={}
var way:=1
var platform:=.0
var local:=Vector3.ZERO
var yaw:=.0
var pitch:=.0
var first:=false
var dragging:=false
var wait:=.0
var transition:=Callable()
var destination:=Vector3.ZERO
var doorway:=.0
var grace:=.0
var cooldown:=.0
var eye_dist:=.0

func setup(city_rail:Node3D)->void:
	network=city_rail
	g=network.g
	layer.layer=43
	layer.name="MetroSigns"
	add_child(layer)
	layer.add_child(hud)
	hud.setup(self)
	job.setup(self)

func _service()->bool:
	return not active and g.campaign.live and not g.current_car and not g.runner.flight and not g.paused and g.campaign.logbook.active==""

func entrance()->Dictionary:
	if _service():
		for s:Dictionary in network.stops:
			if g.player.position.distance_squared_to(s.at)>12.49:continue
			var side:float=(g.player.position-s.at).dot(s.out)
			var point:Vector3=s.at+s.out*1.912*signf(side)
			if absf(side)>.83 and g.player.position.distance_squared_to(point)<2.62:return s
	return {}

func street_hint()->void:
	var s:=entrance()
	hud.callout.visible=not s.is_empty()
	if s.is_empty():return
	var block:=Change.blocking(g)
	hud.lift.text=("%s  Ride free    •    %s    /    %s"%["[Y]" if g.using_pad else "[E]","A" if s.line==0 else "B",s.name]) if block.is_empty() else "Metro    /    "+block

func enter()->bool:
	var s:=entrance()
	if s.is_empty():return false
	var block:=Change.blocking(g)
	if not block.is_empty():
		g.message(block,1.9)
		return true
	begin(s)
	return true

func begin(s:Dictionary)->void:
	active=true
	aboard=false
	crossing=false
	exit_next=false
	first=false
	dragging=false
	cooldown=.0
	hud.callout.hide()
	g.street_guide.cancel()
	g.pranks.clear()
	g.reset_jump()
	g.player.show()
	g.game_interface.gameplay.hide()
	g.sound.suspend()
	g.pursuit.pause(true)
	g.campaign.nearby=false
	g.city.freight_yard.listen_to_fan(g.player.position,true)
	g.city.listen_to_fountains(g.player.position,true)
	g.city.signals.listen(g.player.position,true)
	hud.show()
	hud.remaining=.0
	# Start under a full fade so the skip never moves a visible train.
	hud.wipe.show()
	hud.wipe.modulate.a=1.
	wait=.37
	transition=Callable()
	_land(s)

func hub()->bool:
	return stop.index==Line.HUB[line.id]

func can_switch()->bool:
	return stop.index>0 and stop.index<line.stations.size()-1

func terminus(which:int)->String:
	return Line.PLACES[line.id][-1 if which>0 else 0]

func next_stop()->String:
	return Line.PLACES[line.id][line.last if not line.running and line.elapsed<Line.OPEN_TIME else line.target]

func coach()->int:
	return clampi(roundi(local.z/Line.LENGTH)+1,0,2)

func _land(s:Dictionary)->void:
	stop=s
	line=network.tracks[s.line]
	platform=Line.ROWS[s.line][s.index]
	local=Vector3(s.side*3.105,0.,s.z)
	way=1 if s.index<line.stations.size()/2. else -1
	if line.board_time(s.index)>5.:line.arrive_shortly(s.index,way)
	way=line.direction
	yaw=(PI if s.z<.0 else .0)+.392*signf(s.z)*s.side
	pitch=-.109
	g.player.rotation.y=line.base.basis.get_euler().y+yaw
	g.runner.reset()
	grace=.23
	eye_dist=2.85
	_place(.0)
	hud.show_route()
	network.audio[line.id].global_position=g.player.position
	network.audio[line.id].cue(&"lift",-22.)

func _fade(change:Callable)->void:
	transition=change
	wait=.69
	hud.wipe.modulate.a=.0
	hud.wipe.show()

func _summon(travel:int)->void:
	way=travel
	line.arrive_shortly(stop.index,way)
	hud.timetable=.0
	hud.alert("Next train to "+line.terminal())

func closest_stop()->Dictionary:
	if not aboard:return stop
	var index:=line.target if absf(line.at-Line.ROWS[line.id][line.target])<absf(line.at-Line.ROWS[line.id][line.last]) else line.last
	return line.stations[index]

func leave()->void:
	if not active:return
	var s:=closest_stop()
	stop=s
	job.clear()
	active=false
	aboard=false
	crossing=false
	exit_next=false
	wait=.0
	transition=Callable()
	hud.hide()
	hud.wipe.hide()
	g.game_interface.gameplay.show()
	g.reset_jump()
	g.player.show()
	g.player.position=s.step
	var out:Vector3=s.out
	g.player.rotation.y=atan2(-out.x,-out.z)
	g.art.animate(g.player,.0)
	g.camera_subject=null
	g._center_view()
	g.camera_shake=.0
	g.update_camera(1.)
	g.city.update_weather(g.camera,g.wind)
	if g.city.rain_sheets:g.city.rain_sheets.visible=g.city.wet
	g.city.island.ocean.track(g)
	network.audio[line.id].global_position=g.player.position
	network.audio[line.id].cue(&"lift",-22.,.897)
	g.update_hud()

func _back_to_city()->void:
	if job.active:
		g.campaign.hold()
		return
	leave()
	g.message(stop.name+"   /   Street level",1.8)

func _door()->void:
	if crossing:return
	if aboard:
		stop=line.stations[line.last]
		platform=Line.ROWS[line.id][line.last]
	if not line.docked(stop.index):return
	crossing=true
	exit_next=false
	doorway=(coach()-1)*Line.LENGTH
	destination=Vector3(stop.side*2.829 if aboard else -.101*stop.side,0.,doorway)
	line.hold=3.97
	g.runner.reset()

func _action()->void:
	if aboard:
		if line.docked(line.last):_door()
		else:exit_next=not exit_next
	elif line.docked(stop.index):_door()
	elif line.board_time(stop.index)>5. and (line.running or line.last!=stop.index):_fade(_summon.bind(way))
	else:hud.alert("Wait for the doors to open",1.17)

func handle(event:InputEvent)->void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		dragging=event.pressed
		return
	if event is InputEventMouseMotion:
		if dragging:
			yaw=wrapf(yaw-event.relative.x*.0041,-PI,PI)
			pitch=clampf(pitch-event.relative.y*.0032,-.69,.67)
		return
	var key:=KEY_NONE
	var button:=JOY_BUTTON_INVALID
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	elif event is InputEventJoypadButton and event.pressed:button=event.button_index
	else:return
	if key==KEY_ESCAPE or button==JOY_BUTTON_START:
		g._toggle_pause()
		return
	if wait>.0 or crossing:return
	if key==KEY_G or button==JOY_BUTTON_B:
		if job.active and job.victory>.0:return
		_fade(_back_to_city)
	elif key==KEY_C or button==JOY_BUTTON_RIGHT_STICK:
		first=not first
		pitch=-.078
	elif key==KEY_F or button==JOY_BUTTON_RIGHT_SHOULDER:
		if cooldown<=.0:
			if job.active:job.toot()
			else:free_toot()
	elif job.active and aboard:return
	elif key==KEY_E or button==JOY_BUTTON_Y:_action()
	elif not aboard and not job.active:
		if (key==KEY_T or button==JOY_BUTTON_A) and hub():
			var other:Line=network.tracks[1-line.id]
			_fade(_land.bind(other.stations[Line.HUB[other.id]]))
		elif (key==KEY_Q or button==JOY_BUTTON_X) and can_switch():
			_fade(_summon.bind(-way))

func free_toot()->void:
	if g.gas<8.:
		hud.alert("Next stop, lunch. You’re out of gas.")
		return
	g.sound.let_rip(g,false)
	cooldown=.56
	g.gas-=8.
	job.puff(false)

func _through(dt:float)->void:
	var start:=local
	var speed:=dt*3.88
	# Approach down the aisle, then turn through the open pair of doors.
	if not is_equal_approx(local.z,doorway):
		if aboard:local.x=move_toward(local.x,.0,speed)
		local.z=move_toward(local.z,doorway,speed)
	else:
		local=local.move_toward(destination,speed)
	var moved:=local-start
	g.runner.velocity=moved/maxf(.00001,dt)
	g.runner.resolve(moved,moved,.0,dt)
	_turn(moved,dt)
	if local.is_equal_approx(destination):
		aboard=not aboard
		crossing=false
		line.hold=.0
		way=line.direction
		g.runner.reset()
		grace=.22
		yaw=.0 if local.z>=.0 else PI
		pitch=-.076
		if job.active:job.board()
		g.player.rotation.y=line.base.basis.get_euler().y+yaw

func _turn(motion:Vector3,dt:float)->void:
	if motion.length_squared()<.000001:return
	var world:=line.base.basis*motion
	g.player.rotation.y=rotate_toward(g.player.rotation.y,atan2(-world.x,-world.z),dt*14.)

func _walk(move:Vector2,dt:float)->void:
	# Camera-relative motion, including a small centering assist at the
	# narrower gangway between cars. Never carry street momentum on board.
	var intent:=move.rotated(-yaw)
	var sprint:bool=g.pressed(KEY_SHIFT,JOY_BUTTON_LEFT_STICK)
	var motion:Vector3=g.runner.travel(intent*(.94 if sprint else .64),false,false,1.,dt,.0)
	var before:=local
	local+=motion
	if aboard:
		local.z=clampf(local.z,-15.422,15.422)
		var end:=absf(local.z-(coach()-1)*Line.LENGTH)
		var width:=lerpf(.492,.214,smoothstep(3.908,4.875,end))
		# Leave foot room for people sitting opposite the aisle.
		for n in 3:
			var rider:Node3D=network.seated[line.id*9+coach()*3+n]
			if absf(local.z-rider.position.z)<.471:
				if rider.position.x>.0:local.x=minf(.167,local.x)
				else:local.x=maxf(-.167,local.x)
		local.x=clampf(local.x,-width,width)
		if not job.active and line.docked(line.last) and end<.474 and local.x*line.stations[line.last].side>.446 and motion.x*line.stations[line.last].side>.002:_door()
	else:
		local.z=clampf(local.z,-16.154,16.154)
		local.x=stop.side*clampf(stop.side*local.x,1.886,3.49)
		var near_door:=absf(local.z-(coach()-1)*Line.LENGTH)<.484
		if line.docked(stop.index) and near_door and local.x*stop.side<1.891 and motion.x*stop.side<-.002:_door()
	var moved:=local-before
	g.runner.resolve(motion,moved,.0,dt)
	_turn(moved,dt)

func _arm(dir:Vector3)->float:
	var d:=2.382 if aboard else 2.984
	if crossing:return .0
	if absf(dir.z)>.0001:
		var z_wall:=15.625 if aboard else 16.231
		d=minf(d,(z_wall-local.z*signf(dir.z))/absf(dir.z))
	if absf(dir.x)>.0001:
		if aboard:
			d=minf(d,(1.062-local.x*signf(dir.x))/absf(dir.x))
		else:
			var wall:=3.964 if dir.x*stop.side>.0 else 1.813
			d=minf(d,absf(wall*stop.side-local.x)/absf(dir.x))
	if aboard:
		for edge in [-Line.LENGTH*.5,Line.LENGTH*.5]:
			if (edge-local.z)*dir.z<.0 or absf(dir.z)<.0001:continue
			var k:=maxf(.0,absf(edge-local.z)-.586)/absf(dir.z)
			if k<d and absf(local.x+dir.x*(k+.95))>.439:d=k
	return maxf(.0,d)

func _place(dt:float)->void:
	var base:=line.base.translated_local(Vector3.BACK*(line.at if aboard else platform))
	g.player.position=base*local
	g.art.animate(g.player,clampf(g.runner.speed/g.runner.RUN,.0,1.))
	g.player.get_meta("cartoon_hero").position.y=.02
	g.player.get_meta("actor_shadow").position.y=.034
	var back:=Vector3(sin(yaw),0.,cos(yaw))
	var d:=_arm(back)
	eye_dist=minf(eye_dist+dt*7.,d)
	var inside:=first or crossing or eye_dist<.838
	g.player.visible=not inside
	var jiggle:=.0
	if aboard:
		jiggle=sin(line.at*1.39)*.008*line.speed/Line.CRUISE
	elif g.runner.speed>.1:jiggle=.014*sin(g.runner.phase*2.)
	var eye:=local+Vector3.UP*((1.626 if inside else 1.81)+jiggle)
	var sight:=Vector3(-back.x*cos(pitch),sin(pitch),-back.z*cos(pitch))
	if inside and crossing:
		var toward:=destination-local
		# Follow the approach down the aisle, then face through the door.
		toward.z*=2.81
		sight=toward.normalized()+Vector3.DOWN*.094
	elif not inside:
		eye+=back*eye_dist
		eye.y=clampf(1.739+jiggle-pitch*eye_dist*.84,1.122,1.887 if aboard else 1.941)
		sight=(local+Vector3.UP*(1.415+pitch*.54)-eye).normalized()
	g.camera.position=base*eye
	g.camera.look_at(g.camera.position+base.basis*sight)
	g.camera.fov=73. if inside else 69.

func tick(move:Vector2,dt:float)->void:
	if wait>.0:
		wait=maxf(.0,wait-dt)
		hud.wipe.modulate.a=smoothstep(.0,.329,wait)*smoothstep(.0,.3,.69-wait)
		if wait<=.359 and transition.is_valid():
			var change:=transition
			transition=Callable()
			change.call()
			if not active:return
		if wait<=.0:hud.wipe.hide()
	grace=maxf(.0,grace-dt)
	cooldown=maxf(.0,cooldown-dt)
	if aboard and exit_next and line.docked(line.last):_door()
	if crossing:_through(dt)
	elif grace<=.0 and wait<=.0:
		var look:=Vector2(g.axis(JOY_AXIS_RIGHT_X),g.axis(JOY_AXIS_RIGHT_Y)).limit_length()
		yaw=wrapf(yaw-look.x*dt*2.63,-PI,PI)
		pitch=clampf(pitch-look.y*dt*1.51,-.69,.67)
		_walk(move,dt)
	if g.runner.contact:g.footstep_audio.contact(4,g.runner.speed,g.runner.left,.0)
	_place(dt)
	job.tick(dt)
	if not active or g.wrecks.dead:return
	hud.refresh(dt)
