extends Node3D

# Re-light the same buildings and streets the player visits on foot.
# The grid only owns the outage while Critical Ass is on screen.
const NORMAL:=Vector4(0,1,1,1)
var g:Node3D
var circuit:=0
var active:=false
var shop:=Vector3(103.22,0,119.37)
var window_light:=OmniLight3D.new()
var shine:=OmniLight3D.new()
var shop_labels:Array[Label3D]=[]
var originals:Array[Color]=[]
var lamps:Array[Node3D]=[]
var phases:=PackedFloat32Array()
var lit:=-1.
var energy:=NORMAL

# Match lamp_supply in power_grid.gdshaderinc. A sign's print and both
# live lines of type use the street circuit at the post.
static func lamp_phase(p:Vector3)->float:
	return clampf(.089+(139.-p.x)*.00372+absf(p.z)*.0021,.05,.93)

func _prints(fraction:float)->void:
	for i in range(0,g.city.billboard_letters.size(),2):
		var heading:Label3D=g.city.billboard_letters[i]
		var cabinet:Node3D=heading.get_parent().get_node("StreetAdvertising")
		var shade:bool=not g.city.night or fraction<lamp_phase(cabinet.global_position)
		if heading.shaded!=shade:
			heading.shaded=shade
			g.city.billboard_letters[i+1].shaded=shade

func build(game:Node3D)->void:
	g=game
	name="Black start"
	for door in g.stores.registry.doors:
		if door.title=="SILENT BUT DELI":
			shop=door.step
			break
	for lamp:Node3D in g.city.street_lights+g.city.lamp_lenses:
		var p:=lamp.global_position
		lamps.append(lamp)
		phases.append(lamp_phase(p))
	for text:Label3D in g.city.find_children("*","Label3D",true,false):
		if text.global_position.distance_squared_to(shop+Vector3.UP*2.4)<43.:
			shop_labels.append(text)
	add_child(window_light)
	window_light.position=shop+Vector3(1.97,2.481,-.318)
	window_light.light_color=Color("ffad59")
	window_light.omni_range=6.68
	window_light.light_specular=.352
	add_child(shine)
	shine.position=shop+Vector3(-2.272,2.628,-.28)
	shine.light_color=Color("79ffd4")
	shine.omni_range=5.74
	shine.light_specular=.234
	hide()

func begin(stage:int)->void:
	if not active:
		active=true
		originals.clear()
		for text in shop_labels:originals.append(text.modulate)
	show()
	lit=-1.
	supply(stage-3,.0)

func release()->void:
	if not active:return
	active=false
	hide()
	energy=NORMAL
	g.city.window_spill.supply=energy
	_prints(1.)
	for i in shop_labels.size():shop_labels[i].modulate=originals[i]
	originals.clear()
	RenderingServer.global_shader_parameter_set("gas_city_power",energy)

func supply(index:int,fraction:float)->void:
	circuit=clampi(index,0,2)
	energy=Vector4(1.,1. if index>0 else fraction,1. if index>1 else fraction if index==1 else .0,fraction if index>=2 else .0)
	RenderingServer.global_shader_parameter_set("gas_city_power",energy)
	g.city.window_spill.supply=energy
	if lit!=energy.z:
		for i in lamps.size():
			if lit<.0 or (phases[i]<=lit)!=(phases[i]<=energy.z):lamps[i].visible=phases[i]<=energy.z
		_prints(energy.z)
		lit=energy.z
	window_light.light_energy=energy.y*2.342
	shine.light_energy=energy.y*1.858
	for i in shop_labels.size():
		shop_labels[i].modulate=Color("202635").lerp(originals[i],energy.y)

func shot(index:int,t:float)->void:
	var eye:Vector3
	var aim:Vector3
	var fov:=42.
	match index:
		0:
			eye=shop+Vector3(4.81-4.421*t,2.283+.543*t,-10.412+2.047*t)
			aim=shop+Vector3(.0,2.74,1.18)
			fov=43.5
		1:
			eye=Vector3(144.3-28.29*t,5.787+4.162*t,-1.933+2.44*t)
			aim=Vector3(72.,3.681,1.331)
			fov=56.3
		_:
			eye=Vector3(275.-156.*t,117.3-33.13*t,326.-59.*t)
			aim=Vector3(-23.,17.+11.7*t,-48.83)
			fov=47.
	g.camera.fov=fov
	g.camera.position=eye
	g.camera.look_at(aim)
	g.city.update_weather(g.camera,g.wind)
