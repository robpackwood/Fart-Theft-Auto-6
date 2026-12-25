extends Node3D

const Mount:=preload("res://scripts/lamp_mounts.gd")
const Fleet:=preload("res://scripts/fleet.gd")
const ObjectValues := preload("res://scripts/object_values.gd")

const Relief:=preload("res://scripts/relief.gd")
const EFFECT := preload("res://scripts/tire_effect.gdshader")
const RUBBER_ROLL := 1.056
const MAX_MARKS := 100
var deposits:=preload("res://scripts/road_deposits.gd").new()
var quad := QuadMesh.new()
const MAX_SPRAY:=112
const WindowFX := preload("res://scripts/effect_window.gd")
const SPARKS_PER_HIT:=9
const MAX_SPARKS:=SPARKS_PER_HIT*6
var marks:WindowFX
var droplets:WindowFX
var flash:WindowFX
var tread:MultiMesh
var mist:MultiMesh
var sparks:MultiMesh
var clock:=0.
var shutter:=preload("res://scripts/spoke_shutter.gd").new()
var manifold:=preload("res://scripts/manifold.gd").new()
var projection:=preload("res://scripts/lamp_projection.gd").new()
var rubber:ShaderMaterial
var water:ShaderMaterial
var glow:=ShaderMaterial.new()

func _ready()->void:
	shutter.mount(self)
	projection.mount(self)
	manifold.mount(self)
	rubber=ShaderMaterial.new()
	rubber.shader=EFFECT
	water=ShaderMaterial.new()
	water.shader=preload("res://scripts/tread_water.gdshader")
	rubber.set_shader_parameter("bitumen_field",preload("res://assets/detail/tar.res"))
	marks=WindowFX.new(self,"TireTracks",quad,MAX_MARKS,rubber,13.)
	droplets=WindowFX.new(self,"TireSpray",preload("res://assets/detail/tyre_fan.res"),MAX_SPRAY,water,.67)
	glow.shader=preload("res://scripts/impact_spark.gdshader")
	flash=WindowFX.new(self,"ImpactSparks",quad,MAX_SPARKS,glow,.43)
	tread=marks.batch
	mist=droplets.batch
	sparks=flash.batch

# Ring buffer holds up to six simultaneous impacts. Stage all trajectories
# once so a pileup doesn't need per-particle tweens or shader materials.
func spark_shower(at:Vector3,away:Vector3,eye:Quaternion)->void:
	for i in SPARKS_PER_HIT:
		var a:=float(i)*2.39996+clock*3.6
		var v:=away*(1.64+.18*i)+Vector3(sin(a)*2.4,1.14+.25*i,cos(a)*2.4)
		var size:=Vector3(.055,.25,.19)*(1.-float(i)*.046)
		var pose:=Basis(eye)*Basis(Vector3.BACK,a)*Basis.from_scale(size)
		flash.emit(Transform3D(pose,at),v)

func advance(dt:float)->void:
	clock=fposmod(clock+dt,TAU/3.6)
	flash.advance(dt)
	marks.advance(dt)
	droplets.advance(dt)
	if not nearby.is_empty() and dt>.0:_settle_traffic(dt)

const Dynamics := preload("res://scripts/driving_dynamics.gd")
const Suspension := preload("res://scripts/vehicle_suspension.gd")
var dynamics: Dynamics
var suspension: Suspension
var active_car: Node3D
const Ride:=preload("res://scripts/traffic_ride.gd")
const NEAR:=34.
const FAR:=45.
var nearby:Dictionary[Node3D,Ride]={}

func control(car:Node3D)->Dynamics:
	if car!=active_car:
		if active_car:release_driver(active_car)
		active_car=car
		dynamics=Dynamics.new()
		if nearby.has(car):
			var ride:=nearby[car]
			suspension=ride.axle
			ride.handover(dynamics)
			nearby.erase(car)
		else:
			suspension=Suspension.new()
			suspension.mount(car)
	return dynamics

func release_driver(car:Node3D,park:=false)->void:
	if not car:return
	if car!=active_car:
		_finish_jolt(car)
		return
	if park and car.visible and suspension.support.contact[suspension.support.contact.max_axis_index()]>.019:
		# Keep a parked car upright on its actual tires, even when
		# two of them have stopped on the sidewalk.
		var ride:=Ride.new()
		ride.axle=suspension
		ride.tune(suspension.design)
		ride.previous=car.position
		ride.heading=car.rotation.y
		ride.steer_angle=dynamics.steer_angle
		ride.pitch=dynamics.pitch
		ride.bank=dynamics.bank
		nearby[car]=ride
		car.set_meta("yaw_rate",.0)
		car.set_meta("side_speed",.0)
		car.set_meta("tire_slip",.0)
	else:
		suspension.settle(car)
	dynamics=null
	suspension=null
	active_car=null

func _rig(car:Node3D)->Ride:
	if not nearby.has(car):
		var ride:=Ride.new()
		ride.mount(car)
		nearby[car]=ride
	return nearby[car]

func _in_range(g:Node3D,car:Node3D)->bool:
	var limit:=FAR if nearby.has(car) else NEAR
	return (car.position.distance_squared_to(g.player.position)<limit*limit or
		car.position.distance_squared_to(g.camera.position)<limit*limit)

func follow_road(g:Node3D,car:Node3D,distance:float,turn:float,dt:float)->bool:
	if car==active_car or car.has_meta("race_drive") or car.has_meta("rolling"):return false
	if not car.visible or not _in_range(g,car):
		_finish_jolt(car)
		return false
	_rig(car).move(car,g.city,distance,turn,dt)
	return true

func jolt(car:Node3D,kick:Vector3)->void:
	if kick.length_squared()<.4 or car==active_car or car.has_meta("rolling") or car.has_meta("race_drive"):return
	if car.visible and _in_range(get_parent(),car):
		_rig(car).apply_impulse(car,kick)

func _finish_jolt(car:Node3D)->void:
	if not nearby.has(car):return
	nearby[car].axle.settle(car)
	nearby.erase(car)

func _settle_traffic(dt:float)->void:
	var g:=get_parent()
	for car in nearby.keys():
		if not is_instance_valid(car):
			nearby.erase(car)
			continue
		var ride:=nearby[car]
		if not car.visible or not _in_range(g,car) or car.has_meta("rolling"):
			_finish_jolt(car)
			continue
		# Moving cars receive their step with the actual wheel travel.
		# Finish the rebound at a stop using simulation time, including
		# the last few frames after a push or after the officer gets out.
		ride.idle+=dt
		# Outside the close band a route can defer the next full update
		# for 110 ms. A skipped tick must never appear as a stop.
		var delay:=.046 if ride.kicked else .15
		if ride.idle<maxf(delay,dt+.0001):continue
		if not ride.still:
			var age:=ride.idle
			ride.move(car,g.city,.0,.0,dt)
			ride.idle=age
		elif ride.previous.distance_squared_to(car.position)>.001 or absf(angle_difference(ride.heading,car.rotation.y))>.01:
			_finish_jolt(car)
		elif ride.idle>1.12 and ride.axle.support.contact.length_squared()<.0001:
			_finish_jolt(car)

func brake_lamps(car: Node3D, braking: bool) -> void:
	if car.has_meta("rear_lens"):
		if car.get_meta("braking_lens", false) != braking:
			car.set_meta("braking_lens", braking)
			var far:=car.get_node_or_null("Horizon") as MeshInstance3D
			if far:ObjectValues.write(far, "braking",braking)
			var rear_lens: ShaderMaterial = car.get_meta("rear_lens")
			rear_lens.set_shader_parameter("braking", braking)
			if car.has_meta("center_brake_lens"):
				var center_brake: ShaderMaterial = car.get_meta("center_brake_lens")
				center_brake.set_shader_parameter("braking", braking)
		return
	var lamps := car.get_node_or_null("BrakeLamps") as Node3D
	if lamps == null:
		if not braking:
			return
		lamps = Node3D.new()
		lamps.name = "BrakeLamps"
		car.add_child(lamps)
		var lens := BoxMesh.new()
		lens.size = Vector3(0.28, 0.077, 0.036)
		var red := StandardMaterial3D.new()
		red.albedo_color = Color("ff5b38")
		red.emission_enabled = true
		red.emission = Color("ff3520")
		red.emission_energy_multiplier = 1.7
		lens.material = red
		for side: float in [-1.0, 1.0]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = lens
			lamp.position = Vector3(side * 0.67, 0.72, 2.26*float(car.get_meta("length_ratio",1.)))
			lamps.add_child(lamp)
	lamps.visible = braking

func update_trail(car: Node3D, before: Vector3, after: Vector3, wet: bool, sliding: bool, camera: Camera3D, speed := 0.0, film:=1.) -> void:
	if wet:
		wet_trail(car,before,after,camera,speed,film,sliding)
		return
	var previous_heading: float = car.get_meta("trail_heading",car.rotation.y)
	var previous: Vector3 = car.get_meta("tire_sample",before)
	if not sliding or car.get_meta("tire_sample_wet",false) or previous.distance_squared_to(after)>16.0:
		car.set_meta("tire_sample",after)
		car.set_meta("trail_heading",car.rotation.y)
		car.set_meta("tire_sample_wet",wet)
		return
	var spacing := 0.43
	var motion := after-previous
	if motion.length_squared()<spacing*spacing:
		return
	# Each rear wheel draws its own arc. Include the change in heading so
	# the two ends of a mark are still joined through a handbrake turn.
	var turns := angle_difference(previous_heading,car.rotation.y)
	var samples := clampi(ceili(motion.length()/spacing),1,6)
	var axles: Array[Node3D] = car.get_meta("axles")
	var pattern := posmod(int(car.get_meta("series",0)),4)
	for wheel in axles:
		if wheel.position.z<0.0:
			continue
		var axle := Vector3(wheel.position.x,0.0,wheel.position.z)
		var start := previous + axle.rotated(Vector3.UP,previous_heading)
		# A turning vehicle covers different distances on each side.
		var phase: float = wheel.get_meta("print_phase",0.0)
		for i in samples:
			var fraction := float(i+1)/samples
			var center := previous.lerp(after,fraction)
			var end := center + axle.rotated(Vector3.UP,previous_heading+turns*fraction)
			if start.distance_squared_to(end)>0.0001:
				phase = _mark(start,end,phase,pattern)
			start = end
		wheel.set_meta("print_phase",phase)
	car.set_meta("tire_sample",after)
	car.set_meta("trail_heading",car.rotation.y)
	car.set_meta("tire_sample_wet",wet)

# Fixed rings. Reuse the oldest slot and let the shader integrate age,
# ballistic arcs and opacity. No per-emission nodes, tweens or materials.
func _mark(start:Vector3,end:Vector3,phase:=0.,pattern:=0)->float:
	start.y+=Relief.ground(start)
	end.y+=Relief.ground(end)
	var offset:=end-start
	var center:=(start+end)*.5+Vector3.UP*.022
	var along:=offset.normalized()
	var slope:=Relief.gradient(Vector2(center.x,center.z))
	var up:=Vector3(-slope.x,1,-slope.y)
	var across:=up.cross(along).normalized()
	var length_m:=offset.length()
	var basis:=Basis(across*.23,along*(length_m+.17),along.cross(across))
	# Include overlap in the quad but advance by actual contact distance.
	var print_at:=Vector3(fposmod(phase+length_m*.5,RUBBER_ROLL),pattern,0.)
	marks.emit(Transform3D(basis,center),print_at)
	return fposmod(phase+length_m,RUBBER_ROLL)

# Resample in metres. A large time step can cross two or more patches.
# Give each launch the fraction of that frame it has already travelled.
func wet_trail(car:Node3D,before:Vector3,after:Vector3,camera:Camera3D,speed:float,film:float,sliding:bool)->void:
	var fresh:bool=not car.has_meta("tire_sample") or not car.get_meta("tire_sample_wet",false)
	var from:Vector3=car.get_meta("tire_sample",before)
	var heading:=float(car.get_meta("trail_heading",car.rotation.y))
	fresh=fresh or from.distance_squared_to(before)>.01
	var phase:=.0 if fresh else float(car.get_meta("water_phase",.0))
	if fresh:heading=car.rotation.y
	car.set_meta("tire_sample",after)
	car.set_meta("trail_heading",car.rotation.y)
	car.set_meta("tire_sample_wet",true)
	var motion:=after-before
	motion.y=.0
	var travel:=motion.length()
	var close:=camera.global_position.distance_squared_to(after) if camera and camera.is_inside_tree() else .0
	if speed<3.5 or film<.103 or travel>4. or close>33.*33.:
		car.set_meta("water_phase",.0)
		return
	if travel<.0001:return
	var near:=close<14.*14.
	var interval:=.537 if near else 1.17
	phase=fposmod(phase,interval)
	var count:=floori((phase+travel)/interval)
	car.set_meta("water_phase",phase+travel-count*interval)
	if count<=0:return
	var axles:Array[Node3D]=car.get_meta("axles")
	var turn:=angle_difference(heading,car.rotation.y)
	var reverse:=motion.dot(car.basis.z)>.0
	var lit:bool=not reverse and car.get_meta("braking_lens",false)
	var power:Vector4=car.get_meta("lamp_power",Vector4.ONE)
	var strength:=clampf((speed-2.6)/20.4+(.14 if sliding else .0),.0,1.)
	for n in count:
		var distance:=(n+1)*interval-phase
		var fraction:=minf(distance/travel,1.)
		var center:=before.lerp(after,fraction)
		var orientation:=Basis(Vector3.UP,heading+turn*fraction)
		var age:=maxf(.0,(travel-distance)/speed)
		for hub:Node3D in axles:
			var first:bool=(hub.position.z<.0)!=reverse
			if first and not near:continue
			var contact:=orientation*Vector3(hub.position.x,.0,hub.position.z)
			var aft:=-(motion+Vector3.UP.cross(contact)*turn).normalized()
			if aft.length_squared()<.8:continue
			var side:=signf(hub.position.x)*(-1. if reverse else 1.)
			var brake:=lit and not first and (power.z if side<.0 else power.w)>.23
			_spray(center+contact,aft,side,strength,film,first,age,brake)

func _spray(at:Vector3,back:Vector3,side:float,strength:float,film:=1.,first:=false,age:=.0,brake:=false)->void:
	at.y+=Relief.ground(at)+.017
	var wheel:=Basis(Vector3.UP.cross(back),Vector3.UP,back)
	var index:=side*(2. if first else 3. if brake else 1.)
	droplets.emit(Transform3D(wheel,at),Vector3(strength,film,index),age)

func road_effects(g:Node3D,dt:float)->void:
	deposits.advance(g,dt)
	manifold.advance(g,dt)
	project_lamps(g)

func project_lamps(g:Node3D)->void:
	shutter.project(g.camera,self)
	projection.project(g)

func running_lamps(car: Node3D, night: bool, in_range: bool) -> void:
	set_running_lenses(car, night)
	var lamps := car.get_node_or_null("RunningLights") as Node3D
	if lamps == null:
		if not night:
			return
		lamps = Node3D.new()
		lamps.name = "RunningLights"
		car.add_child(lamps)
		var beam := SpotLight3D.new()
		Mount.configure(beam,Fleet.design(car),.0)
		beam.light_energy = 0.62
		lamps.add_child(beam)
		if not car.has_meta("wagon") and not car.has_meta("front_lens"):
			for side: float in [-1.0, 1.0]:
				_lens(lamps, Vector3(side * 0.68, 0.68, -2.28*float(car.get_meta("length_ratio",1.))), Color("fff1bf"))
				if not car.has_meta("rear_lens"):
					_lens(lamps, Vector3(side * 0.67, 0.67, 2.29*float(car.get_meta("length_ratio",1.))), Color("e34136"))
	lamps.visible = night
	lamps.get_child(0).visible = night and in_range
	if night and in_range:
		var power:Vector4=car.get_meta("lamp_power",Vector4.ONE)
		var offset:float=Mount.FRONT[Fleet.design(car)].x
		var spill:=lamps.get_child(0) as SpotLight3D
		spill.light_energy=.31*(power.x+power.y)
		spill.position.x=offset*(power.y-power.x)/maxf(.001,power.x+power.y)

func set_running_lenses(car: Node3D, lit: bool) -> void:
	if not car.has_meta("rear_lens"):
		return
	if car.get_meta("running_lamps", false) == lit:
		return
	car.set_meta("running_lamps", lit)
	var rear: ShaderMaterial = car.get_meta("rear_lens")
	rear.set_shader_parameter("lit", lit)
	if car.has_meta("front_lens"):
		var front: ShaderMaterial = car.get_meta("front_lens")
		front.set_shader_parameter("lit", lit)

func _lens(parent: Node3D, at: Vector3, color: Color) -> void:
	var lens := MeshInstance3D.new()
	var glass := BoxMesh.new()
	glass.size = Vector3(0.23, 0.064, 0.026)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = color
	glow.emission_enabled = true
	glow.emission = color
	glass.material = glow
	lens.mesh = glass
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.position = at
	parent.add_child(lens)

func turn_signal(car: Node3D, side: float, flash: bool) -> void:
	if car.has_meta("front_lens") and not car.has_meta("wagon"):
		var direction := signf(side) if flash else 0.0
		if car.get_meta("indicator_side", 0.0) != direction:
			car.set_meta("indicator_side", direction)
			car.get_meta("front_lens").set_shader_parameter("signal_side", direction)
			car.get_meta("rear_lens").set_shader_parameter("signal_side", direction)
		return
	if car.has_meta("indicator_lenses"):
		var active_side := signf(side) if flash else 0.0
		if car.get_meta("indicator_side", 0.0) != active_side:
			car.set_meta("indicator_side", active_side)
			var lenses: Array[ShaderMaterial] = car.get_meta("indicator_lenses")
			lenses[0].set_shader_parameter("lit", active_side < 0.0)
			lenses[1].set_shader_parameter("lit", active_side > 0.0)
		return
	var lamps := car.get_node_or_null("TurnSignals") as Node3D
	if lamps == null:
		if side == 0.0:
			return
		lamps = Node3D.new()
		lamps.name = "TurnSignals"
		car.add_child(lamps)
		for flank: float in [-1.0, 1.0]:
			var pair := Node3D.new()
			lamps.add_child(pair)
			_lens(pair, Vector3(flank * 0.83, 0.65, -2.22*float(car.get_meta("length_ratio",1.))), Color("ffac40"))
			_lens(pair, Vector3(flank * 0.83, 0.70, 2.27*float(car.get_meta("length_ratio",1.))), Color("ffac40"))
	lamps.get_child(0).visible = side < 0.0 and flash
	lamps.get_child(1).visible = side > 0.0 and flash

func reverse_lamps(car: Node3D, reversing: bool, night := false) -> void:
	var beam := car.get_node_or_null("ReverseBeam") as SpotLight3D
	if reversing and night and beam == null:
		beam = SpotLight3D.new()
		beam.name = "ReverseBeam"
		beam.rotation = Vector3(deg_to_rad(-17.0), PI, 0)
		beam.light_color = Color("d9eaff")
		Mount.reversing(car,beam,Fleet.design(car),car.get_meta("lamp_power",Vector4.ONE))
		beam.spot_range = 5.1
		beam.spot_angle = 40.0
		car.add_child(beam)
	if beam != null:
		beam.visible = reversing and night
	if car.get_meta("reversing_lens", false) == reversing:
		return
	car.set_meta("reversing_lens", reversing)
	if car.has_meta("front_lens") and not car.has_meta("wagon"):
		car.get_meta("front_lens").set_shader_parameter("reversing", reversing)
		return
	if car.has_meta("reverse_lens"):
		var finish: ShaderMaterial = car.get_meta("reverse_lens")
		finish.set_shader_parameter("lit", reversing)
		return
	var lamps := car.get_node_or_null("ReverseLights") as Node3D
	if lamps == null:
		if not reversing:
			return
		lamps = Node3D.new()
		lamps.name = "ReverseLights"
		car.add_child(lamps)
		for side: float in [-1.0, 1.0]:
			_lens(lamps, Vector3(side * 0.42, 0.68, 2.30*float(car.get_meta("length_ratio",1.))), Color("e1eeff"))
	lamps.visible = reversing
