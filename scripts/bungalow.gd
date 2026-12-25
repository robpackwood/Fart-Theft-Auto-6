extends Node3D

const T:=preload("res://scripts/air_type.gd")
const Decor:=preload("res://scripts/home_furniture.gd")
const Book:=preload("res://scripts/episodes.gd")
const STOPS:=[Vector2(-3.254,-.592),Vector2(-3.748,.751),Vector2(3.429,-2.228),Vector2(1.462,-2.311)]
const NAMES:=["Sleep until ","Open wardrobe","Play records","Check the fridge"]
const BOUNDS:=[
	Rect2(-4.304,-3.615,2.126,2.529),Rect2(-5.04,-3.482,.832,.893),
	Rect2(-5.094,-.373,.828,2.033),Rect2(-1.617,-3.965,.193,3.012),
	Rect2(-1.41,-3.836,6.329,.954),Rect2(1.511,2.402,3.225,1.14),
	Rect2(2.369,.845,1.55,.791)
]
var g:Node3D
var s:RefCounted
var panel:Panel
var tag:Label
var title:Label
var guide:Label
var closet:Panel
var selection:Label
var category:Label
var collection:Label
var drape:ColorRect
var deck:Control
var lamps:Array[OmniLight3D]=[]
var awards:Array[MeshInstance3D]=[]
var owned:Array=[]
var pick:=0
var station:=-1
var notice:=.0
var note:=""
var delay:=.0
var sleep_time:=.0
var nap:=false
var listening:=false
var music_open:=false
var here:=false
var rip:=.0
var bubbles:Array[MeshInstance3D]=[]
var mist:=Vector3.ZERO

func setup(service:RefCounted)->void:
	name="HomeInterior"
	s=service
	g=service.g
	hide()
	panel=T.frame(s.overlay,Rect2(30,28,354,95),Color("081027ed"),17,1,Color("647490"))
	tag=T.label(panel,"SOUTH BREEZE     /     HOME",Rect2(21,9,320,24),16,T.MINT,T.BOLD)
	title=T.label(panel,"6 BREEZY PINES",Rect2(21,28,315,42),34,T.PAPER,T.HEAD)
	collection=T.label(panel,"",Rect2(22,63,310,23),15,T.SUN,T.BOLD)
	panel.hide()
	guide=T.label(s.overlay,"",Rect2(144,580,992,50),23,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	guide.add_theme_constant_override("outline_size",7)
	guide.add_theme_color_override("font_outline_color",Color("091121"))
	guide.hide()
	closet=T.frame(s.overlay,Rect2(754,228,472,229),Color("081027f5"),19,1,T.MINT)
	T.label(closet,"THE WALK-IN",Rect2(29,12,408,54),37,T.SUN,T.HEAD)
	category=T.label(closet,"",Rect2(28,74,410,26),17,T.MINT,T.BOLD)
	selection=T.label(closet,"",Rect2(28,96,409,52),29,T.PAPER,T.BOLD)
	T.label(closet,"Pick up more outfits at the tailor.",Rect2(28,163,410,44),19,T.PAPER,T.BODY)
	closet.hide()
	drape=ColorRect.new()
	drape.size=Vector2(1280,720)
	drape.color=T.INK
	drape.mouse_filter=Control.MOUSE_FILTER_IGNORE
	drape.hide()
	s.overlay.add_child(drape)

func _furnish()->void:
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/room_finish.gdshader")
	preload("res://scripts/interior_finishes.gd").dress(finish)
	finish.set_shader_parameter("residence",true)
	finish.set_shader_parameter("yard_view",preload("res://assets/interiors/yard.res"))
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		preload("res://scripts/surface_library.gd").glass(finish)
	preload("res://scripts/interior_finishes.gd").contacts(finish,BOUNDS)
	finish.set_shader_parameter("cover",preload("res://assets/materials/rough_linen_diff.jpg"))
	var part:=Decor.new()
	part.build()
	part.mount(self,finish)
	part._sign(self,"THE GOLDEN WINDS",Vector3(3.473,2.726,-3.625),.167,2.312,Color("ffe799"))
	part._sign(self,"BEANS",Vector3(.649,1.198,-3.226),.047,.178,T.INK)
	part._sign(self,"BEANS",Vector3(.649,1.559,-3.226),.047,.178,T.INK)
	part._sign(self,"IN CASE OF A DRAFT",Vector3(1.522,1.717,-2.896),.053,.66,T.INK)
	part._sign(self,"DO NOT DISTURB",Vector3(-3.249,2.202,-3.763),.134,1.632,T.PAPER)
	part._sign(self,"The sheets are still airing out.",Vector3(-3.249,1.993,-3.763),.093,1.979,T.SUN)
	for data in [Vector4(-3.36,2.314,.0,1.92),Vector4(2.436,2.328,.217,2.33),Vector4(.213,1.85,-2.272,.89),Vector4(-4.57,1.183,-3.037,.63)]:
		var v:Vector4=data
		var light:=OmniLight3D.new()
		light.light_color=Color("ffd9ac") if v.x<0 else Color("ffe6c0")
		light.light_energy=v.w
		light.omni_range=5.181 if v.y>2. else 2.26
		light.position=Vector3(v.x,v.y,v.z)
		light.light_specular=.29
		add_child(light)
		lamps.append(light)
	for i in 9:
		part=Decor.new()
		part.cap(Vector3.ZERO,.123,.042,Decor.GILT,Decor.STEELWORK,36,PI*.5)
		part.cap(Vector3.BACK*.044,.092,.012,Decor.AMBER,Decor.MAT,28,PI*.5)
		part.cap(Vector3.BACK*.058,.041,.012,Decor.VERMILION if i%2 else Decor.PINE,Decor.MAT,20,PI*.5)
		part._box(Vector3(0,-.152,.012),Vector3(.166,.034,.052),Decor.PALE,Decor.STEELWORK)
		awards.append(part.mount(self,finish,Vector3(3.473+(i-4)*.294,2.32,-3.628)))
	var sprite:=SphereMesh.new()
	sprite.radius=.133
	sprite.height=.266
	sprite.radial_segments=10
	sprite.rings=6
	var green:=StandardMaterial3D.new()
	green.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	green.albedo_color=Color("c4f7628d")
	for i in 12:
		var puff:=MeshInstance3D.new()
		puff.mesh=sprite
		puff.material_override=green
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		add_child(puff)
		bubbles.append(puff)

func show_room()->void:
	position=g.city.island.suburbs.home.lot.position
	if not lamps.size():_furnish()
	var count:int=g.campaign.logbook.done.size()
	for i in awards.size():awards[i].visible=count>=1+i*3
	collection.text="%d / %d jobs     •     %d gold records"%[count,Book.ORDER.size(),mini(9,(count+2)/3)]
	show()

func enter()->void:
	here=true
	deck=g.campaign.music
	panel.show()
	guide.show()
	station=-1
	notice=.0
	sleep_time=.0
	delay=.25
	s.on_floor=Vector3(0,0,2.237)
	g.player.rotation.y=.0
	g.player.position=transform*s.on_floor

func leave()->void:
	if music_open:
		deck.close()
		_return_record()
	listening=false
	here=false
	closet.hide()
	panel.hide()
	guide.hide()
	drape.hide()
	rip=.0
	for puff:MeshInstance3D in bubbles:puff.hide()

func _say(line:String,t:=2.12)->void:
	notice=t
	note=line

func _walk(motion:Vector2,dt:float)->void:
	var prev:Vector3=s.on_floor
	var delta:=Vector3(motion.x,0,motion.y).rotated(Vector3.UP,s.turn)*dt*2.877
	var at:=Vector2(prev.x,prev.z)
	var change:=Vector2(delta.x,delta.z)
	for axis in 2:
		var before:=at[axis]
		at[axis]+=change[axis]
		at=at.clamp(Vector2(-4.783,-3.54),Vector2(4.783,3.61))
		for bounds:Rect2 in BOUNDS:
			if bounds.grow(.27).has_point(at):
				at[axis]=before
				break
	if at.y>3.574 and absf(at.x)<.692 and change.y>.0:
		s.leave()
		return
	s.on_floor=Vector3(at.x,0,at.y)
	if delta.length_squared()>.000001:
		g.player.rotation.y=lerp_angle(g.player.rotation.y,atan2(-delta.x,-delta.z),minf(1.,dt*14.))
	g.runner.resolve(delta,s.on_floor-prev,.118,maxf(dt,.0001))
	g.art.animate(g.player,g.runner.speed/g.runner.RUN)
	g.player.get_meta("cartoon_hero").position.y=.118
	g.player.position=transform*s.on_floor
	if g.runner.contact:g.footstep_audio.contact(1,g.runner.speed,g.runner.left,.0)
	station=-1
	var best:=1.273
	for i in STOPS.size():
		var dist:float=at.distance_to(STOPS[i])
		if dist<best:
			station=i
			best=dist

func _camera()->void:
	var foot:Vector3=s.on_floor
	if closet.visible:
		g.player.show()
		g.camera.fov=49.
		var point:=foot+Vector3(.497,1.03,.0)
		g.camera.transform=transform*Transform3D(Basis.IDENTITY,foot+Vector3(.89,1.55,2.186)).looking_at(point)
		g.player.rotation.y=-PI+.29+sin(s.phase*1.46)*.32
		return
	var target:=foot+Vector3.UP*1.333
	var boom:=Vector3(.544,.734,2.546).rotated(Vector3.RIGHT,-s.peek).rotated(Vector3.UP,s.turn)
	var fraction:=1.
	for axis in 3:
		if absf(boom[axis])<.0001:continue
		var edge:float=Vector3(4.84,2.662,3.701)[axis] if boom[axis]>.0 else Vector3(-4.032,.682,-2.796)[axis]
		fraction=minf(fraction,(edge-target[axis])/boom[axis])
	var hit:Variant=AABB(Vector3(-1.814,.0,-3.992),Vector3(.549,3.1,3.13)).intersects_segment(target,target+boom)
	if hit!=null:fraction=minf(fraction,target.distance_to(hit)/boom.length()-.042)
	var close:=fraction<.316
	var eye:=foot+Vector3.UP*1.627 if close else target+boom*fraction
	var ray:=Vector3.FORWARD.rotated(Vector3.RIGHT,-s.peek-.158).rotated(Vector3.UP,s.turn)
	if not close:ray=(target+ray*.793-eye).normalized()
	g.player.visible=not close
	g.camera.fov=69.
	g.camera.transform=transform*Transform3D(Basis.IDENTITY,eye).looking_at(eye+ray)

func _preview(step:int)->void:
	pick=posmod(pick+step,owned.size())
	var row:Array=owned[pick]
	category.text="‹    "+row[0].to_upper()+"   %d / %d    ›"%[pick+1,owned.size()]
	selection.text=row[3]+("   ✓" if g.wallet.get_item(row[0])==row[1] else "")
	s.wardrobe.wear(row[0],row[1])
	g.sound.cue(true)

func _use()->void:
	if delay>.0:return
	delay=.196
	match station:
		0:
			sleep_time=1.833
			nap=false
			drape.show()
			drape.color.a=.0
		1:
			owned.clear()
			for row:Array in s.wardrobe.stock_for_lead():
				if g.wallet.owns(row[0],row[1]):owned.append(row)
			pick=0
			closet.show()
			_preview(0)
		2:
			deck.reparent(s.overlay,false)
			music_open=true
			deck.open()
		3:
			if g.gas>=99.99:_say("Full tank. The fridge sighs with relief.")
			elif g.wallet.packets<1:_say("Out of paste. Grab some at a food counter.")
			elif g.wallet.order(0,-1,"Bean paste"):
				g.gas=minf(100.,g.gas+g.wallet.packet_gain())
				g.sound.refill()
				_say("One chilled packet. %d left."%g.wallet.packets)
			else:_say("Couldn’t use the packet.")
		_:
			_say("Left for bed and clothes. Right for music. Fridge in the back.")

func _return_record()->void:
	deck.reparent(g.campaign.layer,false)
	music_open=false
	delay=.136

func _puff(dt:float)->void:
	if rip<=.0:return
	rip=maxf(.0,rip-dt)
	for i in bubbles.size():
		var t:=1.243-rip-i*.036
		var bubble:=bubbles[i]
		bubble.visible=t>.0 and t<.801
		if not bubble.visible:continue
		bubble.position=mist+Vector3(.23*cos(i*2.4),.139+1.31*t*t,.188*sin(i*2.4))
		bubble.scale=Vector3.ONE*sin(t*PI/.801)*(1.64+.371*sin(i*3.7))

func tick(dt:float)->void:
	if music_open:
		if deck.visible:return
		_return_record()
	dt=minf(dt,.082)
	s.phase+=dt
	delay=maxf(.0,delay-dt)
	notice=maxf(.0,notice-dt)
	if sleep_time>.0:
		sleep_time=maxf(.0,sleep_time-dt)
		drape.color.a=minf(1.,minf(1.833-sleep_time,sleep_time)*1.83)
		if not nap and sleep_time<.916:
			nap=true
			g.city.change_time()
			g.city.update_weather(g.camera,g.wind)
			if g.city.rain_sheets:g.city.rain_sheets.hide()
			g.sound.cue(true)
		if sleep_time>.0:return
		drape.hide()
		_say("You slept through three alarms. The fourth was you.")
	_puff(dt)
	if not closet.visible:
		s._orbit(dt)
		_walk(s.axes() if s.entry_delay<=.0 else Vector2.ZERO,dt)
		s.entry_delay=maxf(.0,s.entry_delay-dt)
		if not here:return
	_camera()
	var pad:bool=g.using_pad
	if closet.visible:
		guide.text="D-pad    Browse       A    Wear       B    Back" if pad else "← →    Browse       Enter    Wear       Esc    Back"
		s.footer.text="From your closet    /    No charge"
		return
	if notice>.0:guide.text=note
	elif station!=-1:
		var extra:=""
		if station==0:extra="morning" if g.city.night else "night"
		if station==3:extra="    /    %d paste packets"%g.wallet.packets
		guide.text=("[A]    " if pad else "[E]    ")+NAMES[station]+extra
	elif listening:guide.text=g.radio.current_title()
	else:guide.text="Left    Bed & closet         Back    Fridge         Right    Records"
	T.fit(guide,23,958.)
	s.footer.text="Left stick   Move     Right stick   Look      RB   Fart      B   Leave" if pad else "WASD   Move      Mouse   Look      F   Fart      Esc   Leave"

func handle(event:InputEvent)->void:
	if music_open:
		deck.handle(event)
		if not deck.visible:_return_record()
		return
	if sleep_time>.0:return
	var key:=-1
	var b:=-1
	if event is InputEventKey and event.pressed and not event.echo:key=event.keycode
	elif event is InputEventJoypadButton and event.pressed:b=event.button_index
	else:return
	var back:=key in [KEY_ESCAPE,KEY_BACKSPACE] or b in [JOY_BUTTON_B,JOY_BUTTON_START]
	var use:=key in [KEY_E,KEY_ENTER,KEY_SPACE,KEY_Q] or b in [JOY_BUTTON_A,JOY_BUTTON_X]
	if closet.visible:
		if back:
			s.wardrobe.wear()
			closet.hide()
		elif use:
			var row:Array=owned[pick]
			if g.wallet.owns(row[0],row[1]) and g.wallet.equip(row[0],row[1],0,row[3]):
				_preview(0)
		elif key in [KEY_LEFT,KEY_UP,KEY_A,KEY_W] or b in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]:_preview(-1)
		elif key in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S] or b in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN]:_preview(1)
	elif back:s.leave()
	elif key==KEY_C or b==JOY_BUTTON_RIGHT_STICK:
		s.turn=.0
		s.peek=.0
	elif key==KEY_F or b==JOY_BUTTON_RIGHT_SHOULDER:
		if rip<=.19:
			rip=1.243
			mist=to_local(g.player.global_transform*Vector3(0,.911,.264))
			g.sound.let_rip(g,false)
			_say(["An indoor voice, please.","The security deposit just got smaller.","That one counts as a roommate."][int(s.phase*1.2)%3],1.46)
	elif use:_use()
	if here and not music_open:tick(.0)
