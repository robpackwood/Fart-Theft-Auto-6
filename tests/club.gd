extends SceneTree
class Driver extends "res://tests/test_driver.gd":
	var punch:=0.
	var guard:=0.
	var turn:=0.
	var move:=0.
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_TRIGGER_RIGHT:return punch
			JOY_AXIS_TRIGGER_LEFT:return guard
			JOY_AXIS_RIGHT_X:return turn
			JOY_AXIS_LEFT_X:return move
		return 0.
var g:Driver
var b:RefCounted
var failed:=0
var pad:=false
var hz:=60

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if ok:print("OK ",note)
	else:
		failed+=1
		push_error("%s (bout %d, state %d, health %d, rival %d, wait %.3fs)"%[note,b.match_id,b.state,b.stamina,b.strength,b.waiting])

func send(k:Key,p:JoyButton=JOY_BUTTON_INVALID)->void:
	var e:InputEvent
	if pad and p!=JOY_BUTTON_INVALID:
		e=InputEventJoypadButton.new()
		e.button_index=p
	else:
		e=InputEventKey.new()
		e.keycode=k
	e.pressed=true
	g._input(e)
	g._unhandled_input(e)

func sim(t:float)->void:
	for i in roundi(t*hz):g._process(1./hz)

func jab()->void:
	if pad:g.punch=.95
	else:send(KEY_X)
	sim(.068)
	g.punch=0.
	sim(.181)

func counter()->void:
	g.guard=.96 if pad else 0.
	g.keys=[] if pad else [KEY_Z]
	for frame in hz*3:
		if b.counter>0.:break
		sim(1./hz)
	check(b.counter>.5 and b.board.headline.text.contains("COUNTER"),"A guarded punch opens a clear counter window")
	g.keys=[]
	g.guard=0.
	sim(.14)
	jab()

func combo()->void:
	jab()
	sim(.18)
	jab()
	check(b.streak==2 and b.board.headline.text.contains("FART NOW"),"Two clean taps charge the finisher")
	send(KEY_F,JOY_BUTTON_RIGHT_SHOULDER)
	sim(.15)
	check(b.show.gas.visible and g.fart_cooldown>0.,"The same fart button releases a visible cloud")

func tournament()->void:
	send(KEY_ENTER,JOY_BUTTON_A)
	sim(.21)
	check(b.rival==b.challenger and b.stamina==3 and b.limit==6,"Bell starts the first fight")
	check(b.board.headline.text.contains("R2" if pad else "X"),"Coaching uses the last input device")
	sim(3.)
	check(b.stamina==3,"First opponent gives you time to learn")
	send(KEY_F,JOY_BUTTON_RIGHT_SHOULDER)
	sim(.46)
	check(b.strength==6 and g.sound.last_riff==&"pip","Early release squeaks without bypassing the lesson")
	combo()
	check(b.state==b.REPLAY and b.strength==0,"Gas victory enters the finish shot")
	var old:float=b.clock
	send(KEY_ESCAPE,JOY_BUTTON_START)
	sim(.58)
	check(g.paused and b.clock==old and b.board.visible and not g.game_interface.gameplay.visible and g.game_interface.pause_screen.is_visible_in_tree(),"Pause holds the finish shot")
	send(KEY_ESCAPE,JOY_BUTTON_START)
	sim(1.65)
	check(b.state==b.WON and b.match_id==0 and b.board.intro.visible,"First win leaves the next step up to you")
	send(KEY_ENTER,JOY_BUTTON_A)
	sim(.14)
	send(KEY_ENTER,JOY_BUTTON_A)
	jab()
	check(b.match_id==1 and b.strength==4,"Anita blocks ordinary swings")
	counter()
	check(b.strength==2,"First return lands")
	counter()
	sim(1.85)
	check(b.state==b.WON and b.match_id==1,"Two counters beat Anita")
	send(KEY_ENTER,JOY_BUTTON_A)
	sim(.32)
	send(KEY_ENTER,JOY_BUTTON_A)
	sim(.156)
	combo()
	check(b.strength==2 and b.state==b.BOUT,"The champ protects his last two pips")
	counter()
	sim(1.95)
	check(b.state==b.WON and b.match_id==2 and b.hits_taken==0,"A clean sweep earns the belt")
	check(g.wallet.balance==1200 and b.board.bonus.text.contains("FLAWLESS"),"Purses and flawless bonus pay once per career")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	b=g.club
	var hero:=g.player.transform
	var street:RefCounted=g.boxing
	var car:=g.traffic[0].transform
	g.gas=41.
	# Exercise the whole input path, including the render report which
	# uses F6 in gameplay. A direct _unhandled_input call skips that layer.
	var setting:bool=g.city.island.traced
	var shortcut:=InputEventKey.new()
	shortcut.keycode=KEY_F6
	shortcut.pressed=true
	root.push_input(shortcut)
	shortcut.pressed=false
	root.push_input(shortcut)
	check(g.city.island.traced==setting and not g.running,"F6 no longer bypasses the story")
	g._start_club()
	check(b.active and b.state==b.BILL and g.running and g.mission==10,"Rooftop fight starts in the city")
	if not b.active:
		quit(1)
		return
	tournament()
	check(g.bumper_stickers.CHAMP_STICKER in g.bumper_stickers.unlocked(g),"Belt also unlocks the championship sticker")
	var pool:int=b.show.get_child_count()
	var people:=g.people.size()
	send(KEY_M)
	var main:Node3D=g.player.get_meta("cartoon_hero")
	check(main.palms[0].visible and not b.show.gloves[0].visible,"Return street hands and tuck away the gloves")
	check(not b.active and not b.show.visible and g.boxing==street and not street.rival and is_equal_approx(g.gas,41.),"Leave restores resources and clears the ring")
	check(g.player.transform==hero and g.traffic[0].transform==car and not g.pursuit.active and g.heat==0.,"Return to the same street without police")
	pad=true
	hz=30
	send(KEY_M,JOY_BUTTON_DPAD_UP)
	var item:=g.destination_map.destinations.get_node("FartClub") as Button
	check(item!=null and not item.disabled,"The map lists an available championship rematch")
	item.pressed.emit()
	check(not g.destination_map.visible and b.active,"Map opens straight into the bout")
	tournament()
	send(KEY_ENTER,JOY_BUTTON_A)
	sim(.02)
	send(KEY_ENTER,JOY_BUTTON_A)
	g.turn=.7
	g.move=-.65
	sim(2.2)
	g.turn=0.
	g.move=0.
	check(b.show.yaw<-.3 and g.player.position.x>=b.show.position.x-2.38,"Right stick frames the fight and ropes bound the left stick")
	check(b.show.get_child_count()==pool and g.people.size()==people,"Rematches reuse actors, effects, and crowd")
	send(KEY_ESCAPE,JOY_BUTTON_START)
	g.game_interface.retry_button.pressed.emit()
	check(not b.active and not g.paused and g.game_interface.gameplay.visible,"Pause offers an exit to Free Roam")
	pad=false
	send(KEY_ESCAPE)
	var pause_button:Button=g.game_interface.retry_button
	check(not pause_button.disabled and pause_button.get_child(1).text=="LEARN TO FIGHT","Pause advertises the on-foot tutorial")
	pause_button.pressed.emit()
	send(KEY_ENTER)
	send(KEY_X)
	sim(.1)
	send(KEY_X)
	sim(.5)
	check(b.active and b.streak==2,"A quick double tap is buffered until the arm returns")
	send(KEY_F)
	sim(2.)
	send(KEY_ENTER)
	send(KEY_ENTER)
	sim(8.)
	check(b.state==b.LOST and b.hits_taken==3,"An unguarded opponent can win the second round")
	send(KEY_ENTER)
	sim(.21)
	check(b.state==b.BOUT and b.stamina==3 and b.match_id==1,"A rematch starts at the same opponent with full health")
	send(KEY_M)
	g.heat=1.45
	b.start(g)
	check(not b.active,"Cannot escape a police chase by entering the ring")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS club")
	quit(failed)
