extends RefCounted

const OUTLETS:=preload("res://scripts/exhaust_routes.gd").OUTLETS
const Fleet:=preload("res://scripts/fleet.gd")
const Mount:=preload("res://scripts/lamp_mounts.gd")
const Ring:=preload("res://scripts/effect_window.gd")
const LIMIT:=5
const RADIUS:=24.
const CAPACITY:=140
const LIFETIME:=.824

class MotorState:
	var previous:=Transform3D.IDENTITY
	var speed:=.0
	var push:=.0
	var heat:=.0
	var last:=-1.
	var phase:=.0
	var seen:=-2
	var cycles:=0

var clouds:Ring
var material:=ShaderMaterial.new()
var engines:Dictionary[int,MotorState]={}
var active:Array[Node3D]=[]
var distances:=PackedFloat32Array()
var frame:=0
var elapsed:=.0
var generated:=0

func mount(owner:Node3D)->void:
	var volume:=preload("res://assets/detail/breath.res")
	material.shader=preload("res://scripts/manifold.gdshader")
	material.set_shader_parameter("pulse",volume)
	material.set_shader_parameter("eddies",preload("res://assets/detail/exhaust.res"))
	material.set_shader_parameter("bounds",volume.get_meta("envelope"))
	material.render_priority=-14
	clouds=Ring.new(owner,"TailVapour",BoxMesh.new(),CAPACITY,material,LIFETIME)

func select(car:Node3D,range_sq:float)->void:
	if range_sq>RADIUS*RADIUS or not car.is_visible_in_tree():return
	if car.has_meta("burning") or car.has_meta("rolling"):return
	var id:=Fleet.design(car)
	if id<0 or id>=OUTLETS.size() or OUTLETS[id].is_empty():return
	var pos:=distances.bsearch(range_sq,false)
	if pos>=LIMIT:return
	active.insert(pos,car)
	distances.insert(pos,range_sq)
	if active.size()>LIMIT:
		active.pop_back()
		distances.remove_at(LIMIT)

func pulse(car:Node3D,dt:float,speed:float,humidity:float,driver:bool)->void:
	var id:=Fleet.design(car)
	if dt<=.0 or OUTLETS[id].is_empty():return
	var at:=Mount.frame(car)
	var key:=car.get_instance_id()
	if not engines.has(key):
		var fresh:=MotorState.new()
		fresh.heat=.0 if driver else .731
		fresh.phase=fposmod(float(id)*.317,.94)
		engines[key]=fresh
	var engine:=engines[key]
	if engine.seen!=frame-1 or engine.previous.origin.distance_squared_to(at.origin)>25. or dt>.36:
		if engine.last>=.0:
			engine.heat*=exp(-maxf(.0,elapsed-engine.last)/116.) if driver else 1.
		engine.previous=at
		engine.speed=speed
		engine.push=.0
	var thrust:=clampf((absf(speed)-absf(engine.speed))/maxf(dt*7.1,.0001),.0,1.)
	engine.push=lerpf(engine.push,thrust,1.-exp(-dt*(16. if thrust>engine.push else 4.8)))
	engine.heat=minf(1.,engine.heat+dt*(.016+.038*engine.push+.0012*absf(speed)))
	var cold:=1.-smoothstep(.0,.94,engine.heat)
	var strength:=(.036+.593*humidity+.431*cold+.22*engine.push)*(1.-smoothstep(3.,17.,absf(speed)))
	var interval:=1./(5.3+2.27*engine.push+1.84*cold)
	var brake:bool=car.get_meta("braking_lens",false)
	var power:Vector4=car.get_meta("lamp_power",Vector4.ONE)
	engine.phase+=minf(.1,dt)/interval
	while engine.phase>=1.:
		engine.phase-=1.
		if strength<.067:continue
		var age:=engine.phase*interval
		var sample_pose:=engine.previous.interpolate_with(at,clampf(1.-age/dt,.0,1.))
		var flow:=minf(1.,.23*cold+engine.push)
		var batch:Array=OUTLETS[id]
		var gain:=strength*(.791 if batch.size()==4 else 1.)
		for nozzle:Vector3 in batch:
			var origin:=sample_pose
			origin.origin=sample_pose*nozzle
			var back:=power.z if nozzle.x<.0 else power.w
			var shade:float=-gain if back>.23 and brake else gain
			clouds.emit(origin,Vector3(flow,clampf(speed,-16.,16.),shade),age)
			generated+=1
		engine.cycles+=1
	engine.last=elapsed
	engine.speed=speed
	engine.previous=at
	engine.seen=frame

func advance(g:Node3D,dt:float)->void:
	if dt<=.0:return
	frame+=1
	elapsed+=dt
	if dt>.36 or g.immersion.active:
		clouds.clear()
		return
	clouds.advance(dt)
	active.clear()
	distances.clear()
	if frame%300==0:
		for id in engines.keys():
			if not is_instance_id_valid(id) or elapsed-engines[id].last>360.:engines.erase(id)
	var player:Node3D=g.current_car
	var eye:Vector3=g.camera.global_position
	if player:select(player,-1.)
	for car:Node3D in g.vehicle_obstacles:
		if car==player or car.has_meta("stolen") or not car.has_meta("road_speed"):continue
		select(car,eye.distance_squared_to(car.global_position))
	var air:Vector4=g.city.weather.air
	var humidity:float=clampf(.39*air.y+.861*air.z+(.259 if g.city.night else .0),.0,1.)
	for car:Node3D in active:
		var velocity:float=car.get_meta("speed" if car==player else "road_speed",.0)
		pulse(car,dt,velocity,humidity,car==player)
	if clouds.size()>0:
		var wind:Vector3=g.wind
		material.set_shader_parameter("draft",Vector2(wind.x,wind.z).limit_length(1.9)*.61)
