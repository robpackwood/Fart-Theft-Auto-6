extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Log:=preload("res://scripts/story_log.gd")
const Book:=preload("res://scripts/episodes.gd")
const Take:=preload("res://scripts/single_chart.gd")
const Mix:=preload("res://scripts/single_audio.gd")
var g:Node3D
var c:Node
var f:Node3D
var b:Log
var failures:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,desc:String)->void:
	if ok:print("OK ",desc)
	else:
		failures+=1
		push_error("FAIL "+desc+"   "+str(f.phase)+"   "+str(f.take.beat)+"    "+str(b.issue))

func input(code:int,pad:=false)->void:
	for on in [true,false]:
		var e:InputEvent
		if pad:
			e=InputEventJoypadButton.new()
			e.device=1
			e.button_index=code
		else:
			e=InputEventKey.new()
			e.keycode=code
		e.pressed=on
		root.push_input(e,true)

func click(x:float,y:float)->void:
	for on in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=Vector2(x,y)
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=on
		root.push_input(e,true)

func play(phrase:String,pad:bool)->void:
	var t:Take=f.take
	for k in 128:
		for i in 8:g._process(.06)
		var beat:=k+1
		if beat==15:
			input(JOY_BUTTON_BACK,true)
			var clock:float=t.beat
			g._process(.56)
			check(c.phone.visible and f.mix.frozen and t.beat==clock,"Phone freezes the take")
			input(JOY_BUTTON_BACK,true)
			check(not f.mix.frozen and not g.game_interface.visible,"Resume studio after phone")
		if beat==47:
			input(KEY_ESCAPE)
			var clock:float=t.beat
			g._process(1.5)
			check(g.paused and f.mix.frozen and t.beat==clock,"Pause stops the music and chart together")
			input(KEY_ESCAPE)
		if beat>=Take.BREAK and beat<Take.ANSWER:
			var m:=Take.LANES.find(phrase[beat-Take.BREAK])
			if m>=0:input(f.PAD[m] if pad else f.KEYBOARD[m],pad)
		elif t.cursor<t.notes.size() and t.notes[t.cursor].x==beat:
			var lane:=int(t.notes[t.cursor].y)
			input(f.PAD[lane] if pad else f.KEYBOARD[lane],pad)
	g._process(.01)
	check(t.hits==48 and t.perfect==48 and f.phase==f.REVIEW,"A whole take by "+("pad" if pad else "keyboard"))
	check(not g.radio.enabled and not g.pursuit.active and g.gas>=99.,"Pad actions stay inside the booth")
	var disk:=Log.new()
	disk.read()
	check(not disk.locked and disk.pressing.get("phrase","")==phrase and disk.steps.get("signal",0)==1,"Saved the custom performance before the decision")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	c=g.campaign
	b=c.logbook
	f=c.finale
	b.start()
	for k in Book.ORDER:
		if k=="signal":continue
		b.begin(k)
		b.complete(k)
	c.play()
	var money:int=g.wallet.balance
	var rain:bool=g.city.wet
	var night:bool=g.city.night
	var gold:bool=g.city.golden_hour
	c.join("signal")
	check(f.active and f.room.visible and f.phase==f.BOOTH and g.mission==15 and not g.game_interface.visible,"Enter the studio on the station block")
	click(996,623)
	click(535,493)
	click(639,493)
	click(746,493)
	check(f.phase==f.CHECK and f.tester==3 and f.mix.last_hit==2,"Soundcheck and three mouse pads")
	input(KEY_ENTER)
	for i in 515:g._process(.12)
	check(f.phase==f.REVIEW and b.failed.get("signal",0)==1 and b.pressing.is_empty() and b.active=="signal","Silent take can be retried, cannot unlock the ending")
	input(JOY_BUTTON_Y,true)
	input(JOY_BUTTON_Y,true)
	check(f.phase==f.CHECK and f.easier,"Practice lets you choose Easy beat")
	input(JOY_BUTTON_Y,true)
	input(JOY_BUTTON_RIGHT_SHOULDER,true)
	play("BBFH--HB",true)
	input(KEY_R)
	g._process(.01)
	check(f.mix.playing and f.mix.last_hit==2,"Listen to the saved solo")
	input(KEY_TAB)
	input(KEY_ENTER)
	input(KEY_RIGHT)
	input(KEY_ENTER)
	check(not f.active and not f.mix.playing and b.active=="" and g.game_interface.visible and g.player.visible and g.mission==10,"Hold from the phone returns to the street")
	c.join("signal")
	check(f.phase==f.REVIEW and f.pressing.get("phrase","")=="BBFH--HB","Resume the saved review")
	input(KEY_ENTER)
	input(KEY_RIGHT)
	input(KEY_ENTER)
	check(f.phase==f.PRESS and b.record.is_empty(),"Review a decision before release")
	input(KEY_R)
	input(KEY_LEFT)
	input(KEY_ENTER)
	g._process(.4)
	input(KEY_ENTER)
	check(f.phase==f.CODA and b.done.get("signal",0)==1 and b.choices.get("signal",0)==1 and "end1" in b.messages and not c.available(),"The free release changes the ending")
	check(f.voice=="LEN" and f.angle==2 and f.prev_intro==0,"Publish starts with Len even after the studio take has reached beat 128")
	var marks:=[0,0]
	var previous:Vector3
	var opening:Vector3
	var continuous:=true
	var placed:=true
	var lifted:=false
	var plume:=false
	for i in 200:
		g._process(.12)
		if f.phase!=f.CODA or f.angle<6:continue
		var index:int=f.angle-6
		var eye:Vector3=g.camera.position
		if marks[index]==0:opening=eye
		else:
			continuous=continuous and eye.distance_to(previous)<.29 and eye.distance_to(opening)>previous.distance_to(opening)
		marks[index]+=1
		previous=eye
		var at:Vector3
		if index==0:
			placed=placed and f.inserts.stage.visible and not f.inserts.party.visible
			at=f.inserts.stage.global_position+Vector3.UP*1.56
		else:
			placed=placed and not f.inserts.stage.visible and f.inserts.party.visible
			at=f.inserts.couple.global_position+Vector3.UP*.22
			lifted=lifted or f.inserts.couple.position.y>1.1
			plume=plume or (f.inserts.puff.visible and f.inserts.puff.position.y>1.25)
		var frame:Vector2=g.camera.unproject_position(at)/Vector2(root.get_visible_rect().size)
		placed=placed and not g.camera.is_position_behind(at) and Rect2(.12,.08,.76,.73).has_point(frame)
	check(continuous and marks==[44,48],"Complete 11 and 12 beat dolly shots never snap back to the start")
	check(placed and lifted and plume,"Rooftop and waltz stay inside the letterbox through the lift")
	check(f.cameos[1][0]=="BARRY" and f.cameos[2][0]=="JULES","Prime time gets the rooftop and wedding shout-outs")
	check(f.rating==87 and f.feature[0]=="Rush Hour" and b.edition=={"rated":19,"clean":13},"The live finish prints the listeners’ front page with its actual score")
	check(f.phase==f.END and not f.mix.playing and g.city.night,"Radio premiere reaches the credits")
	input(KEY_R)
	check(f.phase==f.CODA and f.voice=="LEN" and f.mix.clock==Mix.CUT and not g.city.night,"Encore restarts on the first line at sunset")
	for i in 48:g._process(.12)
	var at_cut:Transform3D=g.camera.global_transform
	input(KEY_ESCAPE)
	g._process(.5)
	check(g.paused and g.camera.global_transform==at_cut and f.inserts.stage.visible and not f.inserts.barry.can_process(),"Pause holds Barry's shot and skeleton")
	input(KEY_ESCAPE)
	check(f.inserts.barry.can_process(),"Resume the ring cast with the recording")
	input(KEY_ENTER)
	check(f.phase==f.END and not f.inserts.visible and g.city.night,"Skipping restores night without a second payment")
	var track:RefCounted=g.metro.tracks[1]
	var rail:Transform3D=track.car.transform
	var entry:Transform3D=track.doors[0].transform
	var stop:float=track.at
	var blimp:Node3D=g.city.get_node("DraftAirship")
	var flight:Transform3D=blimp.transform
	f.cameos[1]=["FLO","A record for Gas City."]
	f.cameos[2]=["DOT","What a hit."]
	g._process(.4)
	input(KEY_R)
	for i in 64:g._process(.12)
	check(f.inserts.skyline and not f.inserts.stage.visible and not f.inserts.party.visible and track.at==stop
			and not rail.is_equal_approx(track.car.transform) and not flight.is_equal_approx(blimp.transform),"Flo follows the train and blimp without advancing the timetable")
	for i in 36:g._process(.12)
	check(f.voice=="DOT" and c.bonus.power>.0 and track.at==stop and rail.is_equal_approx(track.car.transform)
			and entry.is_equal_approx(track.doors[0].transform) and flight.is_equal_approx(blimp.transform),"Restore the train, doors and blimp on the cut to the record installation")
	input(KEY_ENTER)
	g._process(.4)
	input(KEY_ENTER)
	g._process(.01)
	check(f.inserts.lens.is_empty() and not f.inserts.visible,"Release the editorial lens and both sets on return")
	check(not f.active and not f.visible and g.game_interface.visible and not f.hud.visible and g.mission==10 and g.player.visible,"Free roam after credits")
	check(g.city.wet==rain and g.city.golden_hour==gold and g.city.night==night and g.city.clear_at(g.player.position,.42),"Weather and street pose restored")
	check(g.wallet.balance==money+1200,"First session pays once")
	var disk:=Log.new()
	disk.read()
	check(disk.record.get("phrase","")=="BBFH--HB" and disk.pressing.is_empty() and not disk.locked,"Published recording on disk")
	c.open_phone("signal",true)
	input(KEY_ENTER)
	input(KEY_ENTER)
	check(c.phone.recording.playing and c.phone.recording.clock==0.,"Inbox offers the full master")
	for i in 65:c.phone._process(.06)
	check(c.phone.recording.last_hit==0,"Full play includes the opening fart")
	input(KEY_TAB)
	check(not c.phone.recording.playing,"Leaving inbox ends playback")
	g.current_car=g.cars[0]
	g.radio.toggle(g)
	check(g.radio.enabled and g.radio.master.playing and g.radio.current_title()=="Free as the Wind","Radio plays the released single")
	g.radio.mix_songs(g,true,.3)
	check(g.radio.master.clock>80.,"Radio edit starts in the last verse")
	g.radio.toggle(g)
	check(not g.radio.master.playing,"Changing station stops the single")
	g.current_car=null
	c.join("signal")
	input(KEY_ENTER)
	input(KEY_ENTER)
	play("FHFBFFHH",false)
	check(b.record.get("phrase","")=="BBFH--HB","Unreleased replay preserves previous single")
	input(JOY_BUTTON_A,true)
	input(JOY_BUTTON_DPAD_RIGHT,true)
	input(JOY_BUTTON_A,true)
	g._process(.4)
	input(JOY_BUTTON_A,true)
	g._process(.5)
	input(JOY_BUTTON_A,true)
	g._process(.4)
	input(JOY_BUTTON_A,true)
	check(b.done.get("signal",0)==2 and b.choices.get("signal",0)==2 and "end2" in b.messages and b.record.get("phrase","")=="FHFBFFHH","Replay and publish the gold ending using the controller")
	check(b.headline()=="THE SECOND WIND" and f.feature[0]=="The Second Wind","The sales contract changes the ending at the same performance")
	check(c.bonus.version==2 and c.bonus.machine.size()==3,"The Dutch Oven has the new extractors")
	var stickers:Array=g.bumper_stickers.unlocked(g)
	check(stickers.has(g.bumper_stickers.WIND_STICKER) and stickers.has(g.bumper_stickers.GOLD_STICKER),"Earn both record decals")
	g._street_action(reward)
	check(not f.active and g.wallet.balance==money+1200 and b.issue.is_empty(),"No repeated payment or broken save")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.36).timeout
	if failures==0:print("PASS finale")
	quit(failures)

func reward()->void:
	var car:Node3D=g.cars[0]
	car.position=g.city.DutchOven.CURB
	g.current_car=car
	g.gas=34.
	g.honk()
	check(g.gas==100. and c.bonus.power==1.,"Honk for a free refill after the ending")
	for id in [36,37]:
		g.bumper_stickers.apply(g.city,car,id)
		check(car.has_node("BumperSticker"),"Attach decal "+str(id))
