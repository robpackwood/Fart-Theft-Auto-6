extends Node

# Street addresses are selected from real open businesses. A guest can
# accept a shift at a second branch without changing the phone's save key.
const Book:=preload("res://scripts/episodes.gd")
const T:=preload("res://scripts/air_type.gd")
const View:=preload("res://scripts/shift_view.gd")
const SetPieces:=preload("res://scripts/shift_props.gd")
const Office:=preload("res://scripts/chair_game.gd")
const DRUMS:=[Vector2(-1.73,1.19),Vector2(1.73,1.19),Vector2(-1.73,2.86),Vector2(1.73,2.86)]
const SPOUT:=Vector2(-1.49,1.015)
const PICKUP:=Vector2(-.63,1.046)
const TABLES:=[Vector2(1.757,2.786),Vector2(1.757,1.277),Vector2(-1.757,2.786)]
const ORDERS:=["SHORT & WINDY","BUTT ESPRESSO","TRIPLE FOAM"]
const LUNCHES:=["SIX-INCH","FOOTLONG","PARTY SUB"]
const MISTAKES:=3
const LOSSES:={
	"froth":["OVERSTEAMED","Your last words were ‘room for cream’. There was no room."],
	"spin":["PERMANENT PRESS","The dryer folded you. Even the fitted sheet looked impressed."],
	"pickle":["IN A PICKLE","They put you on the menu. You come with chips."],
	"board":["LAID OFF","The chair got your job. It starts Monday."]
}

var g:Node3D
var story:Node
var s:RefCounted
var active:=false
var playing:=false
var id:=""
var venue:={}
var stage:=0
var ui:View
var art:SetPieces
var office:Office
var paused:=false
var ready_for_input:=false
var limit:=.0
var remaining:=.0
var grace:=.0
var slips:=0
var clock:=.0
var delay:=.0
var won:=false
var passed:=.0
var message:=""
var notice:=.0
var aim:=Vector2.INF
var direction:=""
var status:=""
var juice:=.0
var gauge:=.0
var target:=.0
var tolerance:=.0
var carrying:=false
var destination:=0
var whir:=false
var dial:=.0
var pattern:=PackedInt32Array()
var count:=0
var beat:=.0
var playback:=.0
var lit:=-1
var assists:=0
var repeats:=0

func setup(game:Node3D)->void:
	g=game
	story=g.campaign
	s=g.stores

func _shop(code:String)->Dictionary:
	var kind:String=Book.INDOOR[code]
	var pick:={}
	var closest:=INF
	for entry:Dictionary in g.city.shops_open:
		if entry.kind!=kind:continue
		var at:Vector3=entry.step
		var score:=at.length_squared()
		if code=="board" and entry.title!="REAR ESTATE":score+=100000.
		if score<closest:
			closest=score
			pick=entry
	return pick

func address(code:String)->Vector3:
	var shop:=_shop(code)
	return shop.get("step",Vector3.INF)

func begin(code:String,checkpoint:int)->void:
	id=code
	active=true
	stage=checkpoint
	venue=_shop(id)
	if venue.is_empty():
		story.hold()
		return
	restore()

func restore()->void:
	s.passage.finish()
	g.boarding.finish()
	var out:Vector3=venue.get("normal",Vector3.BACK)
	if g.current_car:
		g._hide_headlights(g.current_car)
		g.current_car.set_meta("speed",.0)
		g.vehicle_effects.release_driver(g.current_car)
		g.current_car=null
	g.passenger=false
	g.player.show()
	g.reset_jump()
	g.pursuit.reset(g)
	g.heat=.0
	g.arrest_timer=.0
	g.police.hide()
	g.player.position=venue.step+out*.63
	g.player.rotation.y=atan2(out.x,out.z)
	s.release_door=Vector3.INF
	g.camera_subject=g.player
	g._center_view()
	g.destination_map._set_pin(g.destination_map.ACTIVE_MISSION,venue.step)
	g.message(Book.title(id).to_upper()+"    /    "+venue.title+"\nWalk through the open door.",3.1)

func caption()->String:
	return Book.title(id).to_upper()+"    /    Walk into "+str(venue.title)

func from_counter(code:String,shop:Dictionary)->void:
	if active or story.logbook.active!="" or Book.INDOOR.get(code)!=shop.kind:return
	story.replay_here(code)
	if story.logbook.active!=code:return
	id=code
	venue=shop
	stage=story.logbook.step_for(id)
	active=true
	take_floor()

func take_floor()->void:
	if not ui:
		ui=View.new()
		s.overlay.add_child(ui)
		ui.setup(self)
		art=SetPieces.new()
		s.room.add_child(art)
		art.setup(self)
		office=Office.new()
		add_child(office)
		office.setup(self)
	playing=true
	g.sound.voices.cut()
	paused=false
	won=false
	clock=.0
	s.bar.hide()
	ui.show()
	art.configure(id)
	art.fan.stream_paused=false
	if id=="board":office.enter()
	_round()

func _round()->void:
	assists=mini(3,story.logbook.failed.get(id,0))
	slips=0
	remaining=.0
	limit=.0
	grace=.32
	ready_for_input=false
	passed=.0
	delay=.0
	carrying=false
	notice=.0
	juice=.0
	gauge=.0
	dial=.0
	target=.0
	tolerance=.0
	whir=false
	playback=.0
	lit=-1
	count=0
	repeats=0
	destination=stage
	pattern.clear()
	s.on_floor=Vector3(.0,0,2.187)
	g.player.rotation.y=s.room.rotation.y
	g.reset_jump()
	s._step(Vector2.ZERO,.0)
	match id:
		"froth":
			target=[.28,.64,.46][stage]
			tolerance=[.16,.136,.112][stage]+.029*assists
			limit=17.-1.5*stage+assists*3.
			aim=SPOUT
		"spin":
			limit=13.+stage*3.7+assists*3.
			_make_pattern()
			_replay()
		"pickle":
			aim=PICKUP
			limit=20.+2.*stage+assists*3.
		"board":
			limit=29.+stage*6.+assists*5.
			office.reset(stage)
	remaining=limit
	_instructions()

func _make_pattern()->void:
	# Never improvise a different ransom in the middle of a replay.
	var seed_value:int=stage+5*int(story.logbook.done.get(id,0))+3*assists
	for i in range(stage+2):
		var number:=posmod(seed_value+int([0,3,1,2][i]),4)
		pattern.append(number)

func _replay()->void:
	beat=.845+assists*.126
	playback=beat*pattern.size()+.76
	lit=-1
	count=0
	aim=Vector2.INF

func _pos()->Vector2:
	return Vector2(s.on_floor.x,s.on_floor.z)

func close_to(point:Vector2)->bool:
	return _pos().distance_squared_to(point)<=pow(.675+assists*.054,2)

func nearest_drum()->int:
	for i in 4:
		if close_to(DRUMS[i]):return i
	return -1

func _prompt(line:String,seconds:=1.18)->void:
	message=line
	notice=seconds

func _miss(line:String)->void:
	slips+=1
	g.sound.cue(false)
	_prompt(line)
	if slips>=MISTAKES:_fail()

func _fail()->void:
	story.logbook.loss(id)
	var lost:Array=LOSSES[id]
	_off_floor()
	g.wrecks.fail(lost[0],lost[1],restore,"CHECKPOINT   /   ROUND %d     •     MORE TIME ON RETRY"%(stage+1))

func _off_floor()->void:
	if not playing:return
	if not won:g.sound.voices.dialogue.stop()
	playing=false
	paused=false
	if office.visible:office.leave()
	ui.hide()
	art.hide()
	s.bar.show()
	s.leave()

func retire()->void:
	_off_floor()
	active=false
	id=""
	venue={}

func _finish()->void:
	var which:=id
	retire()
	story.finish(which)
	g.destination_map._set_pin("",Vector3.INF)
	story.resume_streets()
	g.message("SHIFT COMPLETE    /    "+Book.title(which)+"\n"+message,4.1)
	g.sound.refill()

func _pass(line:String)->void:
	g.sound.voices.say(line)
	won=stage==2
	passed=1.85 if won else 1.33
	_prompt(line,passed)
	if not won:story.checkpoint(id,stage+1)
	g.sound.token(stage+1)
	art.confetti()

func _instructions()->void:
	var pad:bool=g.using_pad
	var action:="[RB]" if pad else "[F]"
	var move:="Left stick" if pad else "WASD"
	match id:
		"froth":
			status=ORDERS[stage]
			if carrying:direction=move+"   Take the cup to the glowing table"
			elif not close_to(aim):direction=move+"   Walk to the espresso machine"
			else:direction=action+"   Fart when the needle hits green"
		"spin":
			status="DRYERS    /    %d OF %d"%[count,pattern.size()]
			if playback>.0:direction="Watch the lights. Remember the order."
			else:direction=action+"   Fart by each dryer in order     "+("[X]" if pad else "[R]")+"   Replay"
		"pickle":
			status=LUNCHES[stage]
			if not carrying:direction=move+"   Collect the sandwich at the counter"
			elif whir:direction=action+"   Fart now! The slicer will cover it."
			elif count==0:direction="Wait for the slicer. Hide one fart before serving."
			else:direction=move+"   Deliver before the pressure hits red"
		"board":
			status=office.status()
			direction=office.tip(pad)

func _cue_spin(dt:float)->void:
	var was:=lit
	playback=maxf(.0,playback-dt)
	lit=-1
	if playback>.0:
		var position:float=pattern.size()-playback/beat
		if position>=.0 and fmod(position,1.)<.71:
			lit=pattern[floori(position)]
	else:
		ready_for_input=true
		if assists>0:aim=DRUMS[pattern[count]]
	if lit>=0 and was!=lit:g.sound.token(lit+1)

func _coffee(dt:float)->void:
	if carrying:
		if close_to(aim):_pass(["That’s one way to grind the beans.","Double shot. Both cheeks.","A little heart in the foam. Bless you."][stage])
		return
	if close_to(SPOUT):ready_for_input=true
	if ready_for_input:
		dial+=dt*(.475+stage*.057)/(1.+assists*.1)
		gauge=pingpong(dial,1.)

func _deli(dt:float)->void:
	if not carrying:
		if close_to(PICKUP):
			carrying=true
			ready_for_input=true
			aim=TABLES[destination]
			g.sound.token(1)
		return
	dial+=dt
	var period:=3.67-.23*stage
	var fraction:=fmod(dial,period)/period
	gauge=fraction
	target=.63
	tolerance=.178-.022*stage+.024*assists
	var live:=absf(fraction-target)<=tolerance
	if live and not whir:art.buzz()
	whir=live
	juice+=dt*(.167+stage*.029)/(1.+assists*.139)
	if juice>=1.:
		_miss("Too much pressure. Let one out when the slicer runs.")
		juice=.24
		if not playing:return
	if count>0 and close_to(aim):
		_pass(["Quiet enough to hear a pickle drop.","No complaints. Not even from the bread.","That’s a wrap. Technically a sub."][stage])

func _action()->void:
	if delay>0. or grace>0. or passed>0. or playback>0.:return
	delay=.355
	match id:
		"froth":
			if carrying or not close_to(SPOUT):
				_prompt("Walk to the glowing table." if carrying else "Stand by the espresso machine.")
				return
			art.toot(SPOUT)
			if absf(gauge-target)>tolerance:
				_miss("Too airy. Wait for green." if gauge>target else "All milk, no rip. Aim for green.")
				return
			carrying=true
			aim=TABLES[destination]
			g.sound.token(2)
			_prompt("Perfect foam! Walk it over.",.85)
		"spin":
			var drum:=nearest_drum()
			if drum<0:
				_prompt("Move to a numbered dryer.")
				return
			art.toot(DRUMS[drum])
			if drum!=pattern[count]:
				_miss("Wrong dryer. Watch the lights again.")
				if playing:_replay()
				return
			count+=1
			g.sound.token(drum+1)
			if count>=pattern.size():
				_pass(["One sock loose.","They’ve agreed to terms.","Both socks. No further demands."][stage])
			elif assists>0:aim=DRUMS[pattern[count]]
		"pickle":
			if not carrying:
				_prompt("Pick up the sub first.")
				return
			art.toot(_pos()+Vector2.DOWN)
			juice=.0
			if not whir:_miss("They heard that! Wait for the green band.")
			else:
				count+=1
				g.sound.token(2)
				_prompt("Nobody heard a thing. Serve the sub!",.95)
		"board":office.push()

func advance(dt:float)->void:
	if not playing:return
	if paused:
		ui.queue_redraw()
		return
	dt=minf(dt,.09)
	clock+=dt
	grace=maxf(.0,grace-dt)
	delay=maxf(.0,delay-dt)
	notice=maxf(.0,notice-dt)
	if passed>0.:
		passed=maxf(.0,passed-dt)
		if passed<=0.:
			if won:
				_finish()
				return
			stage+=1
			_round()
	else:
		var move:Vector2=s.axes() if grace<=.0 else Vector2.ZERO
		if id!="board":s._step(move,dt,1.65 if id=="pickle" and carrying else 2.81)
		match id:
			"froth":_coffee(dt)
			"spin":
				if playback>0.:_cue_spin(dt)
			"pickle":_deli(dt)
			"board":office.advance(dt,move)
		if not playing:return
		if ready_for_input and passed<=0. and playback<=0.:
			remaining=maxf(.0,remaining-dt)
			if remaining<=0.:
				_fail()
				return
	_instructions()
	if id!="board":
		var eye:=Vector3(s.on_floor.x*.43,2.129,3.978)
		var target_pos:=Vector3(s.on_floor.x*.33,.846,1.241)
		if passed>.0 and carrying:
			var focus:=smoothstep(.0,.397,art.serve_time)
			eye=eye.lerp(Vector3(signf(aim.x)*.889,2.073,3.98),focus)
			target_pos=target_pos.lerp(Vector3(signf(aim.x)*2.04,1.079,aim.y-.28),focus)
		g.camera.transform=s.room.transform*Transform3D(Basis.IDENTITY,eye).looking_at(target_pos)
		g.camera.fov=79. if id=="spin" else 73.
		s.clerk.rotation.y=PI+clampf(s.on_floor.x*.34,-.55,.55)
	art.act(dt)
	ui.queue_redraw()

func handle(event:InputEvent)->void:
	var key:=-1
	var b:=-1
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	elif event is InputEventJoypadButton and event.pressed:b=event.button_index
	else:return
	if passed>.0:return
	var back:=key in [KEY_ESCAPE,KEY_BACKSPACE] or b in [JOY_BUTTON_START,JOY_BUTTON_B]
	if paused:
		if key==KEY_TAB or b==JOY_BUTTON_BACK:
			story.hold()
			story.open_phone()
		elif key==KEY_H or b==JOY_BUTTON_B:story.hold()
		elif key==KEY_R or b==JOY_BUTTON_X:
			paused=false
			_round()
		elif back or key==KEY_ENTER or b==JOY_BUTTON_A:paused=false
	elif back or key==KEY_TAB or b==JOY_BUTTON_BACK:paused=true
	elif key in [KEY_F,KEY_SPACE] or b in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_A]:_action()
	elif id=="spin" and (key==KEY_R or b==JOY_BUTTON_X) and playback<=0.:
		repeats+=1
		_replay()
	if playing:
		art.fan.stream_paused=paused
		ui.queue_redraw()
