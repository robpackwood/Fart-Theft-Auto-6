extends Node3D

# A source stays fixed to the hot bodywork. Once emitted the soot has its
# own velocity, so a moving car can drive out from under its own column.
const MAX_SOOT:=22
const EMBERS:=88
const SOOT_TIME:=3.48
const Grain:=preload("res://scripts/material_grain.gd")
class Puff:
	var place:=Vector3.ZERO
	var motion:=Vector3.ZERO
	var age:=SOOT_TIME
	var size:=1.
	var alpha:=.0
	var phase:=.0

var smoke:Array[Puff]=[]
var cursor:=0
var clock:=0.
var timer:=0.
var rng:=RandomNumberGenerator.new()
var light:=OmniLight3D.new()
var furnace:=AudioStreamPlayer3D.new()
var contact:=MultiMeshInstance3D.new()
var column:=MultiMeshInstance3D.new()
var fire:=ShaderMaterial.new()
var soot:=ShaderMaterial.new()
var radius:=1.
var ready_to_see:=false
var muted:=false

func _make(node:MultiMeshInstance3D,mat:ShaderMaterial,count:int,span:Vector3)->void:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=QuadMesh.new()
	batch.instance_count=count
	batch.custom_aabb=AABB(-span,span*2.)
	for i in count:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	mat.set_shader_parameter("grain",Grain.grain())
	node.multimesh=batch
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end=199.
	add_child(node)

func setup(loop:AudioStream,scale_m:=1.,variant:=0)->void:
	radius=scale_m
	rng.seed=914007+variant*219
	fire.shader=preload("res://scripts/wreck_flare.gdshader")
	fire.set_shader_parameter("radius",radius)
	fire.render_priority=3
	soot.shader=preload("res://scripts/wreck_smoke.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		soot.set_shader_parameter("particle_volume",load("res://assets/detail/soot.res"))
	soot.render_priority=2
	_make(contact,fire,17+EMBERS,Vector3.ONE*7.*radius)
	_make(column,soot,MAX_SOOT,Vector3(55,28,55)*radius)
	column.multimesh.visible_instance_count=0
	for i in MAX_SOOT:smoke.append(Puff.new())
	light.light_color=Color("ff802d")
	light.shadow_enabled=false
	light.omni_range=7.8*radius
	light.omni_attenuation=1.16
	light.distance_fade_enabled=true
	light.distance_fade_begin=37.
	light.distance_fade_length=21.
	add_child(light)
	furnace.max_distance=52.*radius
	furnace.stream=loop
	furnace.max_db=-8.
	furnace.unit_size=6.5
	furnace.pitch_scale=rng.randf_range(.84,1.11)
	add_child(furnace)
	clear()

func clear()->void:
	hide()
	furnace.stop()
	muted=false
	furnace.stream_paused=false
	timer=0.
	cursor=0
	clock=0.
	ready_to_see=false
	for cloud in smoke:cloud.age=SOOT_TIME
	if column.multimesh:column.multimesh.visible_instance_count=0

func pause(state:bool)->void:
	if state==muted and furnace.stream_paused==state:return
	muted=state
	furnace.stream_paused=state

func _emit(at:Vector3,velocity:Vector3,amount:float,blast:float)->void:
	var p:=smoke[cursor]
	cursor=(cursor+1)%MAX_SOOT
	p.phase=rng.randf()
	var jitter:=Vector3.RIGHT.rotated(Vector3.UP,TAU*p.phase)
	p.place=at+jitter*radius*rng.randf_range(.05,.46)+Vector3.UP*.22*radius
	p.motion=(velocity*.27).limit_length(4.3)+jitter*(.49+blast*2.)+Vector3.UP*radius*rng.randf_range(1.96,3.15)
	p.age=0.
	p.size=rng.randf_range(.93,1.37)*radius*(1.+blast*.53)
	p.alpha=amount*rng.randf_range(.68,1.)

func step(dt:float,at:Vector3,velocity:Vector3,wind:Vector3,heat:float,fumes:float,pulse:=.0)->void:
	heat=clampf(heat,0.,1.)
	var draft:=(wind-velocity*.059).limit_length(1.34)
	if not ready_to_see:
		ready_to_see=true
		show()
	clock+=dt
	contact.position=at
	column.position=at
	contact.visible=heat>.015
	var energy:=Vector4(clock,heat,pulse,0.)
	if contact.visible:
		fire.set_shader_parameter("burn",energy)
		fire.set_shader_parameter("draft",draft)
	soot.set_shader_parameter("burn",energy)
	light.visible=heat>.041
	if light.visible:
		light.position=at+Vector3.UP*(.74+pulse*.71)*radius
		var flutter:=1.+.13*sin(clock*17.1)+.08*cos(clock*31.6)+.066*sin(clock*60.1)
		light.light_energy=(2.83*heat*flutter+9.55*pulse)*radius
		light.omni_range=radius*(5.3+heat*3.2+pulse*7.)
	if heat>.02:
		furnace.position=at
		furnace.volume_db=-12.5+linear_to_db(heat)
		if not muted and not furnace.playing:furnace.play(rng.randf_range(.0,5.))
	elif furnace.playing:furnace.stop()
	timer-=dt
	if fumes>.012 and timer<=0.:
		timer=.16
		_emit(at,velocity,fumes,pulse)
	var count:=0
	for p:Puff in smoke:
		if p.age>=SOOT_TIME:continue
		p.age+=dt
		var fraction:=minf(1.,p.age/SOOT_TIME)
		p.motion=p.motion.lerp(wind*2.78+Vector3.UP*2.13*radius,1.-exp(-dt*1.52))
		p.place+=p.motion*dt
		var shape:=p.size*(1.14+2.25*p.age-.294*p.age*p.age)
		var alpha:=p.alpha*smoothstep(.0,.28,p.age)*(1.-smoothstep(.26,1.,fraction))
		column.multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,p.place-at))
		column.multimesh.set_instance_custom_data(count,Color(fraction,alpha,p.phase,shape))
		count+=1
	column.multimesh.visible_instance_count=count
	column.visible=count>0
