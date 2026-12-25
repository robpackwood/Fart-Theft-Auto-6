extends Node3D

# Local +Z faces out to sea, so screen right is +X on the weather camera.
const HUD:=preload("res://scripts/assignment_hud.gd")
const T:=HUD.T
const MARK:=-.52
const CUE:=3.82 # "wind" begins 3.86 seconds into forecast_advisory.ogg.
enum { WALK, REPORT, LIVE, CUT, GUST }
var host:Node
var g:Node3D
var hero:Node3D
var sock:Node3D
const Deck:=preload("res://assets/detail/WeatherPier.res")
const Microphone:=preload("res://assets/detail/FieldMic.res")
const Cloth:=preload("res://assets/detail/SeaBreeze.res")
const Rotor:=preload("res://assets/detail/Anemometer.res")
var finish:=ShaderMaterial.new()
var mic:MeshInstance3D
var cups:MeshInstance3D
var spin:=.0
var rpm:=.0
var key_light:=OmniLight3D.new()
var plume:Node3D
var phase:=WALK
var elapsed:=.0
var time:=.0
var x:=.0
var heading:=.0
var late:=false
var delay:=.0
var takes:=0
const DESK_TIME:=4.92
const GUST_TIME:=5.85
const TRIPOD:=Vector3(2.399,0.,1.635)
var rig:MeshInstance3D
var shot_id:=&""
var smile:=.0
var lens_defaults:Dictionary={}

func cue_window()->float:
	return lerpf(1.15,2.,g.preparation())

func _mount(label:String,source:ArrayMesh,p:Vector3)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.name=label
	item.mesh=source
	item.material_override=finish
	item.position=p
	add_child(item)
	return item

func setup(manager:Node)->void:
	host=manager
	g=host.g
	position=Vector3(224.,1.25,-666.)
	rotation.y=PI
	finish.shader=preload("res://scripts/weather_unit.gdshader")
	const Library:=preload("res://scripts/surface_library.gd")
	Library.cloth(finish)
	Library.timber(finish)
	finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))
	finish.set_shader_parameter("steel",preload("res://assets/materials/pressed.res"))
	_mount("Pier",Deck,Vector3.ZERO)
	sock=_mount("Ripstop",Cloth,Vector3(.69,1.771,-.32))
	cups=_mount("Anemometer",Rotor,Vector3(.69,2.178,-.32))
	mic=_mount("ChannelSix",Microphone,Vector3(-.114,.062,.32))
	rig=_mount("FieldCamera",preload("res://assets/detail/NewsCamera.res"),TRIPOD)
	rig.rotation.y=atan2(TRIPOD.x-MARK,TRIPOD.z)
	# The news crew lights the subject even when the city is dark.
	add_child(key_light)
	key_light.position=Vector3(-1.08,2.74,1.92)
	key_light.light_color=Color("fff0d8")
	key_light.omni_range=5.3

func enter(stage:int)->void:
	hero=host.hero
	smile=hero.face.finish.get_shader_parameter("smile")
	for setting:StringName in [&"focus_distance",&"aperture",&"rush"]:
		lens_defaults[setting]=g.view_lens.get_shader_parameter(setting)
	g.view_lens.set_shader_parameter("rush",.0)
	g.camera.near=.065
	g.camera.far=maxf(1700.,g.camera.far)
	g.camera.fov=28.
	key_light.light_energy=3.1 if g.city.night else .48
	reset(stage)

func reset(stage:int)->void:
	_clear_gust()
	g.runner.reset()
	hero.fabric.reset()
	hero.transform=Transform3D.IDENTITY
	hero.speed=.0
	takes=0
	_release_pose()
	shot_id=&""
	time=.0
	mic.rotation.z=.0
	spin=.0
	rpm=39.
	g.fart_cooldown=.0
	if stage==0:
		x=-3.54
		heading=-PI*.5
		_phase(WALK)
	else:
		x=MARK
		heading=PI
		_take()

func leave()->void:
	for setting in lens_defaults:g.view_lens.set_shader_parameter(setting,lens_defaults[setting])
	lens_defaults.clear()
	_release_pose()
	_clear_gust()

func _release_pose()->void:
	hero._unfocus()
	hero.face.pose_alarm=.0
	hero.face.update_expression()
	hero.face.finish.set_shader_parameter("smile",smile)

func _clear_gust()->void:
	if plume:
		g.clear_clouds()
		plume=null

func pause(_yes:bool)->void:
	# OddJobs owns both the voice and effects channels.
	pass

func _phase(next:int)->void:
	phase=next
	elapsed=.0
	host.deck.foreground=phase!=WALK

func _take()->void:
	takes+=1
	_phase(REPORT)
	# Retakes cut straight to the weather desk.
	if takes==1:
		host.say("forecast_desk","GAS CITY 6","You’re watching Gas City Six. Let’s go live to North Pier.",4.88,true)
	else:_advisory()

func _advisory()->void:
	host.say("forecast_advisory","WEATHER","The Weather Service has just issued a slight…",5.25,true)
	elapsed=.0

func _miss(too_late:bool)->void:
	late=too_late
	host.voice.stop()
	_phase(CUT)

func _at_desk()->bool:
	return phase==REPORT and host.playing_voice=="forecast_desk"

func _end_tag()->bool:
	return phase==GUST and elapsed>=1.55 and elapsed<GUST_TIME

func action(k:int,b:int)->void:
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or b==JOY_BUTTON_A:
		# Charge the omitted screen time so skipping earns no leaderboard advantage.
		# Neither input can advance through the forecast or fire the timed action.
		if _at_desk():
			host.passed+=maxf(.0,DESK_TIME-elapsed)
			_advisory()
			_frame(.0)
		elif _end_tag():
			host.passed+=GUST_TIME-elapsed
			host.voice.stop()
			_clear_gust()
			elapsed=GUST_TIME
			_finish()
			_frame(.0)
		return
	if k!=KEY_F and b not in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_B]:return
	if phase==WALK:
		host.deck.notice("Get in front of the camera first",T.SUN)
		return
	if phase not in [REPORT,LIVE]:return
	var on_time:=phase==LIVE
	host.effect(g.sound.raspberries.clips[&"plumbing"],-4.,.83 if on_time else 1.27)
	plume=g.acquire_cloud()
	plume.visual_only=true
	plume.strength=1.15 if on_time else .48
	plume.release_velocity=global_basis.x*(2.5 if on_time else 1.1)
	plume.position=to_global(Vector3(MARK+.28,.31,.03))
	plume.drift(.0,Vector3.ZERO,g.city,g.camera,1.,true)
	if not on_time:
		_miss(false)
		return
	delay=elapsed
	_phase(GUST)

func step(dt:float)->void:
	time+=dt
	elapsed+=dt
	match phase:
		WALK:
			var dx:=clampf(host.direction().x*2.16*dt,-3.92-x,MARK-x)
			x+=dx
			g.runner.resolve(Vector3.RIGHT*dx,Vector3.RIGHT*dx,.0,dt)
			if dx!=.0:heading=rotate_toward(heading,-signf(dx)*PI*.5,dt*12.)
			if x>=MARK-.001:
				g.runner.reset()
				host.checkpoint(1)
				_take()
		REPORT:
			if _at_desk() and elapsed>=DESK_TIME:
				_advisory()
			elif host.playing_voice=="forecast_advisory":
				# Follow speech on slow frames. Muted players get the same cue.
				if host.voice.playing and elapsed>.08:elapsed=maxf(elapsed,host.voice.get_playback_position())
				if elapsed>=CUE:_phase(LIVE)
		LIVE:
			if elapsed>=cue_window():_miss(true)
		CUT:
			if elapsed>=2.05:
				_clear_gust()
				_take()
		GUST:
			if elapsed>=1.55 and host.playing_voice!="forecast_reaction":
				host.say("forecast_reaction","WEATHER","Good heavens. That’s coming through the speakers.",4.14,true)
			if elapsed>=GUST_TIME:_finish()
	_frame(dt)

func _finish()->void:
	host.succeed("The forecast was right for once.","Take %d   •   %.2f s after the cue   •   96 mph"%[takes,delay])

func celebrate(dt:float,_elapsed:float)->void:
	time+=dt
	elapsed+=dt
	_frame(dt)

func _frame(dt:float)->void:
	var blast:=phase==GUST
	var punch:float=smoothstep(.0,.24,elapsed)*(1.-smoothstep(.6,1.36,elapsed)) if blast or (phase==CUT and not late) else .0
	var gust:=smoothstep(.18,.53,elapsed)*(1.-smoothstep(1.72,3.8,elapsed)) if blast else .0
	# The wind gauge is behind the performer's right shoulder, outside
	# the neck's natural range without a turn at the hips.
	var watch:=smoothstep(1.128,1.881,elapsed)*(1.-smoothstep(3.04,3.94,elapsed)) if blast else .0
	if phase!=WALK:heading=rotate_toward(heading,PI*.92-punch*.98+watch*1.034,dt*5.6)
	g.player.global_position=to_global(Vector3(x,0,0))
	g.player.rotation.y=rotation.y+heading
	hero.heading=g.player.rotation.y
	hero.turn=.0
	hero.clock+=dt
	hero.stride=g.runner.phase
	hero.speed=move_toward(hero.speed,g.runner.speed/g.runner.RUN,dt*3.7)
	if phase!=WALK:
		var grin:=smoothstep(2.84,3.78,elapsed)*(1.-smoothstep(5.36,6.43,elapsed)) if blast else .0
		# The subject looks at the live lens, glances at the spinning cups,
		# then finds the lens again. Never chase the cutaway camera.
		var mark:=Vector3(-.09,1.556,3.685).lerp(Vector3(.727,1.855,-.26),watch)
		hero.watch_mark(to_global(mark),dt)
		hero.face.pose_alarm=watch*.482
		hero.face.update_expression()
		hero.face.finish.set_shader_parameter("smile",lerpf(smile,.547 if hero.lead_id==2 else .352,grin))
	hero._pose(punch)
	mic.rotation.z=-gust*(.31+.083*sin(elapsed*23.))
	# The cups coast down more slowly than the fabric as the gust ends.
	var draft:=clampf(.139+.026*sin(time*3.)+gust,.0,1.)
	rpm=lerpf(rpm,36.+187.*draft,1.-exp(-dt*(5.24 if gust>.31 else 1.73)))
	spin=fposmod(spin+dt*rpm*(TAU/60.),TAU)
	cups.rotation.y=spin
	sock.rotation.y=PI*.5+.035*sin(time*3.11)
	sock.rotation.x=lerpf(1.046,.039,draft)+sin(time*5.5)*.073
	finish.set_shader_parameter("draft",Vector2(draft,time))
	_direct(gust)
	g.city.update_weather(g.camera,g.wind,dt)
	if plume:
		# The set is offshore. The street collision map treats water as
		# a solid wall, which would push the jet straight up the actor.
		plume.drift(dt,global_basis.x*.37,g.city,g.camera,1.26,true)
		if plume.life<=.0:_clear_gust()

func _lens(id:StringName,eye:Vector3,aim:Vector3,angle:float)->void:
	g.camera.global_position=to_global(eye)
	g.camera.look_at(to_global(aim))
	g.camera.fov=angle
	var focus:=eye.distance_to(aim)
	var iris:=.0
	match id:
		&"crew":
			iris=.367
			focus=eye.distance_to(Vector3(MARK,1.493,0.))-.13
		&"cups",&"gauge":iris=.568
		&"reaction":
			iris=.611
			focus=eye.distance_to(to_local(hero.face.to_global(Vector3(0,.11,.098))))
		&"live":iris=.298
	g.view_lens.set_shader_parameter("focus_distance",focus)
	g.view_lens.set_shader_parameter("aperture",iris)
	if id!=shot_id:
		g.camera.reset_physics_interpolation()
		shot_id=id

func _direct(gust:float)->void:
	if phase==WALK:
		# Follow progress, so the landing and the yellow mark stay readable
		# when the player stops or walks back. Screen right stays +X.
		var t:=smoothstep(-3.54,MARK,x)
		_lens(&"rail",Vector3(-2.68+1.02*t,2.47-.81*t,7.96-1.01*t),
				Vector3(-1.59+.497*t,.914+.07*t,.0),29.38-.62*t)
		return
	if _at_desk():
		if elapsed<1.96:
			var t:=elapsed/1.96
			_lens(&"crew",Vector3(3.16-.197*t,1.765+.122*t,3.386-.237*t),
					Vector3(.195-.03*t,1.281+.066*t,.054),34.5-1.32*t)
			return
		if elapsed<3.59:
			var t:=(elapsed-1.96)/1.63
			_lens(&"cups",Vector3(1.502-.32*t,2.299-.214*t,1.41+.145*t),
					Vector3(.734+.149*t,2.089-.177*t,-.281),26.)
			return
	if phase==GUST and not host.finished:
		if elapsed>=1.436 and elapsed<2.772:
			var t:=(elapsed-1.436)/1.336
			_lens(&"gauge",Vector3(1.949-.392*t,1.749+.239*t,1.668),
					Vector3(.799+.145*t,1.832+.021*t,-.229),32.4-2.1*t)
			return
		if elapsed>=2.772:
			var t:=smoothstep(2.772,GUST_TIME,elapsed)
			_lens(&"reaction",Vector3(.173-.571*t,1.609,1.976-.251*t),
					Vector3(MARK+.104-.108*t,1.473,.0),26.2-1.8*t)
			return
	# Lock the camera before the line begins. No editorial cuts while the
	# player is listening or acting, including every retry and muted take.
	var pull:=1.-smoothstep(3.59,DESK_TIME,elapsed) if _at_desk() else .0
	var shake:=Vector3(sin(time*35.),cos(time*56.),.0)*gust*.009
	_lens(&"live",Vector3(-.071-.341*pull,1.488+.204*pull,3.842+.582*pull+.413*gust)+shake,
			Vector3(-.035,1.243,.0),28.)

func overlay(ui:HUD)->void:
	if phase==WALK:
		ui.goal("Get in the live shot",0,2)
		ui.marker(to_global(Vector3(MARK,.03,0)),"STAND HERE",T.SUN)
		ui.prompt="Walk right to the yellow X"
		ui.hint="Left stick   →" if g.using_pad else "D   /   Right arrow"
		return
	var alert:=phase==LIVE
	var blast:=phase==GUST
	var cut:=phase==CUT
	var navy:=Color("071937f5")
	var sky:=Color("1053ac")
	var red:=Color("d91e3e")
	var accent:=T.SUN if alert else Color("69deff")
	var speed:=roundi(6.+sin(time*2.37))
	if blast:speed=roundi(lerpf(6.,96.,smoothstep(.0,.48,elapsed)*(1.-smoothstep(2.4,4.55,elapsed))))
	ui.draw_rect(Rect2(43,37,111,39),navy if cut else red)
	ui.centre(Vector2(98,65),"CUT" if cut else "●  LIVE",99,23,Color.WHITE,T.NARROW)
	ui.draw_rect(Rect2(154,37,148,39),navy)
	ui.centre(Vector2(228,64),"NORTH PIER",124,20,Color.WHITE)
	ui.draw_rect(Rect2(1010,37,226,70),navy)
	ui.draw_rect(Rect2(1010,37,5,70),accent)
	ui.word(Vector2(1031,65),"GUST" if blast else "WIND",76,20,accent,T.NARROW)
	ui.word(Vector2(1031,91),"MPH",72,18,Color.WHITE)
	ui.centre(Vector2(1167,92),str(speed),110,56,T.SUN if speed>45 else Color.WHITE,T.HEAD)
	if phase==REPORT or alert:
		ui.draw_rect(Rect2(1010,110,226,34),navy)
		ui.centre(Vector2(1123,134),"GAS %d%%    /    %.2f s"%[int(g.gas),cue_window()],207,19,accent,T.NARROW)
	var headline:="NORTH PIER FORECAST"
	var prompt:="Wait for “wind advisory”"
	var caption:String=ui.line
	if cut:
		headline="BACK TO THE STUDIO"
		prompt="Too late!   •   Retaking…" if late else "Too soon!   •   Retaking…"
		caption="You missed the advisory." if late else "Wait until you hear the words “wind advisory.”"
	elif alert:
		headline="WIND ADVISORY"
		prompt="[RB / R1]   FART NOW" if g.using_pad else "[F]   FART NOW"
		caption="…wind advisory!"
	elif blast:
		headline="GUSTS UP TO 96 MPH"
		prompt="SOURCE   •   VERY LOCAL"
		caption="…wind advisory!" if elapsed<1.55 else ui.line
	ui.draw_rect(Rect2(43,541,1193,94),navy)
	ui.draw_rect(Rect2(43,541,196,94),sky)
	ui.word(Vector2(59,579),"GAS CITY",95,26,Color.WHITE,T.NARROW)
	ui.word(Vector2(59,613),"NEWS",94,34,T.SUN,T.HEAD)
	ui.centre(Vector2(193,613),"6",72,79,Color.WHITE,T.HEAD)
	ui.word(Vector2(265,570),"FIRST ALERT WEATHER",420,19,accent)
	ui.word(Vector2(262,619),headline,558,48,Color.WHITE,T.HEAD)
	ui.draw_rect(Rect2(851,558,362,61),T.SUN if alert else red if cut else sky)
	ui.centre(Vector2(1032,597),prompt,338,28,T.INK if alert else Color.WHITE,T.BOLD)
	ui.draw_rect(Rect2(43,635,1193,46),Color("f4f7ff"))
	ui.word(Vector2(66,666),caption,1130,24,T.INK)
	if _at_desk() or _end_tag():
		ui.draw_rect(Rect2(43,79,259,35),navy)
		var button:="A" if g.using_pad else "Space"
		ui.centre(Vector2(172,104),"%s    Skip %s"%[button,"intro" if _at_desk() else "reaction"],235,19,Color.WHITE)
	if alert:ui.draw_rect(Rect2(43,534,1193*(1.-elapsed/cue_window()),7),T.SUN)
