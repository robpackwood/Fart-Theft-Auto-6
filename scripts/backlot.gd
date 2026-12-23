extends Node3D

# A permanent film set. The marked stage, its walls and the collapsed
# rubble all stay inside the same platform on the street collision grid.
const Office:=preload("res://scripts/backlot_office.gd")
const Prop:=preload("res://scripts/mission_prop.gd")
const Props:=preload("res://scripts/backlot_props.gd")
const Grain:=preload("res://scripts/material_grain.gd")
const SITE:=Vector3(92,0,322)
const BASE:=Vector3(0,0,-7.21)
const MARK:=SITE+Vector3(0,0,-2.13)
const GATE:=SITE+Vector3(0,0,12.42)
const NICKEL:=preload("res://scripts/backlot_surface.gdshader")
const JUG_SCALE:=.768

var job:=preload("res://scripts/stunt_double.gd").new()
var g:Node3D
var walls:=ShaderMaterial.new()
var grounds:=ShaderMaterial.new()
var sections:Array[MeshInstance3D]=[]
var stems:=PackedVector3Array()
var lamps:Array[OmniLight3D]=[]
var can:MeshInstance3D
var dolly:MeshInstance3D
var carrying:=false
var weather:=-1
var warm:=false
var root:=Node3D.new()
var elapsed:=.0

func _coat(mat:ShaderMaterial)->void:
	mat.shader=NICKEL
	preload("res://scripts/surface_library.gd").rooms(mat)
	mat.set_shader_parameter("stone",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	mat.set_shader_parameter("grout",preload("res://assets/materials/concrete_tile_facade_height.jpg"))
	mat.set_shader_parameter("brick",preload("res://assets/materials/factory_brick_diff.jpg"))
	mat.set_shader_parameter("deck",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	mat.set_shader_parameter("pitting",preload("res://assets/materials/asphalt_03_height.jpg"))
	mat.set_shader_parameter("clouds",Grain.grain())

func build(game:Node3D)->void:
	g=game
	g.city.add_child(self)
	name="Passing Wind Pictures"
	position=SITE
	_coat(walls)
	_coat(grounds)
	add_child(root)
	root.name="PU Pay replica"
	root.position=BASE
	_structure()
	_studio()
	job.setup(self)
	_weather()

func lamp(at:Vector3,tint:Color,span:float,energy:float)->OmniLight3D:
	var bulb:=OmniLight3D.new()
	bulb.position=at
	bulb.light_color=tint
	bulb.light_energy=energy
	bulb.omni_range=span
	bulb.omni_attenuation=1.12
	bulb.distance_fade_enabled=true
	bulb.distance_fade_begin=46.
	bulb.distance_fade_length=52.
	bulb.hide()
	add_child(bulb)
	lamps.append(bulb)
	return bulb

func _structure()->void:
	var plinth:=Office.new()
	plinth.platform()
	plinth.mount(root,grounds).visibility_range_end=237.
	g.city.obstacle(root,Vector3.ZERO,Vector2(15.73,6.856))
	g.city.obstacle(root,Vector3(0,0,3.649),Vector2(4.39,.899))
	g.city.register_camera_prop(root,Vector3(0,5.92,.0),Vector3(15.81,11.85,6.813))
	for row in 4:
		for x in range(-1,2):
			var bay:=Office.new()
			if row<3:bay.wing(row,x)
			else:bay.rooftop(x)
			var offset:=Vector3(Office.WIDTH*x,.375+Office.HEIGHT*row,.0)
			for j in bay.positions.size():
				bay.styles[j].y=offset.x
				bay.radial[j]=Vector2(offset.y,offset.z)
			var piece:=bay.mount(root,walls,offset)
			piece.name="Level%d_%d"%[row,x+1]
			piece.visibility_range_end=295.
			sections.append(piece)
			stems.append(offset)
	plinth.nameplates(sections[1],sections[10])
	for x:float in [-1.,1.]:
		lamp(Vector3(x*5.2,1.472,-2.17),Color("ffa861"),6.4,2.54)
	lamp(Vector3(.0,2.251,-2.884),Color("ffcd7b"),4.664,1.938)
	lamp(Vector3(.0,11.07,-2.462),Color("ff583c"),6.4,2.32)

func _studio()->void:
	var lot:=Props.new()
	lot._box(Vector3(.0,.009,.466),Vector3(21.897,.071,25.68),Color("8a929d"),Office.GRIT)
	lot.equipment()
	var gear:=lot.mount(self,grounds)
	gear.visibility_range_end=237.
	lot.studio_title(gear)
	for sign_x:float in [-1.,1.]:
		g.city.obstacle(self,Vector3(sign_x*Props.RIG_X,0,Props.RIG_Z),Vector2(1.38,1.44))
		g.city.obstacle(self,Vector3(sign_x*Props.BARRIER_X,0,Props.BARRIER_Z),Vector2(Props.BARRIER_W+.12,.24))
		g.city.obstacle(self,Vector3(sign_x*9.156,0,-.919),Vector2(1.367,1.09))
		lamp(Vector3(sign_x*Props.RIG_X,3.833,Props.RIG_Z-1.161),Color("c3e7ff"),8.253,1.58)
	g.city.obstacle(self,Vector3(7.82,0,8.161),Vector2(2.191,1.23))
	g.city.obstacle(self,Vector3(6.549,0,10.841),Vector2(4.819,.34))
	g.city.register_camera_prop(self,Vector3(6.549,1.771,10.841),Vector3(4.791,.97,.354))
	var booth:=Props.new()
	booth.booth()
	var stall:=booth.mount(self,grounds,Props.COUNTER)
	stall.visibility_range_end=125.
	booth.booth_sign(stall)
	g.city.obstacle(stall,Vector3.ZERO,Vector2(2.335,1.143))
	g.city.register_camera_prop(stall,Vector3.UP*.433,Vector3(2.335,.841,1.169))
	lamp(Props.COUNTER+Vector3(.32,2.326,.464),Color("ffbb91"),4.2,1.36)
	# The grip is the Blender origin and the lettering is part of the mould.
	can=Prop.mount(self,preload("res://assets/missions/Fuel.res"),Prop.coating())
	can.scale=Vector3.ONE*JUG_SCALE
	can.visibility_range_end=47.
	rack()
	var rig:=Props.new()
	rig.camera_cart()
	dolly=rig.mount(self,grounds,Vector3(6.61,.0,Props.DOLLY))
	dolly.visibility_range_end=98.
	for label:Label3D in find_children("*","Label3D",true,false):
		var reach:=label.visibility_range_end
		if reach==0.:reach=77.
		g.city.lettering.mount(label,reach)

func rack()->void:
	carrying=false
	can.show()
	can.position=Props.COUNTER+Vector3(.06,.847-can.get_aabb().position.y*can.scale.y,.22)
	can.rotation=Vector3(.0,.136,.0)

func in_hand(wrist:Node3D,step:float)->void:
	# The carrying hand is mirrored. Center the grip between the finger
	# pads and palm and let the weight swing about the long axis of the grip.
	can.global_position=wrist.to_global(Vector3(-.031,-.074,-.004))
	var axis:Vector3=-wrist.global_basis.z.normalized()
	var broad:=axis.cross(Vector3.UP).normalized()
	can.global_basis=Basis(axis,broad.cross(axis),broad).rotated(axis,.189*step).scaled(Vector3.ONE*JUG_SCALE)

func _weather()->void:
	weather=int(g.city.night)+2*int(g.city.wet)+4*int(g.city.golden_hour)
	for mat in [walls,grounds]:
		mat.set_shader_parameter("rain",g.city.wet)
		mat.set_shader_parameter("night",g.city.night)
		mat.set_shader_parameter("sunset",g.city.golden_hour)
	for bulb in lamps:bulb.visible=warm and g.city.night

func advance(dt:float)->void:
	elapsed+=dt
	if job.trick:job.projection(dt)
	var d:float=g.camera.position.distance_squared_to(SITE)
	if d>329.*329. and not warm:return
	var close:=d<92.*92.
	if close!=warm or weather!=int(g.city.night)+2*int(g.city.wet)+4*int(g.city.golden_hour):
		warm=close
		_weather()
