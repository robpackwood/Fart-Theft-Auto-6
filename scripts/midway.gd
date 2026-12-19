extends Node3D

const Ground:=preload("res://scripts/fairground.gd")
const Wheel:=preload("res://scripts/fair_wheel.gd")
const SITE:=Vector3(184,0,-92)
const MOUTH:=SITE+Vector3(0,0,12.4)
const AXIS:=SITE+Wheel.HUB
const DESK:=SITE+Vector3(0,0,-8.37)
const CYCLE:=33.42
var g:Node3D
var enamel:=ShaderMaterial.new()
var rotor:MeshInstance3D
var pods:Array[MeshInstance3D]=[]
var angle:=.0
var age:=.0
var tick:=.0
var near:=false
var trip:=preload("res://scripts/high_wind.gd").new()
var fight:=preload("res://scripts/fair_brawl.gd").new()
var crowd:=preload("res://scripts/fair_visitors.gd").new()
var stalls:Array[MeshInstance3D]=[]
var booths:Array[Vector3]=[]
var bulbs:Array[OmniLight3D]=[]
var weather:=Vector2.INF

func build(host:Node3D)->void:
	g=host
	name="Riverfront Midway"
	g.city.add_child(self)
	position=SITE
	enamel.shader=preload("res://scripts/fair_finish.gdshader")
	enamel.set_shader_parameter("metal",preload("res://assets/materials/asphalt_03_height.jpg"))
	enamel.set_shader_parameter("canvas",preload("res://assets/materials/rough_linen_diff.jpg"))
	enamel.set_shader_parameter("timber",preload("res://assets/materials/bark_brown_02_diff.jpg"))
	_wheel()
	_festival()
	crowd.setup(self)
	fight.setup(self)
	_pose()
	_lighting()

func _festival()->void:
	var street:=Ground.new()
	street.avenue()
	street.mount(self,enamel).visibility_range_end=137.
	var front:=Ground.new()
	front.entrance()
	var gate:=front.mount(self,enamel,Vector3.BACK*11.72)
	gate.visibility_range_end=216.
	front.welcome(gate)
	for x:float in [-1.,1.]:
		g.city.obstacle(gate,Vector3(x*3.831,0,0),Vector2(.869,.765))
		for post:float in Ground.POSTS:g.city.obstacle(gate,Vector3(x*post,0,0),Vector2(.31,.31))
		for rail in [-1.532,-21.149]:
			g.city.obstacle(gate,Vector3(x*5.68,0,rail),Vector2(.191,2.195))
		for j in 4:g.city.obstacle(self,Vector3(x*4.46,0,9.4-j*5.856),Vector2(.249,.249))
		for z in [-8.032,-2.056,3.543,9.037]:
			g.city.obstacle(self,Vector3(x*5.98,.0,z),Vector2(.613,.597))
	for i in 6:
		var booth:=Ground.new()
		booth.tent(i)
		var shop:=booth.mount(self,enamel,Ground.loc(i))
		shop.rotation.y=PI*.5 if i<3 else -PI*.5
		shop.visibility_range_end=113.
		booth.header(shop,i)
		stalls.append(shop)
		booths.append(shop.to_global(Vector3.BACK*2.33))
		g.city.obstacle(shop,Vector3(.0,.0,.07),Vector2(3.763,2.586))
		g.city.register_camera_prop(shop,Vector3(0,1.609,.0),Vector3(3.94,3.24,2.73))
		var lamp:=OmniLight3D.new()
		lamp.position=Vector3(.0,2.13,1.373)
		lamp.light_color=Color("ffcc89") if i%2 else Color("ff925f")
		lamp.light_energy=1.369
		lamp.omni_range=4.82
		lamp.omni_attenuation=1.13
		shop.add_child(lamp)
		bulbs.append(lamp)
	for label:Label3D in find_children("*","Label3D",true,false):
		var reach:=label.visibility_range_end
		if label.get_parent()==gate:reach=165.
		elif reach==0.:reach=75.
		g.city.lettering.mount(label,reach)
		label.outline_size=0
		label.no_depth_test=false

func _wheel()->void:
	var stand:=Wheel.new()
	stand.footing()
	var legs:=stand.mount(self,enamel,Wheel.DECK)
	legs.name="Switchback"
	var logo:=Label3D.new()
	logo.font=preload("res://scripts/air_type.gd").HEAD
	logo.text="97.3"
	logo.font_size=92
	logo.outline_size=0
	logo.pixel_size=.00555
	logo.modulate=Color("ffc842")
	logo.position=Vector3(.0,Wheel.HUB.y,.391)
	logo.rotation.z=.086
	logo.double_sided=false
	logo.visibility_range_end=132.
	legs.add_child(logo)
	legs.visibility_range_end=395.
	g.city.obstacle(legs,Vector3.ZERO,Vector2(14.,5.21))
	g.city.register_camera_prop(legs,Vector3.UP*1.13,Vector3(14.,2.26,5.22))
	var rim:=Wheel.new()
	rim.ring()
	rotor=rim.mount(self,enamel,Wheel.HUB)
	rotor.name="Wheel of Misfortune"
	rotor.visibility_range_end=455.
	var cabins:Array[Mesh]=[]
	for i in 4:
		var cabin:=Wheel.new()
		cabin.basket(i)
		cabins.append(cabin.bake())
	for i in Wheel.SEATS:
		var pod:=MeshInstance3D.new()
		pod.name="Basket"+str(i+1)
		pod.mesh=cabins[i%4]
		pod.material_override=enamel
		pod.visibility_range_end=395.
		add_child(pod)
		pods.append(pod)
	for side:float in [-1.,1.]:
		var beam:=OmniLight3D.new()
		beam.position=Vector3(3.84*side,3.097,-9.21)
		beam.omni_range=9.4
		beam.omni_attenuation=1.12
		beam.light_color=Color("ffaa49") if side>0. else Color("29ccff")
		beam.light_energy=2.12
		add_child(beam)
		bulbs.append(beam)

func _lighting()->void:
	var conditions:=Vector2(float(g.city.night),float(g.city.wet))
	if conditions!=weather:
		weather=conditions
		enamel.set_shader_parameter("dusk",conditions.x)
		enamel.set_shader_parameter("rain",conditions.y)
	for bulb in bulbs:bulb.visible=near and g.city.night

func _pose()->void:
	rotor.rotation.z=angle
	for i in pods.size():
		var a:=angle+i*TAU/Wheel.SEATS
		var pod:=pods[i]
		pod.position=Wheel.HUB+Vector3.DOWN.rotated(Vector3.BACK,a)*Wheel.RADIUS
		pod.rotation.z=-.0235*sin(a)+.012*sin(age*2.783+i*4.178)
	enamel.set_shader_parameter("clock",age)

func advance(dt:float)->void:
	crowd.update(dt)
	age=fposmod(age+dt,CYCLE*18.)
	angle=fposmod(age*TAU/CYCLE,TAU)
	var d:float=g.camera.position.distance_squared_to(AXIS)
	near=d<62.*62.
	tick+=dt
	if d>470.*470.:
		if bulbs[0].visible:_lighting()
		return
	if tick<.064 and d>211.*211.:return
	tick=.0
	_pose()
	_lighting()
