extends RefCounted

# Optional street bouts. One opponent at a time. Both actors stay under
# the street movement solver, even on a slope, in traffic or by water.
const Press:=preload("res://scripts/press.gd")
const Rig:=preload("res://scripts/citizen_rig.gd")
const REACH:=2.46
const QUIPS:=[
	"Keep your hands up. I can hear the other end loading.",
	"My boxing coach said to watch your hips. Now I know why.",
	"Is that a mouth guard? Can I get one for my nose?",
	"I signed up for light sparring. Why are my eyes watering?",
	"You just cracked your knuckles. Both your hands were open."
]
const GIVE_IN:=[
	"I tap out. My shirt just changed flavor.",
	"Call it a draw. You can keep the air.",
	"Okay! I’ll stop calling it a little toot.",
	"I can taste the last three places you ate."
]

class Spar extends Rig.Take:
	var throw_arm:=0.
	var pull:=0.
	var off_balance:=0.
	func _process_modification_with_delta(_delta:float)->void:
		var skeleton:=get_skeleton()
		var sway:=.045*sin(age*12.)
		_aim(skeleton,"Head","HeadTop_End",Vector3(sway-.34*off_balance,1,.1-.56*off_balance))
		_aim(skeleton,"LeftArm","LeftForeArm",Vector3(.4,-.76,.64+pull*.21))
		_aim(skeleton,"LeftForeArm","LeftHand",Vector3(-.45,1.+sway,.41))
		_aim(skeleton,"RightArm","RightForeArm",Vector3(-.33-.44*pull,-.75+sway,.49-pull*.98).lerp(Vector3(.09,.08,1.),throw_arm))
		_aim(skeleton,"RightForeArm","RightHand",Vector3(.42,1.,.32+.26*pull).lerp(Vector3(.32,.085,1.),throw_arm))

var rival:Node3D
var festival:=false
var flurry:=0
var pose:Spar
var camera_weight:=0.
var angle:=0.
var center:=Vector3.ZERO
var challenger:Node3D
var name_tag:="LOCAL"
var strength:=0
var limit:=4
var stamina:=3
var wins:=0
var losses:=0
var streak:=0
var combo:=0.
var left:=false
var tired:=0.
var waiting:=0.
var pressed_before:=false
var swing:=0.
var glove:=0.
var windup:=0.
var hurt:=0.
var heel:=0.
var stagger:=0.
var block:=false
var held:=0.
var counter:=0.
var ready:=0.
var queued:=0.
var card:Control
var first:Label
var next:Label
var hearts:Array[Polygon2D]=[]
var pips:Array[Polygon2D]=[]
var word:Label
var pop_at:=Vector3.ZERO
var linger:=0.
var tag_timer:=0.
var result:=""
var duck:=.0
var recover:=.0
var side_step:=.0
var sway:=.0
var power:=false
var reeling:=.0
var droptime:=.0
var amount_due:=0
var drop:=Vector3.INF
var last_drop:Dictionary={}
var purse:Node3D
var cash_sign:Label3D
var defeated:Node3D

# A single reusable leather wallet falls out of the last opponent’s pocket.
# Walking away, getting into a car or starting a new fight leaves it alone.
func _drop(g:Node3D,person:Node3D,id:int)->void:
	if g.game_time<float(last_drop.get(id,-1.)):return
	if not purse:
		purse=Node3D.new()
		purse.name="DroppedBillfold"
		g.add_child(purse)
		g.city.block(purse,Vector3.ZERO,Vector3(.29,.085,.18),Color("663627"))
		g.city.block(purse,Vector3(.03,.0,.0),Vector3(.31,.035,.16),Color("c6ec90"))
		g.city.block(purse,Vector3(.062,.0,.0),Vector3(.035,.114,.19),Color("bb8845"))
		g.city.block(purse,Vector3(-.1,.0,-.065),Vector3(.18,.025,.14),Color("46b477")).rotation.y=-.39
		cash_sign=g.city._sign(g,"",Vector3.ZERO,30,Press.MINT)
		cash_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		cash_sign.pixel_size=.004
		cash_sign.outline_size=6
		cash_sign.visibility_range_end=14.
	defeated=person
	drop=person.position
	droptime=9.
	tag_timer=2.6
	amount_due=16+posmod(id*37+wins*29,69)
	purse.show()
	cash_sign.show()
	purse.position=drop+Vector3.UP*(.9+g.Relief.ground(drop))
	cash_sign.position=purse.position+Vector3.UP*.25

func _forget()->void:
	if purse:
		purse.hide()
		cash_sign.hide()
	droptime=.0
	drop=Vector3.INF
	amount_due=0
	defeated=null

func _cash(g:Node3D,dt:float)->void:
	droptime-=dt
	if droptime<=0. or g.current_car or drop.distance_squared_to(g.player.position)>13.*13.:
		_forget()
		return
	var fall:=clampf((9.-droptime)*2.,0.,1.)
	var lift:=.14+.85*(1.-fall*fall)+.055*sin((9.-droptime)*5.)
	purse.position=drop+Vector3.UP*(lift+g.Relief.ground(drop))
	purse.rotation=Vector3(.23,3.*droptime,2.36*(1.-fall))
	cash_sign.position=purse.position+Vector3.UP*.32
	var prompt:=("△" if g.using_pad else "E")+"   TAKE  $"+str(amount_due)
	cash_sign.text=prompt if drop.distance_squared_to(g.player.position)<=2.85**2 else "$"+str(amount_due)
	result="WIN    /    "+prompt+"   ·   or leave it"

func rob(g:Node3D)->bool:
	if amount_due<=0 or g.current_car or drop.distance_squared_to(g.player.position)>2.85**2 or not g._street_visible(drop,g.player.position,.21):return false
	if not g.wallet.award("Stolen cash",amount_due):
		g.message(g.wallet.error,2.4)
		return true
	last_drop[int(defeated.get_meta("index"))]=g.game_time+95.
	g.sound.street.cue(&"bell",-13.,1.42)
	g.pursuit.incident(g,1.07,drop,"ROBBERY",defeated.visible and defeated.position.distance_squared_to(drop)<11.*11.)
	result="ROBBERY    +$%d"%amount_due
	tag_timer=1.65
	_forget()
	return true

func dodge(g:Node3D)->void:
	if challenger or not rival or recover>0. or tired>0. or hurt>.15 or swing>.16:return
	duck=.38
	recover=.66
	var axis:float=float(g.pressed(KEY_D))-float(g.pressed(KEY_A))+g.axis(JOY_AXIS_LEFT_X)
	side_step=signf(axis) if absf(axis)>.15 else (-1. if left else 1.)
	g.sound.street.cue(&"swish",-16.,.91)

func setup(g:Node3D)->void:
	# Clips use the fixed street voice pool. A cloth swish, springy
	# hit, and a two-note bicycle bell to announce the round.
	for key:StringName in [&"swish",&"slap",&"bell"]:
		var sound:=AudioStreamWAV.new()
		sound.format=AudioStreamWAV.FORMAT_16_BITS
		sound.mix_rate=22050
		var data:=PackedByteArray()
		data.resize(22050 if key==&"bell" else 11024)
		var rng:=RandomNumberGenerator.new()
		rng.seed=232340
		var noise:=0.
		for i in int(data.size()/2):
			var t:=float(i)/sound.mix_rate
			noise=lerpf(noise,rng.randf_range(-1.,1.),.31)
			var sample:=noise*2.66*sin(t*PI*4.)**3
			if key==&"slap":
				sample=(noise*1.42+sin(TAU*(t*76.+2.8*(1.-exp(-t*49.))))*.83)*exp(-t*23.)
				sample+=.23*sin(TAU*(t*278.+1.52*sin(t*41.)))*exp(-t*12.)
			elif key==&"bell":
				sample=.0
				for pulse in [t,t-.123]:
					if pulse>0.:sample+=.44*(sin(pulse*TAU*1134.)+.53*sin(pulse*TAU*2140.))*exp(-pulse*10.)
			data.encode_s16(i*2,roundi(28500.*clampf(sample,-1.,1.)))
		sound.data=data
		g.sound.street.clips[key]=sound
	card=Press.card(g.game_interface.gameplay,Rect2(32,84,302,94))
	Press.strip(card,Rect2(0,0,302,80),Color("091129ed"),8)
	first=Press.text(card,"",Rect2(19,5,267,24),17,Press.PAPER)
	next=Press.text(card,"",Rect2(19,46,270,30),15,Press.MANGO,false)
	for i in 3:hearts.append(Press.strip(card,Rect2(19+i*29,32,29,10),Press.MINT,3))
	for i in 8:pips.append(Press.strip(card,Rect2(127+i*19,32,19,10),Press.MANGO,3))
	card.hide()
	word=Press.outline(Press.text(g.game_interface.gameplay,"",Rect2(0,0,280,44),32,Press.MANGO,true,HORIZONTAL_ALIGNMENT_CENTER))
	word.pivot_offset=Vector2(140,22)
	word.rotation=-.11
	word.hide()

func _pop(g:Node3D,at:Vector3,caption:String,tint:Color)->void:
	word.text=caption
	word.add_theme_color_override("font_color",tint)
	linger=.52
	pop_at=at+Vector3.UP*1.87
	g.camera_shake=maxf(g.camera_shake,.055)

func frame_bout(g:Node3D,dt:float)->void:
	# A three-quarter two-shot keeps both silhouettes readable. Maintain
	# the orbit the player chooses with the stick.
	camera_weight=move_toward(camera_weight,float(rival!=null),dt*3.7)
	if g.current_car:camera_weight=0.
	if rival:
		var axis:Vector3=(rival.position-g.player.position)
		center=center.lerp(axis.limit_length(2.8)*.5,1.-exp(-dt*14.))
		var yaw:=atan2(-axis.x,-axis.z)
		var gap:=angle_difference(g.view_yaw+angle,yaw)
		if g.look_hold<=0. and absf(sin(gap))<.8:
			var direction:=signf(cos(gap))
			var side:=1. if gap<.06 else -1.
			angle=clampf(angle+side*direction*dt*2.57,-1.12,1.12)
	else:
		angle=move_toward(angle,0.,dt*2.9)
		center=center.lerp(Vector3.ZERO,dt*5.)
	if linger>0.:
		linger=maxf(0.,linger-dt)
		word.visible=linger>0. and not g.camera.is_position_behind(pop_at)
		if word.visible:
			var fade:=1.-linger/.52
			word.position=g.camera.unproject_position(pop_at+Vector3.UP*g.Relief.ground(pop_at))-Vector2(140,22+fade*49.)
			word.scale=Vector2.ONE*(1.+.18*sin(minf(1.,fade*3.)*PI))
			word.modulate.a=minf(1.,linger*7.)

func _show(g:Node3D)->void:
	card.visible=rival!=null or tired>0. or tag_timer>0.
	if not card.visible:return
	for i in 3:hearts[i].color=Press.MINT if i<stamina else Color("343047")
	for i in 8:
		pips[i].visible=i<limit
		pips[i].color=Press.MANGO if i<strength else Color("343047")
	first.text="YOU         /       "+name_tag
	var punch:="R2" if g.using_pad else "X"
	var guard:="L2" if g.using_pad else "Z"
	next.modulate=Color.WHITE
	if rival==null:next.text=result
	elif festival and g.midway.fight.shielding() and counter<=.0:next.text="PLATTER UP    /    Hold "+guard
	elif waiting<.52 and waiting>.0:
		next.text=("GUARD!   Hold "+guard) if challenger else (guard+"  Guard    /    "+("B" if g.using_pad else "C")+"  Dodge")
		next.modulate=Color("ff9490")
	elif counter>0.:next.text="COUNTER!   "+punch
	elif combo>0. and streak>=2 and g.gas>=8. and g.fart_cooldown<=0. and g.jump_time<=0.:next.text="GAS FINISH   "+("R1" if g.using_pad else "F")
	elif block and not challenger:next.text=punch+"    Haymaker"
	else:next.text=punch+"  Swing        "+guard+"  Guard"

func _can(g:Node3D)->bool:
	return not (g.backlot.job.active or g.tax.active and challenger==null or g.current_car or g.immersion.active or g.dash.active or g.wedding.active or g.jump_time>0.)

func _eligible(g:Node3D,p:Node3D)->bool:
	return p.visible and not g.injuries.is_active(p) and not g.panic.is_active(p) and float(p.get_meta("flee",0.))<=0.

func _close(g:Node3D,p:Node3D,radius:float)->bool:
	if p.position.distance_squared_to(g.player.position)>radius*radius:return false
	if not g._street_visible(p.position,g.player.position,.23):return false
	# Exclude bonnets, fences, etc. from interaction reach.
	var path:Vector3=p.position-g.player.position
	var at:Vector3=g.player.position
	var steps:=maxi(1,ceili(path.length()/.29))
	for i in steps:
		at=g.city.slide(at,path/steps,.12,g.vehicle_obstacles)
	return at.distance_squared_to(p.position)<.01

func _find(g:Node3D)->Node3D:
	if g.midway.fight.active:
		var foe:Node3D=g.midway.fight.opponent
		return foe if foe and _eligible(g,foe) and _close(g,foe,2.26) else null
	var best:Node3D
	var cost:=REACH*REACH+1.
	var forward:Vector3=-g.player.basis.z
	for p:Node3D in g.people:
		if challenger and p!=challenger:continue
		var dir:Vector3=p.position-g.player.position
		if dir.length_squared()>REACH*REACH:continue
		var aim:=forward.dot(dir.normalized())
		if aim<-.22 or (dir.length_squared()>1.94**2 and aim<.61) or not _eligible(g,p):continue
		var weight:=dir.length_squared()+.79*(1.-aim)
		if weight<cost and _close(g,p,REACH):
			cost=weight
			best=p
	return best

func stance(p:Node3D)->Spar:
	var result_pose:Spar=p.get_meta("spar_pose") if p.has_meta("spar_pose") else null
	if not result_pose:
		result_pose=Spar.new()
		var model:Node3D=p.get_meta("actor_model")
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		rig.add_child(result_pose)
		p.set_meta("spar_pose",result_pose)
	result_pose.influence=1.
	return result_pose

func _engage(g:Node3D,p:Node3D)->void:
	_forget()
	rival=p
	var id:=int(p.get_meta("index"))
	limit=8 if p==challenger else 4+id%2
	strength=limit
	name_tag="THE BELCH" if p==challenger else ["LOCAL","SCRAPPER","FEATHERWIND","HOTHEAD"][id%4]
	stamina=3
	waiting=1.01
	ready=.0
	festival=p.has_meta("fair") and g.midway.fight.active
	flurry=0
	if festival:g.midway.fight.introduce()
	pose=stance(p)
	p.set_meta("deferred_move",0.)
	p.set_meta("walk_velocity",Vector3.ZERO)
	p.get_meta("animation").active=true
	p.get_meta("animation").speed_scale=1.
	g.sound.street.cue(&"bell",-13.)
	if p!=challenger and not festival:
		for other:Node3D in g.people:
			if other==rival or other.position.distance_squared_to(p.position)>5.6*5.6:continue
			if not _eligible(g,other) or not g._street_visible(p.position,other.position):continue
			other.set_meta("flee_direction",p.position.direction_to(other.position))
			other.set_meta("flee",2.42)
		g.game_interface.overheard(name_tag,QUIPS[(id+wins)%QUIPS.size()],p)
		g.pursuit.incident(g,.51,p.position,"STREET FIGHT")

func _release()->void:
	festival=false
	if pose:
		pose.influence=0.
		pose=null
	if rival:
		rival.set_meta("walk_velocity",Vector3.ZERO)
		rival=null
	counter=0.
	waiting=0.
	stagger=0.
	combo=0.
	streak=0
	queued=0.
	heel=0.

func reset()->void:
	_release()
	_forget()
	duck=.0
	recover=.0
	sway=.0
	power=false
	reeling=.0
	swing=0.
	glove=0.
	hurt=0.
	ready=0.
	held=0.
	tired=0.
	linger=0.
	tag_timer=0.
	stamina=3
	block=false
	card.hide()
	word.hide()

func request()->void:
	# Keep one rapid second tap until the arm returns. The button-up
	# edge on the trigger remains mandatory, so holding never auto-fires.
	queued=maxf(.19,swing+.092) if rival else .19

func guard_input(g:Node3D,dt:float)->float:
	var trigger:bool=g.axis(JOY_AXIS_TRIGGER_RIGHT)>(.26 if pressed_before else .55)
	if trigger and not pressed_before and not g.current_car:
		if _can(g):request()
		elif g.wedding.active or g.tax.active:g.street_guide.missed(g)
	pressed_before=trigger
	block=_can(g) and swing<=0. and tired<=0. and (g.pressed(KEY_Z) or g.axis(JOY_AXIS_TRIGGER_LEFT)>.35)
	held=held+dt if block else 0.
	if tired>0.:return .17
	if hurt>.21:return .23
	if block or swing>0.:return .5
	return 1.

func _winner(g:Node3D,gas:bool)->void:
	wins+=1
	var person:=rival
	var id:=int(person.get_meta("index"))
	var points:=350 if gas else 180
	g.score+=points
	tag_timer=1.55
	result="WIN   +%d    •    %s"%[points,"TECHNICAL P.U." if gas else "SPLIT DECISION"]
	_pop(g,person.position,"T.K.P.U.!" if gas else "DING DING!",Press.MINT)
	g.sound.street.cue(&"bell",-12.,1.12)
	if festival:
		g.midway.fight.victory(gas)
	elif person!=challenger:
		person.set_meta("flee",3.)
		person.set_meta("flee_direction",g.player.position.direction_to(person.position))
		person.set_meta("flinch",.31)
		g.art.react(person,id)
		g.game_interface.overheard(name_tag,GIVE_IN[(id+wins)%GIVE_IN.size()],person)
		_drop(g,person,id)
		g.pursuit.incident(g,1.13,person.position,"STREET FIGHT",true)
	_release()

func _contact(g:Node3D,gas:=false)->void:
	var p:=rival
	var perfect:=counter>0.
	if festival and not perfect and g.midway.fight.shielding():
		_pop(g,p.position,"CLANG!",Press.PAPER)
		g.sound.events.cue(&"tray",p.position,-13.3,1.07 if left else .908)
		return
	var amount:=1
	if gas:amount=4 if combo>0. and streak>=2 else 1
	elif power:amount=3 if perfect else 2
	elif perfect or (streak>=2 and combo>0.):amount=2
	strength=maxi(0,strength-amount)
	streak+=1
	combo=.89
	counter=0.
	stagger=.42 if gas else .26
	heel=1.3 if gas else .43
	if not gas:g.sound.street.cue(&"slap",-10.,1.24 if left else .92)
	if festival:
		g.midway.fight.landed(gas,perfect,power)
	elif p!=challenger:
		g.pursuit.incident(g,.145*amount,p.position,"STREET FIGHT")
		if amount>=2:
			g.camera_shake=maxf(g.camera_shake,.115)
			reeling=.35
			heel=2.25
			stagger=.4
	if strength<=0:
		_winner(g,gas)
		return
	_pop(g,p.position,"PHRRRT!" if gas else "COUNTER!" if perfect else "HAYMAKER!" if power else ["BAP!","BOFF!","POW!"][mini(2,streak-1)],Press.MANGO)

func toot(g:Node3D,jump:bool)->void:
	if rival and not jump and _eligible(g,rival) and _close(g,rival,2.85):
		var dir:Vector3=rival.position-g.player.position
		g.player.rotation.y=atan2(dir.x,dir.z)
		_contact(g,true)

func _answer(g:Node3D)->void:
	if duck>.06:
		counter=.73
		_pop(g,g.player.position,"SLIPPED!",Press.MINT)
	elif not _close(g,rival,1.45) or g.jump_height>.14:
		_pop(g,g.player.position,"WHOOSH",Press.PAPER)
	elif block:
		counter=.68 if held<.38 else .18
		_pop(g,g.player.position,"PARRY!" if held<.38 else "BLOCK",Press.MINT)
		g.sound.street.cue(&"slap",-14.,1.65)
	else:
		hurt=.43
		stamina-=1
		combo=0.
		streak=0
		g.sound.street.cue(&"slap",-11.,.81)
		_pop(g,g.player.position,"OOF!",Color("ff7584"))
		if stamina<=0:
			if festival and g.midway.fight.second_wind():
				stamina=1
				_pop(g,g.player.position,"SECOND WIND!",Press.MINT)
				return
			losses+=1
			tired=1.9
			result="WINDED   •   Catch your breath"
			g.gas=maxf(0.,g.gas-12.)
			g.sound.street.cue(&"bell",-12.,.82)
			_release()

func tick(g:Node3D,dt:float)->void:
	if droptime>.0:_cash(g,dt)
	duck=maxf(.0,duck-dt)
	recover=maxf(.0,recover-dt)
	reeling=maxf(.0,reeling-dt)
	sway=side_step*sin(PI*duck/.38)
	tag_timer=maxf(0.,tag_timer-dt)
	tired=maxf(0.,tired-dt)
	hurt=maxf(0.,hurt-dt)
	stagger=maxf(0.,stagger-dt)
	counter=maxf(0.,counter-dt)
	combo=maxf(0.,combo-dt)
	if combo<=0.:streak=0
	if g.current_car or g.wedding.active or (rival and (not _eligible(g,rival) or rival.position.distance_squared_to(g.player.position)>6.5*6.5)):
		if rival or card.visible or queued>0. or swing>0. or ready>0.:reset()
		return
	if queued>0. and swing<=0. and tired<=0. and (not block or (rival and not challenger)) and duck<.12 and hurt<.2 and _can(g):
		queued=0.
		if not rival:
			var p:=_find(g)
			if p:_engage(g,p)
			elif not challenger:g.street_guide.missed(g)
		power=block and rival!=null and challenger==null
		if power:block=false
		swing=.635 if power else .386
		left=not left
		g.sound.street.cue(&"swish",-17.,1.25 if left else 1.)
	queued=maxf(0.,queued-dt)
	var previous:=swing
	swing=maxf(0.,swing-dt)
	glove=smoothstep(.0,.225,swing)*(1.-smoothstep(.264,.386,swing))
	windup=smoothstep(.27,.335,swing)*(1.-smoothstep(.335,.386,swing))
	if power:
		windup=smoothstep(.235,.37,swing)*(1.-smoothstep(.4,.635,swing))
		glove=smoothstep(.045,.218,swing)*(1.-smoothstep(.235,.36,swing))
		if swing<=.0:power=false
	ready=move_toward(ready,float(rival!=null or swing>0. or block),dt*9.)
	if rival:
		_round(g,dt)
		if rival and previous>.23 and swing<=.23 and _close(g,rival,1.41):_contact(g)
	_show(g)

func _advance_player(g:Node3D, motion:Vector3)->void:
	g.player.position=g._player_walk(g.player.position,motion)

func _advance_rival(g:Node3D, motion:Vector3)->void:
	rival.position=g._pedestrian_step(rival.position,motion,rival)

func _round(g:Node3D,dt:float)->void:
	var line:Vector3=rival.position-g.player.position
	var distance:=line.length()
	var dir:=line.normalized()
	var yaw:=atan2(-line.x,-line.z)
	if duck>0.:
		_advance_player(g,dir.cross(Vector3.UP)*dt*3.1*sway)
	if (swing>0. or block or duck>0.) and g.fart_cooldown<.28:
		g.player.rotation.y=lerp_angle(g.player.rotation.y,yaw,minf(1.,dt*27.))
	# Integrate only the part of this frame before contact. A short
	# lead step closes the gap without adding reach to the punch.
	var stride:=minf(swing+dt,.386)-maxf(swing,.23)
	if stride>.0 and distance>.86 and _close(g,rival,2.27 if festival else REACH+.08):
		var stride_speed:=lerpf(4.24,5.82,smoothstep(1.69,REACH,distance))
		_advance_player(g,dir*minf(stride*stride_speed,distance-.82))
	rival.rotation.y=lerp_angle(rival.rotation.y,yaw+PI,minf(1.,dt*19.))
	var speed:=minf(3.2,(distance-.85)*5.)
	if stagger>0.:
		speed=-heel
	elif waiting<.18:speed=minf(speed,.54)
	var start := rival.position
	if absf(speed)>.08:
		_advance_rival(g,-dir*dt*speed)
	var pace := start.distance_to(rival.position)*signf(speed)/maxf(dt,.001)
	g.art.animate(rival,.8 if absf(pace)>1.95 else (.4 if absf(pace)>.22 else 0.),pace)
	pose.age+=dt
	pose.off_balance=smoothstep(0.,.24,stagger)+.43*smoothstep(.0,.35,reeling)
	pose.pull=smoothstep(.04,.22,waiting)*(1.-smoothstep(.34,.58,waiting))
	pose.throw_arm=smoothstep(-.24,-.045,waiting)*(1.-smoothstep(-.015,.137,waiting))
	if waiting<=-.28:
		waiting=1.04 if rival==challenger else 1.49
		if festival:
			flurry+=1
			waiting=g.midway.fight.next_delay(flurry)
	if stagger>.16 and waiting<.22:return
	var before:=waiting
	waiting-=dt
	if before>0. and waiting<=0.:_answer(g)
