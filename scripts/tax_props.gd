extends Node3D

# Scenery for the heist. Built once on entering the campaign. No scene
# loading, mesh baking or timers are required to change a checkpoint.
const Press:=preload("res://scripts/press.gd")
const Relief:=preload("res://scripts/relief.gd")
const BLACK:=Color("192134")
const GOLD:=Color("ffb51b")
const CORAL:=Color("ff3a64")
const MINT:=Color("31ffcf")
const CREAM:=Color("fff0be")
var finishes:Dictionary={}
var cube:=BoxMesh.new()
var drum:=CylinderMesh.new()
var ticker:Label3D
var paper:Node3D
var stand:Node3D
var tape:Node3D
var reels:Array[Node3D]=[]
var tolls:Array[Node3D]=[]
var signs:Array[Label3D]=[]
var antennas:Array[Node3D]=[]
var speaker:Node3D
var ticket:Node3D
var marker:Node3D
var arrow:Label3D
var banner:Label3D
var tape_dock:Vector3
var shower:MultiMeshInstance3D
var money:MultiMesh
var release:=-1.
var elapsed:=0.

func _anchor(parent:Node3D,at:Vector3)->Node3D:
	var n:=Node3D.new()
	n.position=at
	parent.add_child(n)
	return n

func _at(p:Vector3)->Vector3:
	return p+Vector3.UP*Relief.ground(p)

func _coat(color:Color,light:bool)->StandardMaterial3D:
	var key:=color.to_rgba32()+int(light)*4294967296
	if not finishes.has(key):
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=color
		mat.metallic=.27
		mat.roughness=.31
		if light:
			mat.emission_enabled=true
			mat.emission=color
			mat.emission_energy_multiplier=1.24
		finishes[key]=mat
	return finishes[key]

func _shape(parent:Node3D,at:Vector3,size:Vector3,tint:Color,light:=false,round_piece:=false)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=drum if round_piece else cube
	n.material_override=_coat(tint,light)
	n.scale=size
	n.position=at
	n.visibility_range_end=132. if size.length()>1.5 else 72. if size.length()>.305 else 28.
	n.visibility_range_end_margin=3.
	if light or size.length()<.52:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _words(parent:Node3D,words:String,at:Vector3,scale_px:float,tint:Color)->Label3D:
	var label:=Label3D.new()
	label.font=Press.typeface(true)
	label.text=words
	label.font_size=52
	label.outline_size=5
	label.outline_modulate=BLACK
	label.modulate=tint
	label.pixel_size=scale_px
	label.position=at
	label.visibility_range_end=97. if scale_px>.005 else 37.
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)
	return label

func _meter(at:Vector3)->void:
	stand=preload("res://scripts/billing_meter.gd").new()
	add_child(stand)
	stand.build(at)
	paper=stand.paper
	ticker=stand.ticker

func _scanner(at:Vector3,id:int)->void:
	var frame:=_anchor(self,_at(at))
	frame.rotation.y=-PI*.5
	for d in [-1,1]:
		var x:float=4.44*d
		_shape(frame,Vector3(x,2,0),Vector3(.18,4.,.33),BLACK)
		_shape(frame,Vector3(x,2,.176),Vector3(.085,3.85,.04),CORAL,true)
		for i in 3:
			_shape(frame,Vector3(x,1.32+i*.49,.19),Vector3(.271,.18,.045),GOLD,true).rotation.z=d*.41
	_shape(frame,Vector3(0,4.22,0),Vector3(9.11,.57,.4),BLACK)
	_shape(frame,Vector3(0,3.94,.212),Vector3(8.85,.045,.031),MINT,true)
	for side in [-1,1]:
		_shape(frame,Vector3(side*3.46,4.2,.221),Vector3(1.72,.41,.08),GOLD,true)
		_words(frame,"PU PAY",Vector3(side*3.46,4.2,.271),.0061,BLACK)
	signs.append(_words(frame,"TOLL  0%d    /    GAS ONLY"%(id+1),Vector3(0,4.22,.23),.0078,CREAM))
	tolls.append(frame)

func _cassette()->void:
	tape=_anchor(self,Vector3.ZERO)
	_shape(tape,Vector3.ZERO,Vector3(1.1,.659,.139),GOLD)
	_shape(tape,Vector3(0,.042,.071),Vector3(1.,.455,.034),CREAM)
	_shape(tape,Vector3(0,0,.096),Vector3(.792,.177,.032),BLACK)
	_words(tape,"A    •    MUNICIPAL  WIND    /    001",Vector3(0,.183,.095),.00119,BLACK)
	_shape(tape,Vector3(0,-.23,.083),Vector3(.74,.13,.037),GOLD)
	for d in [-1.,1.]:
		var reel:=_anchor(tape,Vector3(.254*d,0,.116))
		reels.append(reel)
		_shape(reel,Vector3.ZERO,Vector3(.161,.026,.161),CREAM,false,true).rotation.x=PI*.5
		_shape(reel,Vector3(0,0,.018),Vector3(.091,.021,.091),BLACK,false,true).rotation.x=PI*.5
		for i in 3:_shape(reel,Vector3(0,0,.03),Vector3(.122,.013,.006),CREAM).rotation.z=i*PI/3.
		for y:float in [-.284,.284]:
			_shape(tape,Vector3(.498*d,y,.078),Vector3(.028,.023,.028),BLACK,false,true).rotation.x=PI*.5

func _mast(at:Vector3,final:bool)->void:
	var site:=_anchor(self,_at(at))
	var tower:=_anchor(site,Vector3.ZERO)
	var h:=11. if final else 5.1
	for i in 4:
		var x:=.27 if i%2 else -.27
		var z:=.27 if i>=2 else -.27
		_shape(tower,Vector3(x,h*.5,z),Vector3(.076,h,.076),CORAL)
		var stripes:=int(h*.58)
		for j in stripes:
			_shape(tower,Vector3(x,(j+.5)*h/stripes,z),Vector3(.084,.48,.084),CREAM)
		for j in int(h):
			if i>1:continue
			_shape(tower,Vector3(0,j+.5,x),Vector3(.064,1.14,.05),CORAL).rotation.z=.5 if j%2 else -.5
	_shape(tower,Vector3(0,h+.117,0),Vector3(.23,.31,.23),CORAL,true,true)
	for i in 3:
		_shape(tower,Vector3(0,h-.27-i*.46,0),Vector3(1.81-i*.355,.076,.1),MINT,true)
	for d in [-1.,1.]:
		var board:=_anchor(tower,Vector3(0,2.57,0))
		board.rotation.y=d*PI*.5
		_shape(board,Vector3(0,0,.336),Vector3(2.24,.86,.12),BLACK)
		_shape(board,Vector3(0,-.417,.411),Vector3(2.21,.054,.041),CORAL,true)
		_words(board,"97.3 FM",Vector3(0,.0,.413),.0121,CREAM)
	if final:
		speaker=site
		tower.rotation.y=PI*.5
		_shape(site,Vector3(0,.54,.69),Vector3(1.62,1.08,.63),BLACK)
		_shape(site,Vector3(0,.59,1.013),Vector3(1.43,.87,.043),GOLD)
		_shape(site,Vector3(0,.58,1.044),Vector3(1.192,.759,.039),BLACK)
		banner=_words(site,"INSERT TAPE",Vector3(0,1.87,.44),.00453,CREAM)
		tape_dock=site.position+Vector3(0,.58,1.112)
		ticket=_anchor(site,Vector3(0,0,2.53))
		_shape(ticket,Vector3(0,.065,0),Vector3(2.38,.13,2.38),BLACK,false,true)
		_shape(ticket,Vector3(0,.146,0),Vector3(2.17,.08,2.17),GOLD,true,true)
		_shape(ticket,Vector3(0,.232,0),Vector3(1.93,.14,1.93),CORAL,false,true)
		_words(ticket,"ON AIR",Vector3(0,.31,0),.009,CREAM).rotation.x=-PI*.5
	else:antennas.append(site)

func _refunds()->void:
	# A single instanced shower of paper receipts. No particle nodes or
	# scattered physics bodies to keep the city busy after the ending.
	money=MultiMesh.new()
	money.transform_format=MultiMesh.TRANSFORM_3D
	money.use_colors=true
	var per:=BoxMesh.new()
	per.size=Vector3(.174,.002,.077)
	var ink:=StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo=true
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	per.material=ink
	money.mesh=per
	money.instance_count=212
	shower=MultiMeshInstance3D.new()
	shower.multimesh=money
	shower.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower.custom_aabb=AABB(Vector3(-14,-1,-14),Vector3(28,19,28))
	for i in money.instance_count:money.set_instance_color(i,[CREAM,MINT,Color("ffc1ae"),GOLD][i%4])
	shower.hide()
	add_child(shower)

func burst(point:Vector3)->void:
	shower.position=_at(point)
	release=0.
	shower.show()

func _drift(dt:float)->void:
	release+=dt
	if release>7.4:
		release=-1.
		shower.hide()
		return
	for i in money.instance_count:
		var turn:=i*2.39996
		var t:=maxf(0.,release-.015*(i%31))
		var speed:=2.1+3.5*fposmod(i*.473,1.)
		var progress:=1.-exp(-t*1.55)
		var y:=(.52+progress*(i%9+4.0)-t*2.23)
		var flat:=Vector3(cos(turn),0,sin(turn))*speed*progress
		flat+=Vector3(sin(turn+t*1.5)*t*.34+.26*t, maxf(.14,y),cos(turn+t*1.3)*t*.21)
		money.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(t*3.+i,turn+t,t*2.3)).scaled(Vector3.ONE*maxf(.0001,smoothstep(0.,.51,y))),flat))

func build(story:RefCounted)->void:
	cube.size=Vector3.ONE
	drum.height=1.
	drum.radial_segments=20
	drum.rings=1
	_meter(story.METER)
	for i in story.GATES.size():_scanner(story.GATES[i],i)
	_cassette()
	for i in story.DIALS.size():
		_mast(story.DIALS[i]+Vector3(0,0,4.66),false)
	_mast(story.STATION,true)
	_refunds()
	marker=_anchor(self,Vector3.ZERO)
	arrow=_words(marker,"▼",Vector3.ZERO,.0097,MINT)
	arrow.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	arrow.visibility_range_end=145.
	arrow.outline_size=9
	for c:Node3D in [speaker,marker,tape]:c.hide()
	for c in tolls+antennas:c.hide()

func configure(story:RefCounted)->void:
	for i in tolls.size():
		tolls[i].visible=story.stage<=3
		signs[i].text="OUT OF ORDER" if story.stage>1 else "TOLL  0%d    /    GAS ONLY"%(i+1)
		signs[i].modulate=CREAM
	for site in antennas:site.visible=story.stage>=4
	ticker.text="SNIFF HERE" if story.stage==0 else "$39.99"
	stand.light(story.stage>0)
	paper.visible=story.stage>0
	paper.scale.y=.01
	speaker.visible=story.stage>=4
	tape.visible=story.stage>=2
	ticket.visible=story.stage==5
	banner.text="INSERT TAPE" if story.stage<5 else "LIVE  •  97.3 FM"
	banner.modulate=MINT
	release=-1.
	shower.hide()

func animate(story:RefCounted,dt:float)->void:
	elapsed+=dt
	if release>=0.:_drift(dt)
	if paper.visible:paper.scale.y=move_toward(paper.scale.y,1.,dt*2.)
	var pin:Vector3=story.target
	marker.visible=pin.is_finite() and (story.stage!=1 or story.g.current_car!=story.truck) and not story.g.boxing.rival
	if marker.visible:
		marker.position=_at(pin)+Vector3.UP*((3.18 if story.stage==2 else 1.32 if story.stage==5 else 2.55)+.119*sin(elapsed*4.))
	if tape.visible:
		for r in reels:r.rotation.z=-elapsed*2.1
		if story.stage==2:
			tape.position=_at(story.RING)+Vector3(.0,2.33+.054*sin(elapsed*3.),-.58)
			tape.rotation=Vector3(.0,.44*sin(elapsed),.0)
		elif story.stage<5:
			var carrier:Node3D=story.truck
			tape.transform=carrier.transform*Transform3D(Basis.from_euler(Vector3(-.115,0.,0.)),Vector3(0.,1.56,1.81))
			tape.position.y+=Relief.ground(carrier.position)
		else:
			tape.position=tape_dock
			tape.rotation=Vector3.ZERO
	if ticket.visible:ticket.position.y=0.015*cos(elapsed*7.)
