extends Node3D

const Fittings:=preload("res://scripts/premises.gd")
const T:=preload("res://scripts/air_type.gd")
const PLATES:={0:"Smoked cheddar",1:"Cabbage slaw",2:"Double bean wrap",3:"Truffle shuffle",7:"Pastrami on rye",8:"Puff pastry",10:"Air biscuit",14:"Chef’s choice",18:"Blast burrito",21:"Split pea soup",23:"Bean salad",26:"Thunder bowl",27:"Espresso",32:"Rose tea",40:"Malted milkshake"}
const HOSTS:=[1,3,8,0,2,5,6,7,4,9,10,11]
const MAX_ROOMS:=14
const HALL:=1<<17
const Relief:=preload("res://scripts/relief.gd")
var leaf:MeshInstance3D
var layers_before:={}
var street_mask:=0

# The street, door preview and interior share a world. Give the main
# camera only the room and the player's outfit while the door is shut.
const CLOSED:=Transform3D(Basis.IDENTITY,Vector3(-.81,.15,4.006))

func enter_room(s:RefCounted)->void:
	leaf.transform=CLOSED
	var g:Node3D=s.g
	street_mask=g.camera.cull_mask
	for item:GeometryInstance3D in g.player.find_children("*","GeometryInstance3D",true,false):
		layers_before[item]=item.layers
		item.layers=HALL
	g.camera.cull_mask=HALL
	leaf.show()

func leave_room(s:RefCounted)->void:
	for item in layers_before:
		if is_instance_valid(item):item.layers=layers_before[item]
	layers_before.clear()
	s.g.camera.cull_mask=street_mask
	leaf.hide()

func preview_only(s:RefCounted)->void:
	s.g.camera.cull_mask &= ~HALL

func _isolate(node:Node)->void:
	if node is VisualInstance3D:node.layers=HALL
	if node is Light3D:node.light_cull_mask=HALL
	for child in node.get_children():_isolate(child)
var sets:={}
var recent:Array[int]=[]
var space:Dictionary
var fixtures:Array[OmniLight3D]=[]
var model:MeshInstance3D
var finish:ShaderMaterial
var visitor:Node3D
var hosts:={}
var store_name:Label3D
var subhead:Label3D
var exit_label:Label3D
var panel:Panel
var headline:Label
var sign:Label
var quip:Label
var seconds:=.0
var style:=""
var specialty:=""
const Indies:=preload("res://scripts/independents.gd")
var mood:=.0
var prepared:=false
var is_home:=false

func setup(s:RefCounted)->void:
	name="WalkableInteriors"
	hide()
	s.g.add_child(self)
	panel=T.frame(s.overlay,Rect2(35,34,473,131),Color("081025ec"),12,1,Color("e4efcb44"))
	headline=T.label(panel,"",Rect2(20,11,437,23),16,T.MINT,T.BOLD)
	sign=T.label(panel,"",Rect2(20,34,437,43),37,T.PAPER,T.HEAD)
	quip=T.label(panel,"",Rect2(20,78,434,48),16,T.PAPER,T.BODY)
	quip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel.hide()

func _letters(pos:Vector3)->Label3D:
	var text:=Label3D.new()
	text.position=pos
	text.font=T.NARROW
	text.font_size=108
	text.modulate=T.PAPER
	text.outline_size=0
	text.double_sided=false
	text.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	add_child(text)
	return text

func _build()->void:
	prepared=true
	model=MeshInstance3D.new()
	finish=ShaderMaterial.new()
	finish.shader=preload("res://scripts/room_finish.gdshader")
	preload("res://scripts/interior_finishes.gd").dress(finish)
	finish.set_shader_parameter("branch",true)
	model.material_override=finish
	add_child(model)
	store_name=_letters(Vector3(0,2.527,-3.683))
	subhead=_letters(Vector3(0,2.11,-3.691))
	subhead.pixel_size=.0017
	exit_label=_letters(Vector3(0,2.48,3.869))
	exit_label.rotation.y=PI
	exit_label.text="←  EXIT"
	exit_label.pixel_size=.00171
	for i in 4:
		var bulb:=OmniLight3D.new()
		bulb.position=Vector3(-2.08 if i%2 else 2.08,2.706,-1.709 if i<2 else 1.726)
		bulb.light_color=Color("ffead1") if i<2 else Color("d6eaff")
		bulb.light_energy=1.27
		bulb.omni_range=5.08
		bulb.light_specular=.318
		add_child(bulb)
		fixtures.append(bulb)
	var key:=OmniLight3D.new()
	key.position=Vector3(0,2.438,-.381)
	key.light_energy=1.17
	key.light_color=Color("fff2d8")
	key.omni_range=3.42
	add_child(key)
	_isolate(self)

func stock(s:RefCounted,f:Dictionary)->void:
	if not prepared:
		_build()
		leaf=MeshInstance3D.new()
		s.g.city.shopfronts.entrances.mount(leaf)
		leaf.transform=CLOSED
		leaf.layers=HALL
		leaf.hide()
		add_child(leaf)
	s.g.city.shopfronts.entrances.tenant(leaf,f)
	preview_only(s)
	var code:int=f.serial
	if sets.has(code):recent.erase(code)
	else:
		var props:=Fittings.new()
		props.fit_out(f)
		sets[code]={"mesh":props.bake(),"desk":Vector3(props.desk_x,0,props.desk_z),"limits":props.obstacles,"heights":props.heights,"tone":props.tone,"lamp":props.lamp_hue,"power":props.watts}
		if recent.size()==MAX_ROOMS:sets.erase(recent.pop_front())
	recent.append(code)
	space=sets[code]
	style=Fittings.theme(f.id)
	preload("res://scripts/interior_finishes.gd").tune(finish,code,space.tone)
	preload("res://scripts/interior_finishes.gd").contacts(finish,space.limits)
	is_home=style=="house"
	model.mesh=space.mesh
	for i in fixtures.size():
		fixtures[i].light_color=space.lamp if i<2 else space.lamp.lerp(Color("dfeaff"),.58)
		fixtures[i].light_energy=space.power
	var out:Vector3=f.normal
	var landing:Vector3=f.edge+Vector3.UP.cross(out)*f.shift
	landing.y=Relief.ground(landing)
	transform=Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)),landing-out*4.)
	store_name.text=f.title.to_upper()
	store_name.pixel_size=minf(.00426,5.43/maxf(1.,T.NARROW.get_string_size(store_name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,108).x))
	subhead.text=f.trade.to_upper()
	store_name.visible=not is_home
	subhead.visible=not is_home
	if visitor:visitor.hide()
	var id:int=HOSTS[f.variant%HOSTS.size()]
	if not hosts.has(id):
		visitor=Node3D.new()
		add_child(visitor)
		s.g.art.person(visitor,space.tone,id)
		s.g.art.pause_when_hidden(visitor)
		_isolate(visitor)
		hosts[id]=visitor
	visitor=hosts[id]
	visitor.position=Vector3(.14,.15,-1.44) if is_home else space.desk-Vector3.BACK*.878+Vector3.UP*.15
	visitor.rotation.y=PI
	visitor.get_meta("clothing").set_shader_parameter("jacket",space.tone)
	visitor.show()
	seconds=.0
	mood=.0
	headline.text=f.trade.to_upper()+"     /     "+("VISITING" if is_home else "OPEN")
	sign.text=store_name.text
	T.fit(sign,37,427.)
	specialty=f.line if f.id>=Indies.FIRST or f.zone=="office" else ""
	quip.text="The roaches just put a down payment on the place. Please get them out!" if is_home and f.title==s.Book.INFO.pest.place else f.line
	show()

func close()->void:
	panel.hide()
	hide()

func _walk(p:Vector3,delta:Vector3)->Vector3:
	var at:=Vector2(p.x,p.z)
	for axis in 2:
		var dest:=at
		dest[axis]+=delta.x if axis==0 else delta.z
		dest.x=clampf(dest.x,-3.972,3.972)
		dest.y=clampf(dest.y,-3.444,3.718 if absf(dest.x)<.74 else 3.574)
		var blocked:=false
		for bounds:Rect2 in space.limits:
			if bounds.grow(.292).has_point(dest):
				blocked=true
				break
		if Vector2(visitor.position.x,visitor.position.z).distance_squared_to(dest)<.568*.568:blocked=true
		if not blocked:at=dest
	return Vector3(at.x,0,at.y)

func step(s:RefCounted,input:Vector2,dt:float,pace:float)->void:
	var g:Node3D=s.g
	var motion:=Vector3(input.x,0,input.y)*dt*pace
	var prev:Vector3=s.on_floor
	var n:=maxi(1,ceili(motion.length()/.105))
	for i in n:s.on_floor=_walk(s.on_floor,motion/n)
	if s.on_floor.z>3.68 and input.y>.08 and absf(s.on_floor.x)<.709:
		s.leave()
		return
	if motion.length_squared()>.000001:
		g.player.rotation.y=lerp_angle(g.player.rotation.y,rotation.y+atan2(-input.x,-input.y),minf(1.,dt*14.))
	g.runner.resolve(motion,s.on_floor-prev,.144,maxf(dt,.0001))
	g.art.animate(g.player,g.runner.speed/g.runner.RUN)
	g.player.get_meta("cartoon_hero").position.y=.144
	if g.runner.contact:g.footstep_audio.contact(1,g.runner.speed,g.runner.left,.0)
	g.player.position=transform*s.on_floor

func _camera(s:RefCounted)->void:
	var target:Vector3=s.on_floor+Vector3.UP*1.37
	var boom:=Vector3(.42,.649,2.627).rotated(Vector3.RIGHT,-s.peek).rotated(Vector3.UP,s.turn)
	var fraction:=1.
	for i in 3:
		if absf(boom[i])<.0001:continue
		var bound:float=Vector3(4.088,2.71,3.711)[i] if boom[i]>0. else Vector3(-4.088,.587,-3.58)[i]
		fraction=minf(fraction,(bound-target[i])/boom[i])
	for i in space.limits.size():
		if minf(target.y,target.y+boom.y*fraction)>space.heights[i]+.14:continue
		var r:Rect2=space.limits[i].grow(.172)
		var box:=AABB(Vector3(r.position.x,0,r.position.y),Vector3(r.size.x,space.heights[i]+.21,r.size.y))
		var hit=box.intersects_segment(target,target+boom*fraction)
		if hit!=null:fraction=minf(fraction,maxf(.0,target.distance_to(hit)/boom.length()-.035))
	var first:=fraction<.374
	var eye:Vector3=s.on_floor+Vector3.UP*1.624 if first else target+boom*fraction
	var ray:=Vector3.FORWARD.rotated(Vector3.RIGHT,-s.peek-.14).rotated(Vector3.UP,s.turn)
	if not first:ray=(target+ray*.98-eye).normalized()
	s.g.player.visible=not first
	s.g.camera.fov=69.
	s.g.camera.transform=transform*Transform3D(Basis.IDENTITY,eye).looking_at(eye+ray)

func ready_at(s:RefCounted)->bool:
	return s.on_floor.distance_to(visitor.position)<2.159 if is_home else absf(s.on_floor.x-space.desk.x)<1.879 and absf(s.on_floor.z-space.desk.z)<1.662

func _pest_house(s:RefCounted)->bool:
	return s.active.title==s.Book.INFO.pest.place

func tick(s:RefCounted,dt:float)->void:
	var g:Node3D=s.g
	if s.home.music_open:
		if s.home.deck.visible:return
		s.home._return_record()
	seconds+=dt
	mood=maxf(0.,mood-dt)
	panel.visible=not s.counter.visible
	s.entry_delay=maxf(.0,s.entry_delay-dt)
	s.delay=maxf(.0,s.delay-dt)
	if s.counter.visible:
		var y:float=g.axis(JOY_AXIS_LEFT_Y)
		if absf(y)>.56 and s.delay<=.0:
			s.scroll(signi(roundi(y)))
			s.delay=.19
		s.footer.text="D-pad   Browse      A   Select      B   Back" if g.using_pad else "↑ ↓   Browse      Enter   Select      Esc   Back"
		if s.duty>0.:
			s.duty=maxf(.0,s.duty-dt)
			s.feedback.text="Helping out…    %.1f s"%s.duty
			if s.duty==0.:
				if g.wallet.award("Neighborhood shift",12,"",true):s._refresh("You earned $12 and a packet if you had room.")
				else:s._refresh(g.wallet.error)
		var at:Vector3=visitor.position+Vector3.UP*1.223
		var eye:=at+Vector3(.61,.392,2.377)
		var preview:bool=s.catalog[s.current][0] in ["shirt","hat","shades"]
		g.player.visible=preview
		if preview:
			g.player.rotation.y=rotation.y+PI+.163
			at=s.on_floor+Vector3.UP*(1.515 if s.catalog[s.current][0]!="shirt" else 1.235)
			eye=at+Vector3(.249,.098,1.397)
			at.x-=.429
		g.camera.fov=45.
		g.camera.transform=transform*Transform3D(Basis.IDENTITY,eye).looking_at(at+Vector3(.97 if preview else 1.044,.0,0))
		return
	s._orbit(dt)
	step(s,s.axes().rotated(-s.turn) if s.entry_delay<=.0 else Vector2.ZERO,dt,3.23)
	if not s.inside:return
	var d:Vector3=s.on_floor-visitor.position
	visitor.rotation.y=PI+clampf(atan2(d.x,maxf(.03,d.z)),-1.1,1.1)+.21*minf(mood,1.)
	_camera(s)
	var act:="Y" if g.using_pad else "E"
	var walk:="Left stick" if g.using_pad else "WASD"
	var how:=act+"   "+("Say hello" if is_home else "At the counter") if ready_at(s) else walk+"   Explore"
	if is_home and _pest_house(s):how=act+"   Pest in Peace" if ready_at(s) else walk+"   Visit the host for pest control"
	s.footer.text=how+"     /     "+("RB   Fart      R   Look      B   Leave" if g.using_pad else "F   Fart      Mouse   Look      Esc   Leave")

func interact(s:RefCounted)->void:
	if not ready_at(s):return
	if is_home and _pest_house(s):
		s.menu()
		return
	if is_home:
		s.g.sound.cue(true)
		quip.text="My house, my rules. If you’re going to toot, at least do it in tune." if mood<=0. else "You can let yourself out. Leave the windows open."
		s.g.sound.voices.nearby(s.g,"HOST",quip.text,visitor)
		return
	s.menu()

func offers(s:RefCounted)->void:
	var f:Dictionary=s.active
	s.category.text=f.trade.to_upper()
	if is_home and _pest_house(s):
		s._jobs(["pest"])
		return
	s.catalog=[["talk",0,0,"Meet the team" if f.zone=="office" else "Chat with the clerk"]]
	var dish:String=PLATES.get(f.id,"")
	if f.id>=Indies.FIRST:
		var row:Array=Indies.SHOPS[f.id-Indies.FIRST]
		if row.size()>4:dish=row[4]
	if dish!="":
		s.catalog.append(["meal",0,5,dish])
		s.catalog.append(["meal",1,12,"House special"])
		s.catalog.append(["meal",3,7,"Bean paste packet"])
	elif style=="fashion":
		# Specialist shops carry a subset. The downtown fitting room carries the range.
		for piece:Array in s.wardrobe.stock_for_lead():
			if piece[0]=={4:"shirt",5:"hat",17:"shades",19:"shirt"}[f.id]:s.catalog.append(piece)
	elif style=="vinyl":s.catalog.append(["listen",0,0,"Browse the collection"])
	elif f.id==13:
		for i in [1,2,3]:s.catalog.append(["blaster",i,s.g.pranks.PRICES[i],s.g.pranks.TITLE[i]])
	s.catalog.append(["work",0,0,"Help out for a shift"])

func chat()->String:
	if specialty!="":
		var replies:=["I’ll give you a reference. Just don’t sit down during the interview.","We had a staff meeting about you. Outdoors.","You can start right now. We pay extra if you bring a fan.","We’re hiring. The last guy went out for air in May."]
		return replies[abs(specialty.hash())%replies.size()]
	match style:
		"vinyl":return "Try the live album. You can hear the exact moment the front row moves back."
		"hotel":return "The room has a sea breeze. If it smells like egg, that’s the previous guest."
		"police":return "The suspect fled on foot. His smell is still here answering questions."
		"bakery":return "Those little holes in the bread? That’s yeast. The big one was Dennis."
		"garage":return "We put it on the lift and found the leak. You can get out of the car now."
		"market":return "The beans are two for one. We make our money on the scented candles."
		"fashion":return "We can take the waist in, but from the sound of it you need to let it out."
		"film":return "Quiet on set! Whoever did that, come see me. Our sound guy just quit."
		"plant":return "That red button vents the entire island. How did you do that with no hands?"
		"mill":return "We tried carbon copies. All we got was a second pair of ruined pants."
		"beacon":return "Do two short blasts if you see a boat. One long one means we’ve had lunch."
		"perfume":return "The samples go on your wrist. Whatever you’ve got on now is coming from lower down."
		"post":return "Please stop putting air holes in the box. We know what you put in there."
		"office":return "I’ve added a minute of silence to the agenda. Let’s try that again."
		"library":return "You can borrow a book for two weeks. That sound is overdue for an apology."
		_:return "The waiter asked if you wanted a little more thyme. I told him it was too late."

func toot(s:RefCounted)->void:
	if mood>2.:return
	s.g.sound.let_rip(s.g,false)
	mood=2.68
	quip.text=["I’m writing down the time. If the wallpaper peels, I’ll know why.","The door opens both ways. Could you aim for it?","You made the little bell over the door ring.","You know we can hear you, right?"][s.active.variant%4]
	s.g.sound.voices.nearby(s.g,"HOST",quip.text,visitor)
