extends RefCounted

const ObjectValues:=preload("res://scripts/object_values.gd")
const Fleet:=preload("res://scripts/fleet.gd")
const DATA:=preload("res://assets/detail/wiper_bank.res")
const RANGE:=29.
const SLOT:=&"windscreen"
var arm:=ShaderMaterial.new()
var moving:Dictionary[Node3D,bool]={}
var serial:=0

class Linkage:
	var blades:MeshInstance3D
	var glass:MeshInstance3D
	var wheel:=.0
	var period:=1.
	var last:=.0
	var rate:=1.
	var id:=0
	var serial:=0
	var pause:=.0
	var active:=false
	var rain:=.0
	func apply()->void:
		var signal_at:=Vector4(id+1,wheel,last,rain)
		ObjectValues.write(blades,SLOT,signal_at)
		ObjectValues.write(glass,SLOT,signal_at)

func setup(glass:ShaderMaterial)->void:
	arm.shader=preload("res://scripts/wiper_arm.gdshader")
	arm.set_shader_parameter("surface_lift",DATA.get_meta("slope"))
	for mat in [glass,arm]:
		mat.set_shader_parameter("sweep_fit",DATA.get_meta("fit"))
		mat.set_shader_parameter("sweep_tilt",DATA.get_meta("tilt"))

func install(car:Node3D)->void:
	var setup_data:=Linkage.new()
	var blade:=MeshInstance3D.new()
	var id:=Fleet.design(car)
	blade.name="ScreenWipers"
	blade.mesh=DATA.get_meta("trio" if id==6 else "pair")
	blade.material_override=arm
	blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blade.custom_aabb=AABB(Vector3(-.886,.65,-1.47),Vector3(1.78,1.24,1.24))
	blade.visibility_range_end=RANGE
	blade.set_meta("deformable",true)
	car.add_child(blade)
	ObjectValues.write(blade,"chassis_ratio",car.get_meta("length_ratio",1.))
	setup_data.glass=car.get_meta("cabin_glass")
	setup_data.blades=blade
	setup_data.id=id
	setup_data.serial=serial
	serial+=1
	setup_data.apply()
	car.set_meta("linkage",setup_data)

func start(car:Node3D,player:bool)->void:
	if moving.has(car) or not car.has_meta("linkage"):return
	var armature:Linkage=car.get_meta("linkage")
	armature.active=true
	armature.pause=.0 if player else fposmod(.7873*armature.serial,.893)
	armature.rate=1. if player else .897+fposmod(.3644*armature.serial,.187)
	moving[car]=true

func tick(dt:float,car:Node3D,rain:float,driver:bool)->bool:
	var w:Linkage=car.get_meta("linkage")
	if rain<=.01:
		# Complete the return stroke when the driver gets out or the
		# shower ends. Keep the last cleared arc until it fills back in.
		if w.rain<=.0:
			w.pause=.0
			w.active=false
			return false
		if w.wheel<1.:w.wheel=minf(1.,w.wheel+dt*1.12)
		w.rain=move_toward(w.rain,.0,dt*.841)
		if w.rain<.001 and w.wheel>=1.:
			w.wheel=.0
			w.last=.0
			w.active=false
		w.apply()
		return w.active
	if w.pause>.0:
		var waiting:=minf(w.pause,dt)
		w.pause-=waiting
		dt-=waiting
		if dt<=.0:return true
	var speed:=absf(float(car.get_meta("speed" if driver else "road_speed",.0)))
	var flow:=clampf(rain+.18*smoothstep(3.,22.,speed)*rain,.0,1.)
	# A full cycle goes from zero to one. Light showers add an
	# intermittent wait at the bottom. Traffic has independent motors.
	var rate:=lerpf(.668,1.205,flow)*w.rate
	w.period=1.063+1.82*(1.-flow)*(1.-flow)
	# A shower can turn into a squall during the dwell. Start at the
	# rubber stop, without skipping the first part of the next stroke.
	var end:=maxf(w.wheel,w.period)
	w.wheel+=dt*rate
	if w.wheel>=end:
		w.last=end
		w.wheel=fposmod(w.wheel,end)
	w.rain=maxf(.021,flow)
	w.apply()
	return true

func step(g:Node3D,dt:float)->void:
	if dt<=.0:return
	var rain:float=g.city.weather.rain if g.city.wet else .0
	if rain<=.01 and moving.is_empty():return
	var eye:Vector3=g.camera.global_position
	var driver:Node3D=g.current_car
	if rain>.01:
		if driver:start(driver,true)
		for car:Node3D in g.vehicle_obstacles:
			if car==driver or not car.visible or car.has_meta("stolen") or not car.has_meta("road_speed"):continue
			if eye.distance_squared_to(car.global_position)<RANGE*RANGE:start(car,false)
	for key in moving.keys():
		if not is_instance_valid(key):
			moving.erase(key)
			continue
		var car:Node3D=key
		var warm:=car==driver or (car.has_meta("road_speed") and not car.has_meta("stolen"))
		var live:=warm and car.visible and not car.has_meta("burning") and not car.has_meta("rolling")
		var close:=driver==car or eye.distance_squared_to(car.global_position)<(RANGE+3.)*(RANGE+3.)
		if not tick(dt,car,rain if live and close else .0,car==driver):moving.erase(car)
