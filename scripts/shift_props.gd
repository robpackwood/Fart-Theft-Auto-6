extends Node3D
const Parts:=preload("res://scripts/counter_fittings.gd")
const T:=preload("res://scripts/air_type.gd")
var shift:Node
var s:RefCounted
var items:={}
var bubbles:Array[MeshInstance3D]=[]
var pieces:Array[MeshInstance3D]=[]
var elapsed:=10.
var jet:=Vector3.ZERO
var origin:=Vector3.ZERO
var fan:=AudioStreamPlayer.new()
var floor_mark:MeshInstance3D
var serve_time:=.0
var final_pose:=Transform3D.IDENTITY
var delivery:MeshInstance3D
var blade:MeshInstance3D

static func moving_loads(parent:Node3D,finish:Material)->Node3D:
	var holder:=Node3D.new()
	holder.name="Tumbling"
	parent.add_child(holder)
	var part:=Parts.new()
	part.tumble()
	var load_mesh:=part.bake()
	for side:float in [-1.,1.]:
		for n in range(1,4):
			for i in 2:
				var drum:=MeshInstance3D.new()
				drum.mesh=load_mesh
				drum.material_override=finish
				drum.rotation.y=-side*PI*.5
				drum.position=Vector3(side*2.768,.541+i*.955,-1.9+n*1.59)
				holder.add_child(drum)
	return holder

func setup(host:Node)->void:
	shift=host
	s=shift.s
	add_child(fan)
	fan.stream=_loop()
	fan.volume_db=-18.
	var ring:=TorusMesh.new()
	ring.outer_radius=.446
	ring.inner_radius=.39
	ring.rings=32
	ring.ring_segments=6
	floor_mark=MeshInstance3D.new()
	floor_mark.mesh=ring
	floor_mark.material_override=_lit(T.SUN)
	add_child(floor_mark)
	var ball:=SphereMesh.new()
	ball.radius=.094
	ball.height=.188
	ball.radial_segments=10
	ball.rings=5
	var paper:=BoxMesh.new()
	paper.size=Vector3(.093,.049,.015)
	var inks:=[_lit(T.SUN),_lit(T.MINT),_lit(T.CORAL),_lit(T.PAPER)]
	var lime:=_lit(Color("beee79"))
	for i in 27:
		var part:=MeshInstance3D.new()
		part.mesh=paper
		part.material_override=inks[i%4]
		part.hide()
		add_child(part)
		pieces.append(part)
		if i>9:continue
		part=MeshInstance3D.new()
		part.mesh=ball
		part.material_override=lime if i%3 else inks[1]
		part.hide()
		add_child(part)
		bubbles.append(part)
	var p:=Parts.new()
	p._box(Vector3.DOWN*.01,Vector3(.36,.015,.2),Parts.WALNUT,Parts.WOOD)
	p.cap(Vector3.ZERO,.088,.012,Parts.CERAMIC,Parts.MAT,28)
	p.mug(Vector3.ZERO,Parts.CERAMIC,1.)
	p.foam()
	items.froth=p.mount(self,s.walls.material_override)
	items.froth.scale=Vector3.ONE*1.65
	for i in 3:
		p=Parts.new()
		p._box(Vector3.ZERO,Vector3(.59,.021,.299),Parts.CHALK)
		var tray:=p.mount(self,s.walls.material_override)
		preload("res://scripts/deli_order.gd").serve(tray,Vector3.UP*.0105,i)
		items["pickle"+str(i)]=tray
	p=Parts.new()
	p.slicer()
	blade=p.mount(self,s.walls.material_override,Vector3(-.894,1.267,.033))
	visibility_changed.connect(func():
		if not is_visible_in_tree():fan.stop())

func _lit(color:Color)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	return mat

func configure(code:String)->void:
	for node:MeshInstance3D in items.values():node.hide()
	for part:MeshInstance3D in pieces:part.hide()
	for puff:MeshInstance3D in bubbles:puff.hide()
	delivery=items.get(code+"0" if code=="pickle" else code)
	blade.visible=code=="pickle"
	elapsed=10.
	show()

func _loop()->AudioStreamWAV:
	var wav:=AudioStreamWAV.new()
	var rate:=22050
	var data:=PackedByteArray()
	data.resize(rate*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=4728
	var n:=.0
	var ph:=.0
	for i in rate:
		var t:=float(i)/rate
		var speed:=smoothstep(.0,.16,t)*smoothstep(1.,.86,t)
		ph+=TAU*(53.+76.*speed+sin(t*TAU*4.)*3.)/rate
		n=lerpf(n,rng.randf_range(-1.,1.),.47)
		var v:=(.29*sin(ph)+.113*sin(ph*3.)+.076*sin(ph*4.07)+n*.402)*speed
		data.encode_s16(i*2,roundi(v*26400.))
	wav.data=data
	wav.mix_rate=rate
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	return wav

func buzz()->void:
	fan.pitch_scale=1./maxf(.48,(3.67-.23*shift.stage)*2.*shift.tolerance)
	fan.play()

func toot(at:Vector2)->void:
	shift.g.sound.let_rip(shift.g,false)
	origin=s.on_floor+Vector3.UP*.943
	jet=(Vector3(at.x,0,at.y)-s.on_floor).normalized()
	if jet.length_squared()<.1:jet=Vector3.FORWARD
	s.g.player.rotation.y=s.room.rotation.y+atan2(jet.x,jet.z)
	elapsed=.0

func confetti()->void:
	for i in pieces.size():
		var part:=pieces[i]
		part.position=Vector3(.0,1.66,1.57)
		part.show()

func serve(hero:Node3D)->void:
	if not delivery:return
	var tilt:float=sin(hero.stride)*hero.speed
	var center:=Vector3(.015*tilt,1.026+.009*tilt+.006*cos(hero.clock*3.31),-.407)
	var tray:=hero.global_transform*Transform3D(Basis(Vector3.BACK,tilt*.032),center)
	var weight:=1.
	if shift.passed>.0:
		var t:=smoothstep(.0,.475,serve_time)
		tray=final_pose.interpolate_with(_table(),t)
		tray.origin.y+=.158*sin(t*PI)
		weight=1.-smoothstep(.15,.59,t)
	else:final_pose=tray
	delivery.global_transform=tray
	hero.balance_tray(tray,weight)

func _table()->Transform3D:
	var side:float=signf(shift.aim.x)
	var z:=2.87 if shift.aim.y>2. else 1.28
	var end:=Vector3(2.836*side,.888,z) if shift.id=="pickle" else Vector3(2.967*side,.971,z+.166)
	return global_transform*Transform3D(Basis.IDENTITY,end)

func act(dt:float)->void:
	if shift.id=="board":return
	var at:Vector2=shift.aim
	floor_mark.visible=at.is_finite() and shift.passed<=0.
	if floor_mark.visible:
		floor_mark.position=Vector3(at.x,.208,at.y)
		floor_mark.scale=Vector3.ONE*(1.+.115*sin(shift.clock*6.))
	if blade.visible:
		if shift.whir and not shift.paused:blade.rotation.z+=dt*23.
		if not shift.whir:fan.stop()
	if shift.id=="pickle" and delivery!=items["pickle"+str(shift.stage)]:
		delivery.hide()
		delivery=items["pickle"+str(shift.stage)]
	if delivery:
		delivery.visible=shift.carrying
		serve_time=serve_time+dt if shift.passed>.0 else .0
		if shift.carrying:serve(s.g.player.get_meta("cartoon_hero"))
	if elapsed<1.3:
		elapsed+=dt
		for i in bubbles.size():
			var age:=elapsed-float(i)*.028
			var p:=bubbles[i]
			p.visible=age>0. and age<.73
			if not p.visible:continue
			p.scale=Vector3.ONE*(.46+.75*sin(PI*age/.73))
			p.position=origin+jet*(age*1.31+.17)+Vector3(cos(i*2.9)*.19*age,age*age*1.55,.043*sin(i*4.32))
	for i in pieces.size():
		var part:=pieces[i]
		if not part.visible:continue
		var t:float=shift.clock+i
		part.position+=Vector3(1.53*sin(t*5.),-.73+.324*cos(t*8.),1.29*cos(i*2.31))*dt
		part.rotation+=Vector3(i%9,5,2)*dt
		if shift.passed<=0.:part.hide()
