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
var mic:=Node3D.new()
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
var push_in:=.0

func cue_window()->float:
	return lerpf(1.15,2.,g.preparation())

func setup(manager:Node)->void:
	host=manager
	g=host.g
	position=Vector3(224.,1.25,-666.)
	rotation.y=PI
	var steel:=Color("71838b")
	var ink:=Color("1d2c3e")
	# Pier extension and guard rail behind the live stand-up.
	for i in 26:
		g.box(self,Vector3(-1.,-.09,(i-13)*.194),Vector3(9.,.18,.191),Color("856956").lightened(.018*(i*7%5)))
	g.box(self,Vector3(-1.,-.27,2.38),Vector3(9.,.32,.17),Color("624431"))
	for i in 5:
		var post:=Vector3(-5.28+i*2.14,-1.25,2.1)
		g.box(self,post,Vector3(.244,2.45,.244),Color("503932"))
		g.box(self,post+Vector3.UP*.63,Vector3(.259,.11,.259),steel)
	for i in 7:
		g.box(self,Vector3(i*1.47-5.38,.52,-2.28),Vector3(.071,1.04,.071),steel)
	for y in [.34,.68,1.04]:
		g.box(self,Vector3(-1.,y,-2.28),Vector3(9.,.054,.067),steel)
	g.box(self,Vector3(.69,.88,-.32),Vector3(.038,1.76,.038),steel)
	sock=g.city.build_windsock(self,Vector3(.69,1.77,-.32),.65)
	# The news crew lights the subject even when the city is dark.
	add_child(key_light)
	key_light.position=Vector3(-1.08,2.74,1.92)
	key_light.light_color=Color("fff0d8")
	key_light.omni_range=5.3
	add_child(mic)
	mic.position=Vector3(-.114,0,.32)
	g.box(mic,Vector3(0,.018,0),Vector3(.32,.036,.32),ink)
	g.box(mic,Vector3(0,.68,0),Vector3(.024,1.34,.024),ink)
	g.box(mic,Vector3(0,1.23,0),Vector3(.165,.112,.146),Color("0c439a"))
	var label:Label3D=g.city._sign(mic,"GC 6",Vector3(0,1.23,.075),42,Color.WHITE)
	label.font=T.HEAD
	label.pixel_size=.00165
	label.outline_size=0
	var foam:=MeshInstance3D.new()
	foam.mesh=SphereMesh.new()
	foam.material_override=g.city.material(Color("1c2027"))
	foam.scale=Vector3(.125,.086,.125)
	foam.position.y=1.354
	mic.add_child(foam)
	for angle in [-.67,.67]:
		g.box(self,Vector3(MARK,.006,0),Vector3(.066,.012,.62),T.SUN).rotation.y=angle

func enter(stage:int)->void:
	hero=host.hero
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
	push_in=.0
	time=.0
	mic.rotation.z=.0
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
	_clear_gust()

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

func action(k:int,b:int)->void:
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
				push_in=1.
				host.checkpoint(1)
				_take()
		REPORT:
			if host.playing_voice=="forecast_desk" and elapsed>=4.92:
				_advisory()
			elif host.playing_voice=="forecast_advisory":
				# Follow speech on slow frames. Muted players get the same cue.
				if host.voice.playing:elapsed=maxf(elapsed,host.voice.get_playback_position())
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
			if elapsed>=5.85:
				host.succeed("The forecast was right for once.","Take %d   •   %.2f s after the cue   •   96 mph"%[takes,delay])
	_frame(dt)

func celebrate(dt:float,_elapsed:float)->void:
	time+=dt
	elapsed+=dt
	_frame(dt)

func _frame(dt:float)->void:
	var blast:=phase==GUST
	var punch:float=smoothstep(.0,.24,elapsed)*(1.-smoothstep(.6,1.36,elapsed)) if blast or (phase==CUT and not late) else .0
	var gust:=smoothstep(.18,.53,elapsed)*(1.-smoothstep(1.72,3.8,elapsed)) if blast else .0
	if phase!=WALK:heading=rotate_toward(heading,PI*.92-punch*.98,dt*5.6)
	g.player.global_position=to_global(Vector3(x,0,0))
	g.player.rotation.y=rotation.y+heading
	hero.heading=g.player.rotation.y
	hero.turn=.0
	hero.clock+=dt
	hero.stride=g.runner.phase
	hero.speed=move_toward(hero.speed,g.runner.speed/g.runner.RUN,dt*3.7)
	hero._pose(punch)
	mic.rotation.z=-gust*(.31+.083*sin(elapsed*23.))
	g.city.pose_windsock(sock,Vector3.RIGHT*(.115+.021*sin(time*3.)+gust),time)
	push_in=move_toward(push_in,.0,dt/1.52)
	var wide:=1. if phase==WALK else smoothstep(.0,1.,push_in)
	var at:=Vector3(-1.16*wide,1.19-.31*wide,.0)
	var shake:=Vector3(sin(time*35.),cos(time*56.),.0)*gust*.013
	g.camera.global_position=to_global(at+Vector3(0,.21+wide,3.84+4.86*wide+gust*.45)+shake)
	g.camera.look_at(to_global(at))
	if plume:
		# The set is offshore. The street collision map treats water as
		# a solid wall, which would push the jet straight up the actor.
		plume.drift(dt,global_basis.x*.37,g.city,g.camera,1.26,true)
		if plume.life<=.0:_clear_gust()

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
	if alert:ui.draw_rect(Rect2(43,534,1193*(1.-elapsed/cue_window()),7),T.SUN)
