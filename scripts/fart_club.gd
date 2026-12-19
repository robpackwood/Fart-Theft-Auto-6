extends "res://scripts/wind_boxing.gd"

# The ring uses the street combat resolver, poses, hit frames and controls.
# The street itself stays paused in place, including traffic and pedestrians.
const Studio := preload("res://scripts/club_show.gd")
const TV := preload("res://scripts/club_score.gd")
const NAMES := ["BARRY BEANS","ANITA BREEZE","THE WIND BAG"]
const INTRO := [
	"Go on, pull my finger. Both hands. I’m a professional.",
	"I used to box at the deli. Mostly sandwiches.",
	"You’re looking at the only man to lose a weigh-in by farting."
]
const OUT := [
	"That’s my move! How did you get my pants to do it?",
	"I take it back. You’re great at the counter.",
	"Keep the belt. I need something with an elastic waist."
]
const LIFE := [6,4,8]
const PURSE := [150,250,500]
enum { BILL, BOUT, REPLAY, WON, LOST }
var active:=false
var show:Studio
var board:TV
var street:RefCounted
var saved:Dictionary
var game:Node3D
var state:=BILL
var match_id:=0
var clock:=0.
var bout_time:=0.
var visit_time:=0.
var hits_taken:=0
var paid:=0
var award_text:=""
var open_for:=0.
var announcement:=""
var trigger_down:=false
var rally:=0

func allowed(g:Node3D,pause_menu:=false)->bool:
	return not active and g.running and g.street_guide.open_road(g) and not (g.current_car or g.lunch.active or (g.paused and not pause_menu) or g.photo_mode.active or g.boxing.rival or g.boxing.tired>0. or g.jump_time>0. or g.heat>0. or g.pursuit.active or g.quiet_test_remaining>0. or not g.player.visible)

func start(g:Node3D)->void:
	if not allowed(g):return
	game=g
	g.campaign.replay_here("club")
	g.destination_map.hide()
	g.street_guide.cancel()
	g.sound.suspend()
	g.city.listen_to_fountains(g.player.position,true)
	g.city.freight_yard.listen_to_fan(g.player.position,true)
	g.city.signals.listen(g.player.position,true)
	saved={
		"body":g.player.transform,"camera":g.camera.transform,"lens":g.camera.fov,
		"hero":g.player.get_meta("cartoon_hero").position,"gas":g.gas,"cool":g.fart_cooldown,
		"shake":g.camera_shake,"jump":g.jump_height,"runner":g.runner
	}
	street=g.boxing
	street.reset()
	g.boxing=self
	g.runner=preload("res://scripts/runner.gd").new()
	g.camera_shake=0.
	g.jump_height=0.
	g.game_interface.gameplay.hide()
	if not show:
		# Reuse the comedy club's crowd synth and the tour's pre-baked
		# victory sting. Live punches allocate no voices or sound buffers.
		g.sound.street.clips[&"ringside"]=g.city.comedy_club._make_claps(26)
		g.sound.street.clips[&"groan"]=g.city.comedy_club._make_crowd_voice(false)
		show=Studio.new()
		g.add_child(show)
		show.build(g)
		board=TV.new()
		g.game_interface.add_child(board)
		board.build()
		g.game_interface.move_child(board,g.game_interface.settings_panel.get_index())
		word=board.pop
		card=board.meters
	var ui:Control=g.game_interface
	saved["index"]=ui.pause_screen.get_index()
	ui.pause_screen.reparent(ui,false)
	ui.move_child(ui.pause_screen,ui.settings_panel.get_index())
	active=true
	visit_time=0.
	hits_taken=0
	show.show()
	show.process_mode=Node.PROCESS_MODE_INHERIT
	board.show()
	trigger_down=g.axis(JOY_AXIS_TRIGGER_RIGHT)>.35
	_prepare(0)
	step(.0)

func leave()->void:
	if not active:return
	var g:=game
	g.sound.voices.cut()
	active=false
	reset()
	challenger=null
	g.boxing=street
	street.pressed_before=g.axis(JOY_AXIS_TRIGGER_RIGHT)>.26
	street=null
	board.hide()
	var ui:Control=g.game_interface
	ui.pause_screen.reparent(ui.gameplay,false)
	ui.gameplay.move_child(ui.pause_screen,saved.index)
	show.retire()
	g.player.transform=saved.body
	g.camera.transform=saved.camera
	g.camera.fov=saved.lens
	g.runner=saved.runner
	g.player.get_meta("cartoon_hero").position=saved.hero
	g.camera_shake=saved.shake
	g.jump_height=saved.jump
	g.gas=saved.gas
	g.fart_cooldown=saved.cool
	g.art.animate(g.player,0.)
	g.Attention.subject=g.player.global_position+Vector3.UP*1.578
	g.Attention.now=g.game_time
	RenderingServer.global_shader_parameter_set("gas_portrait_time",g.game_time)
	g.game_interface.gameplay.show()
	g.city.update_weather(g.camera,g.wind)
	g.update_hud()
	saved.clear()
	g.campaign.left("club")

func _prepare(id:int)->void:
	reset()
	game.sound.voices.cut()
	match_id=id
	state=BILL
	bout_time=0.
	clock=0.
	open_for=0.
	announcement=""
	paid=0
	award_text=""
	rally=0
	game.gas=100.
	game.fart_cooldown=0.
	game.runner.reset()
	game.player.position=show.position-Vector3.RIGHT*.59
	game.player.rotation=Vector3(0,-PI*.5,0)
	game.art.animate(game.player,0.)
	challenger=show.present(game,id)
	game.player.get_meta("cartoon_hero").position.y=0.
	limit=LIFE[id]
	strength=limit
	ready=1.
	left=false
	game.camera_shake=0.
	held=0.

func _fight()->void:
	state=BOUT
	game.sound.voices.announce("final_round" if match_id==2 else "go_go_go",true)
	clock=0.
	_engage(game,challenger)
	name_tag=NAMES[match_id]
	limit=LIFE[match_id]
	strength=limit
	waiting=1.55 if match_id==1 else 1.19
	ready=1.
	trigger_down=game.axis(JOY_AXIS_TRIGGER_RIGHT)>.26
	pressed_before=trigger_down

func _accept()->void:
	if state==BILL:_fight()
	elif state==WON and clock>.26:
		if match_id==2:
			hits_taken=0
			visit_time=0.
			_prepare(0)
		else:_prepare(match_id+1)
	elif state==LOST and clock>.26:
		_prepare(match_id)
		_fight()

func handle(event:InputEvent)->void:
	var key:Key=event.keycode if event is InputEventKey else KEY_NONE
	var pad:JoyButton=event.button_index if event is InputEventJoypadButton else JOY_BUTTON_INVALID
	if key==KEY_ESCAPE or pad==JOY_BUTTON_START:
		game._toggle_pause()
		return
	if game.paused:return
	if key==KEY_M or pad==JOY_BUTTON_B:
		leave()
	elif state!=BOUT:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_X] or pad==JOY_BUTTON_A:_accept()
	elif key==KEY_X:request()
	elif key==KEY_F or pad==JOY_BUTTON_RIGHT_SHOULDER:_blast()

func _blast()->void:
	if not rival or game.fart_cooldown>0.:return
	if match_id==2 and strength<=2:
		_note("His guard is up. Counter!",.61)
		return
	if match_id==1 or combo<=0. or streak<2:
		game.sound._riff(&"pip")
		_note("Counter her punch first!" if match_id==1 else "Two quick hits charge your fart.",1.)
		game.fart_cooldown=.26
		return
	if not _close(game,rival,2.85):
		_note("Step closer!",.66)
		return
	game.fart_cooldown=.55
	game.sound._riff(&"counter" if match_id==0 else &"drumroll")
	show.burst(game.player.position)
	toot(game,false)

# Keep both fighters on the canvas. The left stick controls the gap, the
# right stick follows the bout. The same range checks apply on the street.
func _close(g:Node3D,p:Node3D,radius:float)->bool:
	return p.position.distance_squared_to(g.player.position)<=radius*radius

func _advance_player(g:Node3D,motion:Vector3)->void:
	g.player.position.x=clampf(g.player.position.x+motion.x,show.position.x-2.37,challenger.position.x-.986)

func _advance_rival(_g:Node3D,motion:Vector3)->void:
	rival.position.x=clampf(rival.position.x+motion.x,game.player.position.x+.986,show.position.x+2.37)

func _note(line:String,duration:float)->void:
	announcement=line
	open_for=duration

func _show(_g:Node3D)->void:
	pass # The ringside meters are drawn by the broadcast.

func _answer(g:Node3D)->void:
	var old:=stamina
	super(g)
	if old>stamina:
		hits_taken+=1
		open_for=0.
		rally=0
		show.react(.42)
		if not rival:
			g.sound.street.cue(&"groan",-9.,.82)
			state=REPLAY
			clock=0.
	elif counter>0.:
		# Practice gives players a longer release-to-swing window.
		counter=1.12 if match_id==1 else maxf(.71,counter)
		open_for=0.
		rally+=1
		g.sound.street.cue(&"ringside",-21.,1.45)

func _contact(g:Node3D,gas:=false)->void:
	if match_id==2 and strength>2 and rally==0:
		# Leave the last two pips behind a guard unless you have
		# already blocked an incoming punch during this exchange.
		if gas:strength=maxi(strength,6)
		elif strength<4 and streak>=2:strength=4
	if not gas:
		if match_id==1 and counter<=0. or match_id==2 and strength<=2 and counter<=0.:
			_pop(g,rival.position,"BLOCK",Press.PAPER)
			_note("Guard, then counter!",.6)
			g.sound.street.cue(&"slap",-15.,1.66)
			return
		if match_id==0 and streak>=2:
			_pop(g,rival.position,"GAS!",Press.ACID)
			return
	# On the final round the champ covers up after the first two hits.
	# Break the guard with a counter. Gas is always good for a finish.
	if match_id==0 and streak==0:strength=limit
	open_for=0.
	var was_counter:=counter>0.
	super(g,gas)
	show.react(.96 if gas else .77 if was_counter else .42)
	if not rival:return
	if match_id==0:
		combo=1.98
		waiting=1.2
	elif match_id==1:
		streak=0
		combo=0.
		waiting=1.77
	elif gas:
		waiting=1.52
		combo=0.
		streak=0
	elif strength<=2:waiting=maxf(waiting,.47)

func _winner(g:Node3D,gas:bool)->void:
	super(g,gas)
	state=REPLAY
	clock=0.
	if match_id==0:g.campaign.finish("club")
	g.sound.voices.announce("congratulations" if match_id==2 else "you_win",true)
	if match_id==2:g.wedding.tour.audio.pop()
	else:g.sound.street.cue(&"ringside",-10.,1.+match_id*.19)
	var cash:int=g.wallet.balance
	g.wallet.award("Fart Club",PURSE[match_id],"club-round-%d"%match_id)
	if match_id==2 and hits_taken==0:
		g.wallet.award("Untouchable",300,"club-perfect")
	paid=g.wallet.balance-cash
	award_text="+$%d"%paid if paid>0 else "EXHIBITION"
	if match_id==2:
		if g.wallet.completed.has("club-round-2"):award_text+="     /     WIND CHAMP STICKER"
		if hits_taken==0:award_text+="     /     FLAWLESS"
	if not g.wallet.error.is_empty():award_text=g.wallet.error

func _beat(dt:float)->void:
	bout_time+=dt
	visit_time+=dt
	var mobility:=guard_input(game,dt)
	var shift:float=clampf(float(game.pressed(KEY_D))-float(game.pressed(KEY_A))+game.axis(JOY_AXIS_LEFT_X),-1.,1.)
	var at:Vector3=game.player.position
	var motion:Vector3=game.runner.travel(Vector2(shift*.54*mobility,0.),false,false,1.,dt,0.)
	_advance_player(game,motion)
	game.runner.resolve(motion,game.player.position-at,0.,dt)
	game.art.animate(game.player,game.runner.speed/game.runner.RUN)
	game.player.get_meta("cartoon_hero").position.y=0.
	if game.runner.contact:game.footstep_audio.contact(1,game.runner.speed,game.runner.left,0.)
	if game.fart_cooldown<.24:game.player.rotation.y=lerp_angle(game.player.rotation.y,-PI*.5,1.-exp(-19.*dt))
	if match_id==0:
		waiting=1.19
		if combo<=dt:
			strength=limit
			if streak>0:_note("Again! Two quick taps, then fart.",.82)
	tick(game,dt)

func _replay(dt:float)->void:
	# A brief speed ramp keeps the motion visible after the final hit.
	var t:=maxf(0.,1.-clock/1.27)
	if strength<=0:
		challenger.position.x=minf(show.position.x+2.37,challenger.position.x+dt*t*.61)
		var body:Node3D=challenger.get_meta("actor_model")
		body.rotation.z=-.079*sin(PI*t)
	else:
		_advance_player(game,-Vector3.RIGHT*dt*t*.46)
	ready=move_toward(ready,0.,dt*1.35)
	glove=move_toward(glove,0.,dt*2.49)
	hurt=move_toward(hurt,0.,dt*.8)
	if clock>1.27:
		state=WON if strength<=0 else LOST
		clock=0.
		game.runner.reset()
		game.art.animate(game.player,0.)
		game.player.get_meta("cartoon_hero").position.y=0.

func step(delta:float)->void:
	var dt:=minf(.1,delta)
	clock+=dt
	open_for=maxf(0.,open_for-dt)
	game.fart_cooldown=maxf(0.,game.fart_cooldown-dt*(.61 if state==REPLAY else 1.))
	game.camera_shake=move_toward(game.camera_shake,0.,dt*.39)
	match state:
		BOUT:_beat(dt)
		REPLAY:_replay(dt)
		_:
			var down:bool=game.axis(JOY_AXIS_TRIGGER_RIGHT)>(.26 if trigger_down else .55)
			if down and not trigger_down:_accept()
			trigger_down=down
	show.frame(game,self,dt)
	if linger>0.:
		frame_bout(game,dt)
		word.position.y=maxf(word.position.y,76.)
		word.position.x=clampf(word.position.x,0.,1000.)
	board.refresh(game,self)
	game.city.update_weather(game.camera,game.wind)
