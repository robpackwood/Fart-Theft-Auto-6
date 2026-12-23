extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

# Two independent closed tracks. Each circuit is 37 pitches of straight run
# plus two half turns around the 19-tooth final drive. Local forward is -Z.
const PITCH:=.201
const COUNT:=56
const STRAIGHT:=18.5*PITCH
const RADIUS:=19.*PITCH/TAU
const AXLE:=RADIUS+.078
const GAUGE:=1.354
const LENGTH:=COUNT*PITCH
const ROLLERS:=[.314,.178,.568,RADIUS]
const PARTS:=["RoadWheel","ReturnWheel","Idler","Sprocket"]
const PER_SIDE:=[4,2,1,1]
const Plate:=preload("res://scripts/mission_prop.gd")

var paint:=ShaderMaterial.new()
var shadow:MeshInstance3D
var body:MeshInstance3D
var horn:MeshInstance3D
var shoes:MultiMesh
var wheels:Array[MultiMesh]=[]
var trail:=preload("res://scripts/pier_imprints.gd").new(PITCH,GAUGE,STRAIGHT)
var travel:=Vector2.ZERO
var turns:Array[Vector2]=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var previous:=Transform3D.IDENTITY
var honk:=.0
var brake:=.0
var velocity:=.0
var landing:=.0
var pitch:=.0
var load_factor:=.0
var crank:=.0

func _batch(key:String,count:int)->MultiMesh:
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.mesh=load("res://assets/missions/"+key+".res")
	data.instance_count=count
	var draw:=MultiMeshInstance3D.new()
	draw.name=key
	draw.multimesh=data
	draw.material_override=paint
	# Positions move within a known track envelope. No per-frame AABB scan.
	draw.custom_aabb=AABB(Vector3(-1.87,-.025,-2.6),Vector3(3.74,1.47,5.2))
	add_child(draw)
	return data

func build(ground:MeshInstance3D)->void:
	shadow=ground
	shadow.position.y=.011
	ObjectValues.write(shadow, &"tread_run",STRAIGHT*.5)
	ObjectValues.write(shadow, &"axle_centers",Vector4(GAUGE,-STRAIGHT*.5,GAUGE,STRAIGHT*.5))
	ObjectValues.write(shadow, &"body_half",Vector2(1.486,2.17))
	name="TOOT01"
	paint.shader=preload("res://scripts/motor_pool.gdshader")
	paint.set_shader_parameter("enamel",preload("res://assets/detail/coach_enamel.res"))
	paint.set_shader_parameter("casting",preload("res://assets/detail/crawler_iron.res"))
	paint.set_shader_parameter("bright",preload("res://assets/detail/brightwork.res"))
	body=Plate.mount(self,preload("res://assets/missions/NorthPier.res"),paint)
	horn=Plate.mount(body,preload("res://assets/missions/Sousaphone.res"),paint,Vector3.UP*1.775)
	var flag:=Plate.mount(body,preload("res://assets/missions/PierFlag.res"),paint,Vector3(-.9,1.757,1.497))
	flag.extra_cull_margin=.82
	shoes=_batch("TrackShoe",COUNT*2)
	for i in PARTS.size():wheels.append(_batch(PARTS[i],PER_SIDE[i]*2))

# Sample the continuous centreline by arc length. Each link stays rigid.
# With positive travel the ground run moves towards +Z under the vehicle.
static func link(at:float,x:float)->Transform3D:
	var d:=fposmod(at,LENGTH)
	var offset:=STRAIGHT*.5
	if d<STRAIGHT:
		return Transform3D(Basis.IDENTITY,Vector3(x,.078,d-offset))
	d-=STRAIGHT
	var arc:=d/RADIUS
	if d>=PI*RADIUS:
		d-=PI*RADIUS
		if d<STRAIGHT:
			return Transform3D(Basis(Vector3.RIGHT,PI),Vector3(x,AXLE+RADIUS,offset-d))
		arc=PI+(d-STRAIGHT)/RADIUS
		offset=-offset
	return Transform3D(Basis(Vector3.RIGHT,-arc),Vector3(x,AXLE-RADIUS*cos(arc),offset+RADIUS*sin(arc)))

func _rotate_tracks(delta:Vector2)->void:
	travel=(travel+delta).posmod(LENGTH)
	for k in wheels.size():turns[k]=(turns[k]-delta/float(ROLLERS[k])).posmod(TAU)
	for i in 2:
		var x:float=GAUGE*(-1. if i==0 else 1.)
		for j in COUNT:shoes.set_instance_transform(i*COUNT+j,link(travel[i]+j*PITCH,x))
		var mount:=Basis(Vector3.UP,PI) if i==0 else Basis.IDENTITY
		for k in wheels.size():
			var axle:=Basis(Vector3.RIGHT,turns[k][i])*mount
			var n:int=PER_SIDE[k]
			for j in n:
				var center:=Vector3(x,AXLE,STRAIGHT*(.5 if k==3 else -.5))
				if k==0:center=Vector3(x,.43,(float(j)-1.5)*.68)
				if k==1:center=Vector3(x,1.079,(float(j)-.5)*1.36)
				wheels[k].set_instance_transform(i*n+j,Transform3D(axle,center))

func reset(truck:Node3D,charge:float)->void:
	transform=Transform3D.IDENTITY
	ObjectValues.write(shadow, &"airborne",.0)
	body.transform=Transform3D.IDENTITY
	horn.rotation=Vector3.ZERO
	previous=truck.transform
	trail.reset()
	travel=Vector2.ZERO
	turns.fill(Vector2.ZERO)
	velocity=.0
	honk=.0
	landing=.0
	pitch=.0
	brake=.0
	load_factor=.0
	crank=.0
	paint.set_shader_parameter("engine",Vector3.ZERO)
	_rotate_tracks(Vector2.ZERO)
	paint.set_shader_parameter("motion",Vector4.ZERO)
	paint.set_shader_parameter("air_line",Vector3(charge,0,0))

# Integrate phase rather than multiplying elapsed time by current RPM.
# Acceleration, reversing, or pivoting under load cannot rewind the fans.
func _engine(dt:float,speed:float,spin:float,accel:float)->void:
	if dt<=.0:return
	var torque:=absf(speed)*.061+absf(spin)*.285+maxf(.0,signf(speed)*accel)*.027
	var demand:=clampf(torque,.0,1.)
	load_factor=lerpf(load_factor,demand,1.-exp(-dt*(8.31 if demand>load_factor else 4.94)))
	crank=fposmod(crank+dt*TAU*(3.7+5.4*load_factor),TAU*4.)
	# Exhaust pulses alternate between banks. Counterweights close the
	# flaps as the engine returns to idle. Angle is limited by the stop.
	var lift:=.161+.979*load_factor
	var flutter:=(.129-.054*load_factor)*sin(crank)
	paint.set_shader_parameter("engine",Vector3(lift+flutter,lift-flutter,crank*.25))

func advance(truck:Node3D,dt:float,clock:float,speed:float,spin:float,charge:float,airborne:bool)->void:
	# Read displacement after collision clamping. A stopped vehicle can still
	# pivot, and making a U-turn never resets either belt to the same phase.
	var run:float=(previous.origin-truck.position).dot(truck.basis.z)
	var yaw:float=previous.basis.z.signed_angle_to(truck.basis.z,Vector3.UP)
	var delta:=Vector2(run-yaw*GAUGE,run+yaw*GAUGE)
	trail.roll(previous,truck.transform,travel,delta,clock,airborne)
	previous=truck.transform
	if absf(run)+absf(yaw)>.000001:
		_rotate_tracks(delta)
	var accel:=clampf((speed-velocity)/maxf(.001,dt),-15.,15.)
	if absf(velocity)>absf(speed)+.044:brake=1.
	_engine(dt,speed,spin,accel)
	velocity=speed
	brake=move_toward(brake,.0,dt*3.1)
	honk=move_toward(honk,.0,dt*3.75)
	landing=move_toward(landing,.0,dt*1.47)
	var spring:=landing*landing
	var rolling:=minf(1.,absf(speed)*.071)
	pitch=lerpf(pitch,.00065*accel,minf(1.,dt*6.))
	body.position.y=-.027*spring*cos(19.*landing)+.003*rolling*sin(clock*22.)
	body.rotation.x=.0041*rolling*sin(clock*16.4)+pitch+.009*spring*sin(26.*landing)
	body.rotation.z=lerpf(body.rotation.z,-.0012*speed*spin,minf(1.,dt*8.))
	horn.rotation.x=.012*rolling*sin(clock*11.4)+.039*spring*sin(26.*landing)+.053*honk
	horn.rotation.y=lerpf(horn.rotation.y,clampf(-spin*.053,-.11,.11),minf(1.,dt*4.5))
	paint.set_shader_parameter("motion",Vector4(clock,speed,spin,brake))
	paint.set_shader_parameter("air_line",Vector3(charge,honk,landing))
	ObjectValues.write(shadow, &"airborne",position.y)
	if not airborne:rotation.x=.0
