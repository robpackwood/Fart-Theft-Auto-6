extends Node3D

const Pieces:=preload("res://scripts/studio_parts.gd")
const SURFACE:=preload("res://scripts/studio_surface.gdshader")
const GRAIN:=preload("res://assets/materials/asphalt_07_height.jpg")
const DECK:=preload("res://assets/studio/turntable.png")
const A:=preload("res://assets/studio/vinyl-a.png")
const B:=preload("res://assets/studio/vinyl-b.png")
const LIVE:=preload("res://assets/studio/live.png")
const READY:=preload("res://assets/studio/standby.png")
const VU:=preload("res://assets/studio/vu.png")
const MASTER:=preload("res://assets/studio/master.png")
const COFFEE:=preload("res://assets/studio/lid.png")
const BEAT:=.48
const LOCATION:=Vector3(0,43.5,-95)
var records:Array[Node3D]=[]
var arms:Array[Node3D]=[]
var sliders:Array[Node3D]=[]
var needles:Array[Node3D]=[]
var pads:Array[Node3D]=[]
var signplate:ShaderMaterial
var finish:=ShaderMaterial.new()
var elapsed:=.0
var air:=false
var thump:=Vector3.ZERO
var meter:=Vector2.ZERO
var setup_complete:=false

func build()->void:
	if setup_complete:return
	setup_complete=true
	name="BroadcastRoom"
	position=LOCATION
	finish.shader=SURFACE
	finish.set_shader_parameter("grain",GRAIN)
	var frame:=Pieces.new()
	frame.furniture()
	frame.mount(self,finish)
	_desk()
	_bridge()
	for i in 2:
		_deck(i)
		var speaker:=Pieces.new()
		speaker.speaker()
		var body:=speaker.mount(self,finish,Vector3(-.986+i*1.972,.0,-.347))
		body.rotation.y=.149 if not i else -.149
	var mic:=Pieces.new()
	mic.microphone()
	mic.mount(self,finish,Vector3(-1.32,.0,-.008))
	var cup:=Pieces.new()
	cup.coffee()
	var prop:=cup.mount(self,finish,Vector3(1.343,.0,.164))
	_print(prop,COFFEE,Vector3(0,.2505,.0),Vector2(.136,.136),true,true)
	reset()

func _print(parent:Node3D,ink:Texture2D,at:Vector3,dim:Vector2,flat:=true,disc:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/studio_legend.gdshader")
	mat.set_shader_parameter("silkscreen",ink)
	mat.set_shader_parameter("grit",GRAIN)
	mat.set_shader_parameter("panel",3 if disc else (0 if ink==DECK else (1 if ink==MASTER else (2 if ink==VU else 4))))
	var mesh:=MeshInstance3D.new()
	mesh.position=at
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if disc:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 72:
			var d:=Vector2(sin(TAU*i/72.),cos(TAU*i/72.))
			var next:=Vector2(sin(TAU*(i+1)/72.),cos(TAU*(i+1)/72.))
			for unit:Vector2 in [Vector2.ZERO,next,d]:
				surface.set_normal(Vector3.UP)
				surface.set_uv(Vector2.ONE*.5+unit*.5)
				surface.add_vertex(Vector3(unit.x,0,unit.y)*dim.x*.5)
		mesh.mesh=surface.commit()
	else:
		var quad:=QuadMesh.new()
		quad.size=dim
		mesh.mesh=quad
		mesh.rotation.x=-PI*.5 if flat else .0
	parent.add_child(mesh)
	return mat

func _deck(i:int)->void:
	var p:=Vector3(-.758+i*1.516,.0,.114)
	var mat:=Pieces.new()
	mat.turntable()
	var base:=mat.mount(self,finish,p)
	_print(base,DECK,Vector3(0,.1403,0),Vector2(.739,.739))
	var wheel:=Pieces.new()
	wheel.platter()
	var vinyl:=wheel.mount(base,finish,Vector3(-.041,.196,-.005))
	records.append(vinyl)
	_print(vinyl,A if i==0 else B,Vector3(0,.0055,0),Vector2(.182,.182),true,true)
	var head:=Pieces.new()
	head.stylus()
	arms.append(head.mount(base,finish,Vector3(.285,.247,-.222)))

func _desk()->void:
	var body:=Pieces.new()
	body.console()
	var table:=body.mount(self,finish,Vector3(0,.0,.112))
	_print(table,MASTER,Vector3(0,.141,0),Vector2(.658,.768))
	for i in 5:
		var cap:=Pieces.new()
		cap.slider()
		sliders.append(cap.mount(table,finish,Vector3((i-2)*.119,.164,-.031)))
	for i in 3:
		var pad:=Pieces.new()
		pad.button(i)
		pads.append(pad.mount(table,finish,Vector3(.0,.184,.254)))

func _bridge()->void:
	var console:=Pieces.new()
	console.bridge()
	var unit:=console.mount(self,finish,Vector3(0,.008,-.364))
	unit.rotation.x=-.356
	for i in 2:
		var x:=-.381+.762*i
		_print(unit,VU,Vector3(x,.252,.035),Vector2(.331,.175),false)
		var pointer:=Pieces.new()
		pointer.needle()
		needles.append(pointer.mount(unit,finish,Vector3(x,.161,.041)))
	signplate=_print(unit,READY,Vector3(0,.251,.036),Vector2(.368,.131),false)

func reset()->void:
	elapsed=.0
	thump=Vector3.ZERO
	meter=Vector2.ZERO
	air=false
	signplate.set_shader_parameter("silkscreen",READY)
	pose(.0,.0,false)

func tap(id:int)->void:
	thump[id]=1.

func pose(dt:float,beat:float,playing:bool)->void:
	if not setup_complete:return
	elapsed+=dt
	if playing!=air:
		air=playing
		signplate.set_shader_parameter("silkscreen",LIVE if air else READY)
	var power:=exp(-fposmod(beat,1.)*5.) if playing else .0
	var ratio:=clampf(beat/128.,.0,1.)
	var temp:=.37 if playing else .098
	var level:=Vector2(temp+.45*power+.31*thump.x,temp+.36*power+.37*thump.y)
	level+=Vector2(sin(elapsed*17.),cos(elapsed*19.))*(.11 if playing else .025)
	level+=Vector2.ONE*.21*thump.z
	meter=meter.lerp(level.clampf(.0,1.),1.-exp(-dt*17.))
	for i in 2:
		var rate:=3.49 if playing else .47
		records[i].rotation.y-=dt*rate*(1. if i==0 else .92)
		arms[i].rotation.y=-.204*ratio-.01*sin(elapsed*rate)
		needles[i].rotation.z=.725-1.41*meter[i]
	for i in 5:
		var k:=i%3
		var a:=.44+.25*sin(i*3.1+elapsed*.3)
		if i<3:a+=.24*thump[k]
		var z:float=-.031+.098*(1.-2.*a)
		sliders[i].position.z=lerpf(sliders[i].position.z,z,1.-exp(-dt*9.))
	for i in 3:pads[i].position.y=.184-.012*thump[i]
	finish.set_shader_parameter("clock",elapsed)
	finish.set_shader_parameter("pads",thump)
	finish.set_shader_parameter("left",meter.x)
	finish.set_shader_parameter("right",meter.y)
	thump*=exp(-dt*9.)

func frame(camera:Camera3D,angle:=0,blend:=1.)->void:
	var v:=sin(elapsed*.33)
	var eye:=Vector3(.0,1.613,1.338)
	var aim:=Vector3(0.,.159,-.033)
	var lens:=44.2
	match angle:
		1:
			eye=Vector3(-.382+.078*v,.799,1.121+.05*v)
			aim=Vector3(-.22,.134,-.011)
			lens=42.
		2:
			eye=Vector3(.115+.112*v,.414,.491)
			aim=Vector3(.0,.193,-.385)
			lens=39.
		3:
			eye=Vector3(.22+.18*v,.749,1.625)
			aim=Vector3(.0,.409,-.19)
			lens=44.
		4:
			eye=Vector3(-.905+.07*v,.694,.693)
			aim=Vector3(-.746,.181,.125)
			lens=41.
		5:
			eye=Vector3(.0,2.041,.331)
			aim=Vector3(.0,.17,.051)
			lens=39.
	var shape:=Transform3D(Basis.IDENTITY,global_position+eye).looking_at(global_position+aim)
	camera.global_transform=camera.global_transform.interpolate_with(shape,blend)
	camera.fov=lerpf(camera.fov,lens,blend)
	camera.h_offset=.0
	camera.v_offset=.0
