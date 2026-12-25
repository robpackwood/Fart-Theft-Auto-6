extends Node

const Book:=preload("res://scripts/episodes.gd")
const Change:=preload("res://scripts/story_change.gd")
const Logbook:=preload("res://scripts/story_log.gd")
var logbook:=Logbook.new()
var g:Node3D
var live:=false

func prepare(host:Node3D)->void:
	g=host
	logbook.read()

func start_as(id:int)->void:
	if g.running or g.leaving_run or logbook.started or id not in [1,2]:return
	logbook.avatar=id
	g.stores.wardrobe.cast_lead(id)
	if id==2:
		g.wallet.equip("shades",1,0,"Aviators")
	elif g.wallet.get_item("shades")!=0:
		g.wallet.equip("shades",0,0,"No glasses")
	g.wallet.equip("shirt",0,0,"Signature tee")
	g.wallet.equip("hat",0,0,"No hat")
	play()

func play()->void:
	if g.running or g.leaving_run:return
	live=true
	bonus.install(g)
	var first:=not logbook.started
	logbook.start()
	if first and g.wedding.tour.checkpoint>0:
		logbook.steps["buns"]=g.wedding.tour.checkpoint
		logbook.store()
	_import_checkpoint("wedding")
	_import_checkpoint("tax")
	if logbook.active=="buns":g._start_tour()
	else:
		g._start_run(true)
		if not logbook.active.is_empty():_arrive(logbook.active)
		else:
			resume_streets()
			if first:open_phone()
	if not logbook.issue.is_empty():g.message(logbook.issue,5.)

func checkpoint(id:String,step:int)->void:
	if live:logbook.checkpoint(id,step)

func _objective_met(id:String,time_ms:int)->bool:
	match id:
		"dash":return g.dash.hits==7
		"club":return g.club.hits_taken==0
		"coast":return time_ms>0 and time_ms<=g.coast_clock.RIBBON[1]
		"fondue","deli","chili":return g.lunch.perfect
	return false

func finish(id:String,time_ms:=0,choice:=0)->void:
	if not live or logbook.active!=id:return
	var prior_mail:=logbook.messages.size()
	var first:=logbook.complete(id,time_ms,choice,_objective_met(id,time_ms))
	if logbook.active!="":return
	pending_return=true
	if logbook.messages.size()>prior_mail:mail_id=logbook.messages[-1]
	var job:Dictionary=Book.INFO[id]
	# The legacy events pay at their own checkpoints. Guarantee an income
	# from replays even after every first-time purse has been collected.
	if first and job.has("pay"):
		g.wallet.award(job.name,job.pay,"story-"+id,true)
	elif id=="signal":return
	elif id not in Book.JOBS:
		g.wallet.award("Encore" if not first else "Show bonus",85 if not first else 125,"",true)
	elif g.wallet.packets<g.wallet.POCKET_LIMIT:
		g.wallet.order(0,1,"")

var music:=preload("res://scripts/record_shelf.gd").new()
var bonus:=preload("res://scripts/signing_bonus.gd").new()
var odd_jobs:=preload("res://scripts/odd_jobs.gd").new()
var tank:=preload("res://scripts/septic_tank.gd").new()
var finale:=preload("res://scripts/live_finale.gd").new()
var alibi:=preload("res://scripts/alibi.gd").new()
var shifts:=preload("res://scripts/local_shift.gd").new()
var race:=preload("res://scripts/street_race.gd").new()
var copies:=preload("res://scripts/carbon_copies.gd").new()
var alert:=preload("res://scripts/story_hud.gd").new()
var mail_id:=""
var phone:=preload("res://scripts/story_phone.gd").new()
var layer:=CanvasLayer.new()
var was_visible:=true
var had_focus:Control
var pending_return:=false
var changing:=false
var gps:=""
var nearby:=false
var last_position:=Vector3.INF

func build()->void:
	layer.layer=45
	layer.name="Airwaves"
	add_child(layer)
	add_child(bonus)
	add_child(odd_jobs)
	odd_jobs.setup(g,layer)
	add_child(tank)
	tank.setup(g,layer)
	add_child(finale)
	finale.setup(g,layer)
	layer.add_child(phone)
	phone.build(self)
	layer.add_child(music)
	music.setup(g)
	alert.build(self)
	add_child(copies)
	copies.setup(g,layer)
	add_child(race)
	race.setup(g)
	add_child(shifts)
	shifts.setup(g)
	add_child(alibi)
	alibi.g=g

func frozen()->bool:
	return live and (phone.visible or copies.lens.visible)

func frame(delta:float)->void:
	if copies.lens.visible:copies.lens.step(delta)

func chat(lines:Array)->void:
	g.sound.voices.dialogue.stop()
	var w:Node=g.wedding
	w.calls.clear()
	w.call_left=0.
	w.ui.clear_call()
	for line:Array in lines:
		var index:int=w.tour.NAMES.find(line[0])
		if index>=0:w.calls.append([index,line[1],false,true])

func input(event:InputEvent)->bool:
	if music.visible and music.is_inside_tree():
		music.handle(event)
		return true
	if not live or not g.running or g.leaving_run or g.metro.ride.active or g.midway.trip.active:return false
	if copies.lens.visible:
		copies.lens.handle(event)
		return true
	if phone.visible:
		phone.handle(event)
		return true
	var key:bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB and not event.alt_pressed and not event.meta_pressed and not event.ctrl_pressed
	var back:bool=event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK
	if odd_jobs.active and not g.paused:
		if (back or key) and available():open_phone()
		else:odd_jobs.handle(event)
		return true
	if tank.active and not g.paused:
		if (back or key) and available():open_phone()
		else:tank.handle(event)
		return true
	if finale.active and not g.paused:
		if (back or key) and available():open_phone()
		else:finale.handle(event)
		return true
	if nearby and gps!="" and not g.paused and available():
		var accept:bool=(event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER]) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_RIGHT_STICK)
		if accept:
			join(gps)
			return true
	if copies.active and copies.can_frame() and not g.paused and available():
		if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_P) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_DPAD_DOWN):
			copies.start_photo()
			return true
	if not key and not back:return race.input(event) if race.active else false
	return open_phone()

func available()->bool:
	if not live or not g.running or g.leaving_run or g.immersion.active or g.metro.ride.active or g.midway.trip.active:return false
	if g.photo_mode.active or g.destination_map.visible or g.wedding.ui.completed or g.stores.inside:return false
	if g.game_interface.shop.visible or g.game_interface.settings_panel.visible or g.game_interface.choice_overlay.visible:return false
	if odd_jobs.active and odd_jobs.finished:return false
	if finale.active and finale.phase>=finale.CODA:return false
	if race.active and race.phase==race.RESULT:return false
	if g.backlot.job.finishing:return false
	if g.tax.on_mic or g.wedding.ending!="" or (g.dash.active and g.dash.finished):return false
	if g.lunch.serving or g.coast_clock.open() or (g.lunch.board and g.lunch.board.visible):return false
	return true

func open_phone(job:="",inbox:=false)->bool:
	if not available():return false
	if phone.visible:return true
	if is_instance_valid(g.roadshow) and g.roadshow.live:g.roadshow.finish()
	if g.paused:g._toggle_pause()
	if bonus.version:bonus.halt()
	if odd_jobs.active:odd_jobs.pause(true)
	if tank.active:tank.pause(true)
	if finale.active:finale.mix.freeze(true)
	g.sound.suspend()
	g.sound.rain(g.city.wet,g.current_car!=null and not g.windows_open,true)
	g.city.listen_to_fountains(g.player.position,true)
	g.city.freight_yard.listen_to_fan(g.player.position,true)
	g.city.signals.listen(g.player.position,true)
	g.radio.update(g,0.,g.current_car!=null,true)
	g.pursuit.pause(true)
	g.nitrous.surge.stream_paused=true
	if g.club.active:g.club.show.process_mode=Node.PROCESS_MODE_DISABLED
	if g.lunch.shift and g.lunch.shift.visible:
		for player:AudioStreamPlayer in g.lunch.shift.foley:player.stream_paused=true
	had_focus=get_viewport().gui_get_focus_owner()
	was_visible=g.game_interface.visible
	g.game_interface.hide()
	alert.read()
	phone.show_phone(job,inbox)
	return true

func close_phone()->void:
	if not phone.visible:return
	phone.hide()
	if odd_jobs.active:odd_jobs.pause(false)
	if tank.active:tank.pause(false)
	g.sound.voices.mail.stop()
	if finale.active:finale.mix.freeze(false)
	g.game_interface.visible=was_visible
	if is_instance_valid(had_focus) and had_focus.is_visible_in_tree():had_focus.grab_focus()
	had_focus=null
	if g.club.active:g.club.show.process_mode=Node.PROCESS_MODE_INHERIT
	if g.lunch.shift and g.lunch.shift.visible:
		for player:AudioStreamPlayer in g.lunch.shift.foley:player.stream_paused=g.lunch.shift.stopped


func _import_checkpoint(id:String)->void:
	if logbook.done.has(id) or logbook.steps.has(id):return
	var old:=ConfigFile.new()
	var wedding:=id=="wedding"
	var path:String=g.wedding.SAVE if wedding else g.tax.SAVE
	if old.load(path)!=OK:return
	var step:Variant=old.get_value("story","step",0) if wedding else old.get_value("broadcast","stage",0)
	if step is int and step>0 and step<Book.INFO[id].steps.size():
		logbook.steps[id]=step
		logbook.store()

func hold()->void:
	var id:=logbook.active
	if id=="":return
	close_phone()
	logbook.suspend()
	_clear_pin()
	changing=true
	chat([])
	g._street_action(Change.release.bind(g,id))
	changing=false
	pending_return=false
	# Keep the checkpoint in the phone, but allow a new street destination.
	logbook.track("")
	g.message("ON HOLD   /   "+Book.title(id)+"\n"+phone_key()+"   Resume from your phone",3.)

func phone_key()->String:
	return "[Back]" if g.using_pad else "[Tab]"

func left(id:String)->void:
	if not live or changing:return
	if id==logbook.active:
		logbook.suspend()
		track("")
		g.message("ON HOLD   /   "+Book.title(id)+"     "+phone_key()+"   Phone",2.6)
	elif pending_return:resume_streets()

func replay_here(id:String)->void:
	# Walk-up starts use the same eligibility check as the phone.
	if not live or logbook.active!="" or not Book.unlocked(id,logbook.done):return
	if logbook.begin(id):
		pending_return=false
		_clear_pin()

func switch_job(id:String,pin_only:bool)->void:
	if not live or changing or not phone.visible or not phone.switching:return
	if not logbook.active or id==logbook.active or not Book.unlocked(id,logbook.done):return
	hold()
	if pin_only:track(id)
	else:join(id)

func join(id:String)->void:
	if changing or not live or not Book.unlocked(id,logbook.done) or logbook.active!="":return
	var block:=Change.blocking(g)
	if block!="":
		close_phone()
		g.message(block,2.8)
		return
	if not logbook.begin(id):return
	close_phone()
	_arrive(id)

func _arrive(id:String)->void:
	pending_return=false
	if bonus.version:bonus.halt()
	changing=true
	_clear_pin()
	chat([])
	g._street_action(Change.arrive.bind(g,id,logbook.step_for(id)))
	changing=false

func resume_streets()->void:
	if not live:return
	pending_return=false
	if logbook.active.is_empty():
		_pin(logbook.tracked)
		if mail_id!="":
			alert.incoming(mail_id)
			mail_id=""
		g.update_hud()

func _location(id:String)->Vector3:
	if odd_jobs.handles(id):return odd_jobs.address(id)
	if id in Book.INDOOR:return shifts.address(id)
	if id=="stunt":return g.backlot.GATE
	if id=="riot":return g.midway.MOUTH
	if id=="alibi":return g.depot.bays[0].step
	if id=="brown":return g.metro.ride.job.address()
	match id:
		"buns","wedding","classic","dash":return g.START
		"club","shift","chili","deli","fondue":return Change.Oven.DOOR+Vector3.BACK
		"coast":
			var start:Vector2=g.city.island.shore(0.048,37.35)
			return Vector3(start.x,0.,start.y)
		"tank":return tank.FERRY
		"tax":return g.tax.START
		"copies":return copies.STOPS[1 if logbook.step_for("copies")>=2 else 0]
		"express","dock","final":return race.Line.street(race.Routes.course(id)[0])
		"signal":return g.wedding.tour.FINAL
	return Vector3.INF

func _clear_pin()->void:
	var map:Control=g.destination_map
	if gps=="copies" and not copies.active:copies.place(false)
	if gps!="" and map.destination_name==Book.title(gps):
		map._set_pin("",Vector3.INF)
		g.wedding.ui.pointer.hide()
	gps=""
	nearby=false
	last_position=Vector3.INF

func _pin(id:String)->void:
	_clear_pin()
	if not Book.unlocked(id,logbook.done):return
	last_position=_location(id)
	if not last_position.is_finite():return
	gps=id
	if id=="copies":copies.place(true)
	g.destination_map._set_pin(Book.title(id),last_position)

func track(id:String)->void:
	if not live or not logbook.track(id):return
	close_phone()
	_pin(id)
	g.update_hud()

func tick(dt:float)->void:
	bonus.tick(dt)
	alert.tick(dt)
	if g.midway.fight.active:g.midway.fight.step(dt)
	if g.backlot.job.active:g.backlot.job.step(dt)
	if alibi.active or alibi.walking>0.:alibi.step(dt)
	if copies.active:copies.step(dt)
	if race.active:race.tick(dt)
	if logbook.active=="classic" and g.mission in range(10):checkpoint("classic",g.mission)
	if pending_return and not race.active and available() and not g.coastal_drive and not g.club.active and not g.dash.active and not g.lunch.active and not g.tax.active and not (g.lunch.shift and g.lunch.shift.visible):
		resume_streets()
	if gps!="":
		if g.destination_map.destination_name!=Book.title(gps):
			g.wedding.ui.pointer.hide()
			_clear_pin()
			if logbook.active=="":logbook.track("")
		else:
			var planar:Vector3=g.player.position-last_position
			nearby=planar.x*planar.x+planar.z*planar.z<9.*9.
