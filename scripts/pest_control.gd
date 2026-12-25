extends Node3D
const Swarm:=preload("res://scripts/pest_swarm.gd")
const Plan:=preload("res://scripts/heist_floor.gd")
const House:=preload("res://scripts/pest_house.gd")
const HUD:=preload("res://scripts/assignment_hud.gd")
const T:=HUD.T
const LIFE:=1.22
const REFILL:=2.65
const BURSTS:=[&"plumbing",&"zipper",&"molar",&"apology",&"drain",&"counter"]
const DESTINATIONS:=["Study","Bedroom","Hall"]
var host:Node
var g:Node3D
var hero:Node3D
var ui:HUD
var swarm:=Swarm.new()
var house:=House.new()
var stage:=0
var time:=.0
var pos:=Plan.START
var speed:=Vector2.ZERO
var heading:=.0
var lens:=Vector2.ZERO
var survey:=.0
var gas:=1.
var cloud_left:=.0
var radius:=.0
var reach:=.0
var source:=Vector2.ZERO
var bursts:=0
var hits:=0
var record:=0
var intro:=.0
var exit_shot:=&""
var settings:Dictionary={}
var scramble:AudioStreamWAV

# A rush of little feet on the parquet. Generate one short sample on
# first entry and pitch it down for the much larger queen.
static func _scramble()->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var rng:=RandomNumberGenerator.new()
	rng.seed=2875
	var samples:=PackedFloat32Array()
	samples.resize(wav.mix_rate)
	for i in 122:
		var start:=rng.randi_range(0,samples.size()-480)
		var phase:=rng.randf_range(.54,1.38)
		var gain:=rng.randf_range(.13,.36)*(1.-.81*start/wav.mix_rate)
		for j in 440:
			var tap:=sin(j*phase)+rng.randf_range(-.72,.72)
			samples[start+j]+=tap*gain*minf(1.,j*.22)*exp(-.014*j)
	var data:=PackedByteArray()
	data.resize(samples.size()*2)
	for i in samples.size():data.encode_s16(i*2,roundi(30000.*clampf(samples[i],-1.,1.)))
	wav.data=data
	return wav

func setup(manager:Node)->void:
	host=manager
	g=host.g
	ui=host.deck
	scramble=_scramble()
	name="PestInPeace"
	position=Vector3(0,-388,0)
	add_child(house)
	house.build(g,swarm.map,host.Book.INFO.pest.place.get_slice(" ",0))

func enter(progress:int)->void:
	hero=host.hero
	for setting:StringName in [&"aperture",&"focus_distance",&"rush"]:
		settings[setting]=g.view_lens.get_shader_parameter(setting)
	host.isolate(House.LAYER)
	g.camera.environment=house.room_env
	g.camera.fov=39.
	g.camera.near=.17
	g.camera.far=66.
	bursts=0
	record=0
	reset(progress)
	host.sound("latch",-11.)
	if stage==0:
		host.say("pest_door","FLO","Three rooms. One exit. Make those little suckers run for it.",3.2)

func reset(progress:int)->void:
	_reset_view()
	stage=progress
	swarm.reset(g.campaign.logbook.pest_rooms,stage)
	if stage==0:
		bursts=0
		record=0
	time=.0
	heading=.0
	gas=1.
	hits=0
	cloud_left=.0
	radius=.0
	intro=1. if stage==0 else .0
	survey=.0
	speed=Vector2.ZERO
	pos=Plan.START if stage<4 else Swarm.HIDEOUTS[stage-4]
	g.runner.reset()
	hero.fabric.reset()
	hero.transform=Transform3D.IDENTITY
	hero.speed=.0
	g.fart_cooldown=.0
	ui.reset()
	if stage>0:ui.notice("Back on the job",T.MINT)
	_frame(.0,true)

func pause(_stop:bool)->void:
	# The host suspends the simulation, job audio and input as one unit.
	pass

func _reset_view()->void:
	house.porch(false)
	exit_shot=&""
	g.camera.fov=39.
	for key in settings:g.view_lens.set_shader_parameter(key,settings[key])

func leave()->void:
	_reset_view()
	settings.clear()
	hero.clench(.0)
	hero.transform=Transform3D.IDENTITY

func range_now()->float:
	return (.73+1.76*gas)*(1.25 if g.wallet.has_kit("pranks") else 1.)

func action(k:int,b:int)->void:
	if swarm.queen.fleeing:return
	if k!=KEY_F and b not in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_B]:return
	if cloud_left>.0 or gas<.45:
		ui.notice("Building pressure…",T.SUN,.53)
		return
	bursts+=1
	reach=range_now()
	g.gas=maxf(.0,g.gas-3.)
	source=pos
	gas=.0
	hits=0
	cloud_left=LIFE
	g.fart_cooldown=LIFE
	radius=.0
	host.effect(g.sound.raspberries.clips[BURSTS[(bursts-1)%BURSTS.size()]],-6.,1.15-.12*reach)

func _walk(dt:float)->void:
	var old:=pos
	var direction:Vector2=host.direction()
	var running:bool=g.prepare_sprint(direction,dt)
	var wish:Vector2=direction*(4.38 if running else 2.89)
	speed=speed.move_toward(wish,(22. if wish.length_squared()>.01 else 30.)*dt)
	if speed.length_squared()>.03:
		heading=rotate_toward(heading,atan2(-speed.x,-speed.y),dt*12.)
	pos=swarm.map.slide(pos,speed*dt)
	if running:host.sprint(pos.distance_to(old),dt)
	g.runner.resolve(House.floor_at(speed*dt,.0),House.floor_at(pos-old,.0),.0,dt)
	if g.runner.contact:
		var step:int=(24 if pos.x<-2.6 else 0)+posmod(g.runner.footfalls*5,6)
		host.effect(g.footstep_audio.sounds[step],-24. if running else -29.)

func _gas(dt:float)->void:
	gas=minf(1.,gas+dt*lerpf(.75,1.,g.preparation())/REFILL)
	if cloud_left<=.0:return
	cloud_left=maxf(.0,cloud_left-dt)
	radius=reach*(1.-pow(cloud_left/LIFE,3.))
	var before:=swarm.mask
	var hit:=swarm.fumigate(source,radius,bursts)
	if hit>0:
		if hits==0:host.effect(scramble,-10.,.59 if before==7 else 1.05+.1*sin(bursts))
		hits+=hit
		record=maxi(record,hits)
		if before!=7:
			ui.notice("%d running for the door!"%hits,HUD.LIME,1.14)
			if before!=swarm.mask:
				for i in Swarm.ROOMS.size():
					if (swarm.mask^before)&(1<<i):ui.notice(Swarm.ROOMS[i]+" clear!",T.MINT,1.84)
				g.campaign.logbook.pest_rooms=swarm.mask
				stage=swarm.left.count(0)
				host.checkpoint(stage)
				if stage==3:
					host.sound("growl",-10.,.77)
					host.say("pest_queen","FLO","Is that one wearing a crown? Follow her. Three good blasts!",3.4,true)
		elif swarm.phase<3:
			stage=3+swarm.phase
			host.checkpoint(stage)
			ui.notice("She’s headed for the "+DESTINATIONS[swarm.phase].to_lower()+"!",T.SUN,2.)
		else:
			host.sound("latch",-7.)
			ui.notice("Everybody out!",HUD.LIME,1.62)
	if cloud_left<=.0 and hits==0:
		ui.notice("No hits. Get closer for the next one.",T.SUN,1.36)

# These shots run on the insect's route after the last hit. Holding
# survey always returns to the plan, including while the queen escapes.
func _porch_view()->void:
	var bug:Swarm.Roach=swarm.queen
	var z:=bug.pos.y
	var street:=z>10.51
	var next:=&"pavement" if street else &"porch"
	var t:=smoothstep(4.38,10.61,z)
	var aim:=House.floor_at(bug.pos,House.contact(bug.pos)+.291)
	var eye:=Vector3(-.39+.631*t,.626+.127*t,z+2.918+.26*t)
	var angle:=33.8-2.6*t
	if street:
		var side:=signf(bug.pos.x)
		var turn:=smoothstep(10.51,11.68,z)
		eye=Vector3(side*(2.71+1.01*turn),1.06,13.32+.47*turn)
		aim.x+=side*.109
		angle=30.3+2.4*turn
	house.porch(true)
	g.camera.fov=angle
	g.camera.global_position=to_global(eye)
	g.camera.look_at(to_global(aim))
	g.view_lens.set_shader_parameter("rush",.0)
	g.view_lens.set_shader_parameter("aperture",.466)
	g.view_lens.set_shader_parameter("focus_distance",eye.distance_to(aim)-.116)
	if exit_shot!=next:g.camera.reset_physics_interpolation()
	exit_shot=next

func _frame(dt:float,snap:=false)->void:
	g.player.global_position=to_global(House.floor_at(pos,.022))
	g.player.rotation=Vector3(.0,heading,.0)
	hero.heading=heading
	hero.turn=.0
	hero.clock+=dt
	hero.stride=g.runner.phase
	hero.speed=move_toward(hero.speed,g.runner.speed/g.runner.RUN,dt*3.7)
	hero._pose(smoothstep(.52,1.08,cloud_left)*(1.-smoothstep(1.08,LIFE,cloud_left)))
	house.render(self)
	var wide:bool=g.pressed(KEY_SPACE,JOY_BUTTON_A)
	survey=move_toward(survey,1. if wide else .0,dt*2.95)
	if time>.84 or speed.length()>.1:intro=move_toward(intro,.0,dt*(2. if speed.length()>.1 else .75))
	var blend:=smoothstep(.0,1.,maxf(survey,intro))
	var focus:Vector2=(pos*.83+speed*.103).lerp(Vector2(0,.72),blend)
	if swarm.queen.fleeing and not swarm.queen.gone:
		focus=Vector2(.0,clampf(swarm.queen.pos.y-1.1,2.,10.64))
		blend=.06
	lens=lens.lerp(focus,1. if snap else 1.-exp(-dt*6.2))
	if swarm.queen.fleeing and not swarm.queen.gone and swarm.queen.pos.y>=4.38 and not wide:
		_porch_view()
		return
	var cut:=exit_shot!=&""
	if cut:
		_reset_view()
		lens=focus
	var at:=to_global(House.floor_at(lens,.48))
	var pitch:=deg_to_rad(lerpf(53.,68.,blend))
	g.camera.global_position=at+Vector3(0,sin(pitch),cos(pitch))*lerpf(9.47,21.55,blend)
	g.camera.look_at(at)
	if cut:g.camera.reset_physics_interpolation()

func step(dt:float)->void:
	time+=dt
	if not swarm.queen.fleeing:_walk(dt)
	else:speed=Vector2.ZERO
	swarm.feet=pos
	swarm.tick(dt)
	_gas(dt)
	_frame(dt)
	if swarm.queen.gone and house.colony.visible_instance_count==0:
		var stats:="64 pests evicted   •   Best blast  %d"%record if host.full_run else "All clear   •   Checkpoint run"
		host.succeed("No roach left behind",stats)
		host.say("pest_clear","FLO","Great work! Now my aunt wants to know how to get the smell out.",3.4,true)

func celebrate(dt:float,_elapsed:float)->void:
	time+=dt
	_frame(dt)

func _pin(at:Vector2)->Vector3:
	var delta:=at-pos
	if absf(delta.x)<.96 and absf(delta.y)<1.35:
		return to_global(House.floor_at(pos,2.15))
	return to_global(House.floor_at(at,.72))

func overlay(deck:HUD)->void:
	var pad:bool=g.using_pad
	var rush:=swarm.mask==7
	var moving:=swarm.queen.next<swarm.queen.path.size()
	var target:=swarm.nearest(pos)
	var in_range:=swarm.exposed(pos,target.pos,range_now()) and not moving
	var ready:=gas>=.45 and cloud_left<=.0
	var queen:=swarm.queen
	if queen.fleeing:
		deck.goal("Watch her go!",3,3,HUD.LIME)
		deck.prompt=""
		deck.hint=""
		deck.box(Rect2(1006,24,248,39),HUD.BASE,10)
		deck.centre(Vector2(1130,50),"Hold %s   •   Floor plan"%("A" if pad else "Space"),226,18,HUD.PALE,T.BOLD)
		return
	if rush:
		deck.goal("Chase the queen",swarm.phase,3,T.SUN)
		deck.marker(_pin(queen.pos),DESTINATIONS[swarm.phase].to_upper(),T.SUN,in_range and ready)
	else:
		deck.goal("Fumigate the house",stage,3,HUD.LIME)
		for i in Swarm.ROOMS.size():
			if swarm.left[i]==0:continue
			var p:Vector2=Swarm.FOOD[i] if swarm.left[i]>4 else _straggler(i)
			var hot:=target.room==i and in_range and ready
			deck.marker(_pin(p),"%s   %d"%[Swarm.ROOMS[i].to_upper(),swarm.left[i]],HUD.LIME,hot)
	var label:="HITS LEFT   %d"%(3-swarm.phase) if rush else "%d / %d  EVICTED"%[Swarm.TOTAL-swarm.left[0]-swarm.left[1]-swarm.left[2],Swarm.TOTAL]
	deck.box(Rect2(942,24,314,81),HUD.BASE,13)
	deck.word(Vector2(961,52),"GAS %d%%"%int(g.gas),77,18,T.SUN if g.gas<g.READY_GAS else HUD.LIME,T.NARROW)
	deck.word(Vector2(1034,52),label,201,18,HUD.PALE,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	deck.meter(Vector2(965,79),274.,12.,gas,HUD.LIME if ready else HUD.SOFT)
	var key:="RB" if pad else "F"
	if moving:deck.prompt="Follow the queen through the door"
	elif not ready:deck.prompt="Pressure building   •   Keep moving"
	elif in_range:deck.prompt="[%s]   Fart now!"%key
	else:deck.prompt="Catch "+("the queen" if rush else "bugs")+" in the green circle"
	deck.hint=("%s   Move      %s   Fart      Hold %s   Floor plan"%["Stick" if pad else "WASD",key,"A" if pad else "Space"]) if gas>=.98 else "Wait for full pressure for a wider blast"

func _straggler(area:int)->Vector2:
	for bug in swarm.brood:
		if bug.room==area and not bug.fleeing:return bug.pos
	return Swarm.FOOD[area]
