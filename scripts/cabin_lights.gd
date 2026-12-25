extends Node3D

# One overhead fixture follows whichever car is in use. The same door
# hinge drives the foot light during boarding and a passenger pickup.
const Fleet:=preload("res://scripts/fleet.gd")
const Door:=preload("res://scripts/coach_door.gd")
const Lamp:=preload("res://assets/detail/MapLamp.res")
# Interior housing centres in seat space from traffic_cabins.py. The
# old shells and the four workshops use measured body-space headliners.
const LINERS:=[
	Vector2(1.3485,-.3443),Vector2(1.3855,-.4054),Vector2(1.3595,-.513),
	Vector2(1.411,-.22),Vector2(1.486,-.22),Vector2(1.3845,-.3512),
	Vector2(1.5255,-.4408),Vector2(1.4425,-.3522),Vector2(1.3805,-.3169),
	Vector2(1.4865,-.6061),Vector2(1.303,-.5249),Vector2(1.413,-.22),
	Vector2(1.414,-.22),Vector2(1.762,-.22),Vector2(1.207,-.22)]
var overhead:=SpotLight3D.new()
var curb:=SpotLight3D.new()
var panel:=OmniLight3D.new()
var housing:=MeshInstance3D.new()
var lens:=ShaderMaterial.new()
var car:Node3D
var cabin:Node3D
var shell:MeshInstance3D
var rest:=Transform3D.IDENTITY
var bulb_energy:=0.
var countdown:=.0
var level:=.0
var instrument:=.0
var street:Node3D

func _ready()->void:
	name="CabinLighting"
	process_priority=109
	street=get_parent().get_parent()
	lens.shader=preload("res://scripts/map_lamp.gdshader")
	housing.mesh=Lamp
	housing.name="ReadingLights"
	housing.material_override=lens
	housing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(housing)
	for lamp:Light3D in [overhead,curb,panel]:
		lamp.light_specular=.17
		lamp.light_bake_mode=Light3D.BAKE_DISABLED
		lamp.hide()
		add_child(lamp)
	overhead.light_color=Color("ffdfb0")
	overhead.spot_angle=72.
	overhead.spot_range=1.24
	overhead.spot_attenuation=.89
	overhead.spot_angle_attenuation=.48
	overhead.rotation.x=-PI*.5
	curb.light_color=Color("ffe2b4")
	curb.spot_angle=56.
	curb.spot_range=1.04
	curb.spot_attenuation=.67
	curb.rotation.x=-PI*.5
	panel.omni_range=.747
	panel.light_specular=.32
	hide()

func select(vehicle:Node3D)->void:
	level=.0
	instrument=.0
	countdown=.0
	hide()
	car=vehicle
	if not car:
		cabin=null
		shell=null
		return
	var design:=Fleet.design(car)
	cabin=car.get_node("Cockpit")
	shell=car.get_meta("cabin_glass")
	rest=Door.rest(car,shell).affine_inverse()
	var at:Vector2=LINERS[design]
	var seat:=Door.rest(car,cabin)
	var inlay:=design<11 and design not in [3,4]
	var mount:=Vector3(.0,at.x,at.y)
	housing.position=seat*mount if inlay else mount
	housing.scale=Vector3(.83,.93,.98) if inlay else Vector3.ONE
	overhead.position=housing.position+Vector3.DOWN*.048
	panel.position=seat*Vector3(-.379,.874,-.633)
	var cluster:ShaderMaterial=cabin.cluster.material_override
	var colour=cluster.get_shader_parameter("backlight")
	panel.light_color=colour if colour is Color else Color("75c9ff")
	bulb_energy=1. if design in [3,4] else .81
	overhead.light_color=Color("ffcd87") if design in [3,4,10] else Color("ffdfb0")

func _process(dt:float)->void:
	if not car and not street.current_car and not get_parent().door.vehicle:return
	if street.is_node_ready():
		update(.0 if street._street_suspended() else dt)

func update(dt:float)->void:
	var door:Door=get_parent().door
	var opened:bool=is_instance_valid(door.vehicle) and door.visible
	var active:Node3D=door.vehicle if opened else street.current_car
	if not street.running or street.stores.inside or street.wrecks.dead:
		if visible or car:select(null)
		return
	if is_instance_valid(active) and active!=car:
		if active.has_node("Cockpit"):select(active)
		else:select(null)
	if not is_instance_valid(car) or not car.is_visible_in_tree() or car.has_meta("burning"):
		if visible or car:select(null)
		return
	var open_fraction:=door.amount if opened else .0
	if open_fraction>.029:countdown=.63
	else:countdown=maxf(.0,countdown-dt)
	var fade:=smoothstep(.0,.63,countdown)
	level=move_toward(level,fade,dt*8.4)
	instrument=move_toward(instrument,1. if street.current_car==car and street.city.night else .0,dt*3.25)
	if not active and level==.0 and instrument==.0:
		select(null)
		return
	if street.camera.global_position.distance_squared_to(car.global_position)>22.*22.:
		hide()
		return
	global_transform=car.global_transform*shell.transform*rest
	show()
	var power:=level*(1. if street.city.night else .37)
	lens.set_shader_parameter("illumination",Vector2(power,instrument))
	overhead.light_energy=1.79*power*bulb_energy
	overhead.visible=power>.003
	panel.light_energy=.235*instrument
	panel.visible=instrument>.003
	curb.visible=open_fraction>.047
	if curb.visible:
		var profile:Dictionary=door.section
		var foot:=Vector3(door.side*(profile.width-.064),profile.low+.048,profile.end-.177)
		curb.position=door.pivot.transform*(foot-door.hinge)
		curb.light_energy=1.53*power*smoothstep(.04,.59,open_fraction)
