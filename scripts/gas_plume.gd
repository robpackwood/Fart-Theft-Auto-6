extends Node3D

const LIFE := 2.8
const SHADER := preload("res://scripts/pulse.gdshader")
static var box:=BoxMesh.new()
var life := LIFE
var visual_only := false
var release_velocity := Vector3.ZERO
# Keep a horizontal footprint for visibility queries. Each billow entrains
# the surrounding air and rises as its initial jet dissipates.
var lift := 0.0
var buoyancy := 0.0
var current := Vector3.ZERO
var eddy := Vector3.ZERO
var strength := 1.0
var chamber:=MeshInstance3D.new()
var material:ShaderMaterial
var oriented:=false
var phase:=.0
var frame:=Basis.IDENTITY
const STILL:=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
var impulse:=STILL
var roll:=STILL

static func bind_cloud(surface:ShaderMaterial)->void:
	surface.set_shader_parameter("wisps",preload("res://assets/materials/vapor.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("particle_volume",load("res://assets/detail/billow.res"))

static func fit(shape:MeshInstance3D)->ShaderMaterial:
	shape.mesh=box
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint:=ShaderMaterial.new()
	paint.shader=SHADER
	paint.set_shader_parameter("pulse",preload("res://assets/detail/pulse_volume.res"))
	paint.set_shader_parameter("eddies",preload("res://assets/detail/eddies_volume.res"))
	shape.material_override=paint
	return paint

func _ready() -> void:
	chamber.name="Pulse"
	material=fit(chamber)
	add_child(chamber)

func restart()->void:
	oriented=false
	impulse=STILL
	roll=STILL
	life=LIFE
	visual_only=false
	release_velocity=Vector3.ZERO
	lift=0.
	buoyancy=0.
	current=Vector3.ZERO
	eddy=Vector3.ZERO
	strength=1.
	transform=Transform3D.IDENTITY
	show()

# Counter-rotating cores behind the two rear pillars and faster flow
# near the car's centreline. Local X is transverse and Z points up-road.
static func _velocity(p:Vector3)->Vector3:
	var out:=Vector3(.0,.0,1./(.89+.77*p.x*p.x+1.45*p.y*p.y+.156*p.z*p.z))
	for sign_x:float in [-1.,1.]:
		var x:=p.x-sign_x*.835
		var spin:=sign_x*.329/(.234+x*x+p.y*p.y)
		out.x-=p.y*spin
		out.y+=x*spin
	return out

func slipstream(offset:Vector3,speed:Vector3,weight:float)->void:
	speed.y=.0
	var v:=speed.length()
	if v<.5:return
	var forward:=speed/v
	var road:=Basis(Vector3.UP.cross(forward),Vector3.UP,forward)
	var center:=road.transposed()*(offset+Vector3.UP*(lift-.16))
	var gradient:=STILL
	# Sample six points around the centre, keeping only differential
	# motion. The original wind simulation owns translation and hits.
	for i in 3:
		var arm:=Basis.IDENTITY[i]*.54
		gradient[i]=(_velocity(center+arm)-_velocity(center-arm))*(minf(v,18.)*.413*weight/1.08)
	var wake:=road*gradient*road.transposed()
	for i in 3:impulse[i]+=wake[i]

func _air_turn(delta:float)->void:
	var decay:=exp(-4.69*delta)
	for i in 3:roll[i]=roll[i]*decay+impulse[i]*((1.-decay)/4.69)
	impulse=STILL
	var peak:=maxf(roll.x.length(),maxf(roll.y.length(),roll.z.length()))
	if peak>.64:roll*=.64/peak
	if peak<.0012:roll=STILL
	var change:=frame.transposed()*roll*frame
	var sample_space:=Basis.IDENTITY
	for i in 3:sample_space[i]-=change[i]
	material.set_shader_parameter("circulation",sample_space)

func drift(delta: float, breeze: Vector3, city: Node3D, _camera: Camera3D, decay_rate: float = 1.0, open_air := false) -> void:
	life -= delta * decay_rate
	var steps := maxi(1,ceili(delta*60.0))
	var h := delta/steps
	for step in steps:
		var last := current + release_velocity
		current = current.lerp(breeze,1.0-exp(-h*5.2))
		release_velocity *= exp(-h*1.82)
		var jet := current + release_velocity
		var move := (last+jet)*(0.5*h)
		var before := position
		position = before + move if open_air else city.slide(before,move,0.0)
		# Shelter from buildings. Roll the blocked flow back up the wall.
		var blocked := move-(position-before)
		var rise := strength*0.49 + blocked.length()/maxf(h,0.001)*0.42
		buoyancy = lerpf(buoyancy,rise,1.0-exp(-h*3.8))
		lift += buoyancy*h
		eddy = eddy.lerp(jet.cross(Vector3.UP),1.0-exp(-h*3.0))
	var airflow := current + release_velocity + Vector3.UP*buoyancy
	var age := clampf(1.0 - life / LIFE, 0.0, 1.0)
	if not oriented:
		var axis:=(release_velocity*Vector3(1.,0.,1.)).normalized()
		if axis.is_zero_approx():axis=Vector3.BACK
		frame=Basis(Vector3.UP.cross(axis),Vector3.UP,axis)
		phase=fposmod(global_position.dot(Vector3(4.93,2.04,3.57)),TAU)
		oriented=true
	_air_turn(delta)
	var flow:=frame.transposed()*airflow
	var shear:=Vector3(flow.x,.0,flow.z).limit_length(2.67)*(.079+.046*age)
	shear.y=clampf(frame.x.dot(eddy)*.061,-.21,.21)
	var span:=.83+1.19*smoothstep(.0,.149,age)+age*(1.792-.828*age)
	chamber.visible=age<.944
	if not chamber.visible:return
	span*=lerpf(1.,.751,smoothstep(.0,.49,1.-strength))
	var size:=Vector3(span,span*.786,span*1.17)*global_basis.get_scale().abs()
	var center:=global_position+Vector3.UP*(.768+lift)
	# Trim the box on each side against the same walls as the gas
	# simulation. Depth clipping handles people and vehicles inside it.
	if not open_air:
		for k in [0,2]:
			var v:Vector3=frame[k]*size[k]*.5
			var left:Vector3=city.camera_clearance(center,center-v)
			var right:Vector3=city.camera_clearance(center,center+v)
			size[k]=maxf(.18,left.distance_to(right))
			center=(right+left)*.5
	chamber.global_transform=Transform3D(frame.scaled_local(size),center)
	material.set_shader_parameter("state",Vector4(age,strength,phase,clampf((decay_rate-1.)*.41,.0,.92)))
	material.set_shader_parameter("shear",shear)
