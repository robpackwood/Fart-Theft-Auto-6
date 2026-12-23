extends RefCounted

# A visual callback to the club's duck-pond story. Six chicks use one
# skinned surface and a short history of the player's actual footfalls.
const MODELS:=preload("res://assets/interiors/ducks.res")
const Terrain:=preload("res://scripts/relief.gd")
const CALL:=preload("res://assets/odd_jobs/duckcall.ogg")
const ECHO:=preload("res://assets/odd_jobs/duckwind.ogg")
const SPLASH:=preload("res://assets/odd_jobs/duckhop.ogg")
const N:=6
const HOP:=.55
const STEP:=.446
const HOME_RANGE:=5.96
const LIMIT:=162.
const ANSWER:=.327
var brass:ShaderMaterial
var capital:ArrayMesh
var shadows:Array[MeshInstance3D]=[]
var pond:Node3D
var parent:MeshInstance3D
var chicks:Array[MeshInstance3D]=[]
var calls:Array[AudioStreamPlayer3D]=[]
var splash:AudioStreamPlayer3D
var puff:MeshInstance3D
var brood:Node3D
var family:=false
var clock:=.0
var answer:=-1.
var response:=0
var takeoff:=.0
var nest:Vector3
var radial:Vector3
var sweep:=.0
var steps:=PackedFloat32Array()
var history:=PackedVector3Array()
var distance:=.0
var nudges:=0

func _mesh(name:String)->ArrayMesh:
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,MODELS.surface_get_arrays(MODELS.surface_find_by_name(name)))
	return mesh

func column(lot:Node3D)->void:
	if not capital:
		capital=_mesh("Font")
		brass=ShaderMaterial.new()
		brass.shader=preload("res://scripts/park_bronze.gdshader")
		brass.set_shader_parameter("heritage",preload("res://assets/materials/heritage.res"))
	var pedestal:=MeshInstance3D.new()
	pedestal.name="GardenBronze"
	pedestal.mesh=capital
	pedestal.material_override=brass
	pedestal.visibility_range_end=71.
	lot.add_child(pedestal)

func _bird(name:String)->MeshInstance3D:
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://scripts/pond_flock.gdshader")
	skin.set_shader_parameter("plumage",preload("res://assets/materials/down.res"))
	skin.set_shader_parameter("adult",name=="Mallard")
	var body:=MeshInstance3D.new()
	body.mesh=preload("res://assets/missions/Mallard.res") if name=="Mallard" else preload("res://assets/missions/Duckling.res")
	body.material_override=skin
	body.visibility_range_end=49.
	body.visibility_range_end_margin=8.
	body.extra_cull_margin=.1
	body.name=name
	return body

func _sound(at:Node3D,tone:AudioStream,db:float)->AudioStreamPlayer3D:
	var a:=AudioStreamPlayer3D.new()
	a.stream=tone
	a.max_distance=24.
	a.unit_size=5.5
	a.volume_db=db
	at.add_child(a)
	return a

func build(city:Node3D,drake:Node3D)->void:
	pond=drake.get_parent()
	parent=_bird("Mallard")
	drake.add_child(parent)
	brood=Node3D.new()
	brood.name="Ducklings"
	city.add_child(brood)
	steps.resize(N)
	splash=_sound(brood,SPLASH,-21.)
	splash.max_polyphony=4
	# The little answer is a purely visual puff. It cannot alert a cop,
	# spend gas, start another chain reaction or hurt a passer-by.
	puff=MeshInstance3D.new()
	puff.mesh=QuadMesh.new()
	puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fog:=ShaderMaterial.new()
	fog.shader=preload("res://scripts/gas_plume.gdshader")
	fog.set_shader_parameter("face_viewer",true)
	fog.set_shader_parameter("wisps",preload("res://assets/materials/vapor.res"))
	puff.material_override=fog
	brood.add_child(puff)
	puff.hide()
	var sizes:=[.99,.83,.91,.86,.94,.786]
	var model:=_bird("Duckling")
	for i in N:
		var bird:=model if i==N-1 else model.duplicate(0) as MeshInstance3D
		bird.name="Duckling%d"%(i+1)
		bird.scale=Vector3.ONE*sizes[i]
		brood.add_child(bird)
		bird.set_instance_shader_parameter("coat",Vector3((i*3%7)*.151,(i*4%5)*.238,0.))
		chicks.push_back(bird)
		shadows.push_back(city._prop_shadow(brood,Vector3.ZERO,Vector2(.223,.152)*sizes[i]))
		shadows[i].hide()
		calls.push_back(_sound(bird,CALL if i<N-1 else ECHO,-13. if i<N-1 else -5.))
		calls[i].pitch_scale=[1.12,.937,1.246,.896,1.04,.847][i]
	unfollow()

func unfollow()->void:
	family=false
	answer=-1.
	history.clear()
	distance=.0
	nudges=0
	for a in calls:
		if a.playing:a.stop()
	if brood:brood.hide()
	if puff:puff.hide()

func _bank(i:int,theta:float)->Vector3:
	var r:=1.233+.083*sin(theta*2.+i*2.2)
	return nest+Vector3(cos(theta)*r,.515+.013*sin(i+theta*14.),sin(theta)*r)

func _float_at(i:int,t:float)->void:
	shadows[i].hide()
	var angle:=t*.37-.369*(i+1)
	var bird:=chicks[i]
	bird.position=_bank(i,angle)
	bird.rotation=Vector3(.081*sin(6.*t+i),-angle-PI*.5,.021*sin(4.*t+i))
	bird.set_instance_shader_parameter("step_pose",Vector4(t*5.2+i,.14,.0,.217*sin(2.7*t+i)))

func reply(at:Vector3,t:float)->void:
	if not pond or not pond.is_inside_tree():return
	nest=pond.global_position
	if not family:
		if nest.distance_to(at)>HOME_RANGE:return
		sweep=atan2(at.z-nest.z,at.x-nest.x)
		radial=Vector3(cos(sweep),0.,sin(sweep))
		takeoff=t
		history=PackedVector3Array([Vector3(at.x,0,at.z)])
		distance=.0
		family=true
		clock=.0
		brood.show()
		for i in N:_float_at(i,t)
	if answer<.0:
		answer=.0
		response=0
		nudges+=1

func _echo(dt:float)->void:
	if answer<.0:return
	answer+=dt
	if response<N and answer>=_delay(response):
		calls[response].play()
		response+=1
	if answer>_delay(N-1)+.879:answer=-1.

func _delay(i:int)->float:
	return (.614 if nudges==1 else .427)+ANSWER*i+(.327 if i==N-1 else .0)

# Arc-length samples, so fast and slow walkers leave the same spacing.
# When stationary at the pond, form a small fan on the rim instead.
func _trail(i:int,at:Vector3)->Vector3:
	var remain:=.632+i*STEP
	var p:=at
	for j in range(history.size()-1,-1,-1):
		var q:=history[j]
		var length:=p.distance_to(q)
		if length>remain:return p.lerp(q,remain/length)
		remain-=length
		p=q
	var fan:=.319*(i-2.5)
	var place:=nest+radial.rotated(Vector3.UP,fan)*2.293
	return p.lerp(place,smoothstep(.0,.573,remain))

func _land(city:Node3D,p:Vector3)->Vector3:
	var floor_y:float=city.wet_footstep_height(p)
	if floor_y<.0:floor_y=.237
	p.y=Terrain.ground(p)+floor_y-.011
	return p

func _wakes(pool:MeshInstance3D)->void:
	for i in 3:
		var a:=chicks[2*i].position-nest
		var b:=chicks[2*i+1].position-nest
		pool.set_instance_shader_parameter([&"pair_a",&"pair_b",&"pair_c"][i],Vector4(a.x,a.z,b.x,b.z))

func tick(city:Node3D,player:Vector3,on_foot:bool,dt:float,t:float)->void:
	if not pond:return
	nest=pond.global_position
	var here:=Vector3(player.x,0.,player.z)
	if family and (not on_foot or here.distance_to(nest)>LIMIT or here.distance_to(history[-1])>2.5):
		unfollow()
	if not family:
		if here.distance_squared_to(nest)>62.*62.:
			if brood.visible:brood.hide()
			return
		brood.show()
		for i in N:_float_at(i,t)
		_wakes(city.duck_basin)
		parent.set_instance_shader_parameter("step_pose",Vector4(t*3.1,.19,.0,.23*sin(2.37*t)))
		return
	clock+=dt
	_echo(dt)
	# The adult stops, opens its bill and watches the procession.
	var shock:=smoothstep(.21,.69,clock)*(1.-smoothstep(1.91,3.81,clock))
	parent.set_instance_shader_parameter("step_pose",Vector4(t*4.,.43,shock,.63*shock))
	if history[-1].distance_squared_to(here)>.083*.083:
		distance+=history[-1].distance_to(here)
		history.push_back(here)
		while history.size()>2 and distance>5.42:
			distance-=history[0].distance_to(history[1])
			history.remove_at(0)
	for i in N:_follow(city,i,here,dt,t)
	if clock<4.:_wakes(city.duck_basin)
	var elapsed:=answer-_delay(N-1)
	puff.visible=elapsed>=.0
	if puff.visible:
		var last:=chicks[-1]
		puff.position=last.position-last.basis.x*(.221+.432*elapsed)+Vector3.UP*(.126+.274*elapsed)
		puff.scale=Vector3.ONE*(.146+.553*smoothstep(.0,.491,elapsed))
		puff.material_override.set_shader_parameter("age",elapsed)

func _follow(city:Node3D,i:int,at:Vector3,dt:float,t:float)->void:
	var bird:=chicks[i]
	var age:=clock-.306*i
	var angle:=takeoff*.37-.369*(i+1)
	var rim:=sweep-.319*(i-2.5)
	var swim:=clampf(age/.818,.0,1.)
	var water:=_bank(i,lerp_angle(angle,rim,smoothstep(.0,1.,swim)))
	var goal:=_land(city,_trail(i,at))
	var p:=bird.position
	var walk:=.0
	var hop:=.0
	var previous:=p
	if age<.818:
		p=water
	elif age<.818+HOP:
		if age-dt<.818:
			splash.position=water
			splash.pitch_scale=.71+.124*i
			splash.play()
		var w:=(age-.818)/HOP
		var bank:=_land(city,nest+Vector3(cos(rim),0,sin(rim))*2.293)
		p=water.lerp(bank,w)
		hop=4.*w*(1.-w)
		p.y+=hop*.438
	else:
		var gap:=p.distance_to(goal)
		var speed:=clampf(gap*7.76,.0,9.73)
		var stride:=minf(gap,speed*dt)
		p=p.move_toward(goal,stride)
		steps[i]+=stride*19.
		walk=smoothstep(.023,.591,speed)
	var grounded:=age>=.818+HOP
	shadows[i].visible=grounded
	if grounded:
		shadows[i].position=p+Vector3.UP*.005
		shadows[i].rotation.y=bird.rotation.y
	var movement:=p-previous
	if movement.length_squared()<.001*dt*dt:movement=at-p
	var heading:=-atan2(movement.z,movement.x)
	var voice:=answer-_delay(i)
	var speak:=smoothstep(-.04,.031,voice)*(1.-smoothstep(.09,.234,voice))
	var last:=i==N-1 and answer>.0
	if last:speak+=smoothstep(.317,.404,voice)*(1.-smoothstep(.487,.627,voice))
	var jump:=speak*.097 if last else .0
	bird.position=p+Vector3.UP*jump
	var phase:=steps[i]+.36*t
	bird.rotation=Vector3(walk*.079*sin(phase),lerp_angle(bird.rotation.y,heading,1.-exp(-dt*13.)),
		.057*walk*sin(phase*2.)+.161*hop+.27*jump)
	bird.set_instance_shader_parameter("step_pose",Vector4(phase,walk,.43*hop+speak,.106*sin(t*3.6+i)))
