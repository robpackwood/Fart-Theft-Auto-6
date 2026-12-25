extends Node3D
const Plan:=preload("res://scripts/heist_floor.gd")
const Watch:=preload("res://scripts/heist_watch.gd")
const Props:=preload("res://scripts/breezy_pines.gd")
const Surface:=preload("res://scripts/interior_finishes.gd")
const LAYER:=1<<15
const HEIGHTS:=[.939,.932,.063,.04]
const TILE:=Color("142133")
const SUN:=Color("ffb04c")
const SKY:=Color("36dbf7")
const DANGER:=Color("ff5044")
const HERO:=Color("94ffd8")
var actors:Array[Node3D]=[]
var loot:Array[MeshInstance3D]=[]
var places:Array[Vector3]=[]
var motion:Array[MeshInstance3D]=[]
const Cuckoo:=preload("res://scripts/cuckoo.gd")
var roost:=Cuckoo.new()
var bird:=Cuckoo.new()
var bob:MeshInstance3D
var pack:MeshInstance3D
var carried:MeshInstance3D
var loose_bob:MeshInstance3D
var trail:=ImmediateMesh.new()
var ink:=StandardMaterial3D.new()
var room_env:=Environment.new()
var art:RefCounted
var rng:=RandomNumberGenerator.new()
var mask_lights:Array[OmniLight3D]=[]
var wash:Array[MeshInstance3D]=[]
var facade:MeshInstance3D
const EXIT_CALL:=4.87
var feature:OmniLight3D
var flash:OmniLight3D
var halo:OmniLight3D

static func floor_at(point:Vector2,y:=.055)->Vector3:
	return Vector3(point.x,y,point.y)

func _light(p:Vector3,tint:Color,energy:float,distance:float,shadow:=false)->OmniLight3D:
	var node:=OmniLight3D.new()
	node.position=p
	node.light_color=tint
	node.light_energy=energy
	node.omni_range=distance
	node.omni_attenuation=1.21
	node.shadow_enabled=shadow
	node.shadow_blur=1.45
	node.light_size=.17
	node.layers=LAYER
	node.light_cull_mask=LAYER
	add_child(node)
	return node

func build(game:Node3D,map:Plan,number:="3195")->void:
	art=game.art
	name="BreezyPines"+number
	rng.seed=3195
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/room_finish.gdshader")
	Surface.dress(finish)
	Surface.tune(finish,7,Color("a3b183"),5.55,7.9)
	Surface.contacts(finish,map.contacts)
	finish.set_shader_parameter("branch",true)
	var props:=Props.new()
	props.room()
	props.mount(self,finish).name="The family treasures"
	preload("res://scripts/deli_order.gd").serve(self,Vector3(-5.089,.982,-.05),1).rotation.y=.199
	var garden:=Props.new()
	garden.garden()
	garden.mount(self,finish).name="Front garden"
	garden._sign(self,number,Vector3(-1.936,.791,9.909),.077,.255,Props.PALE)
	_furnish(finish)
	# Cones, sound waves and rings use a single unshaded floor overlay.
	var marks:=MeshInstance3D.new()
	marks.mesh=trail
	marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.extra_cull_margin=12.
	add_child(marks)
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	ink.vertex_color_use_as_albedo=true
	ink.vertex_color_is_srgb=true
	# Bounded density volumes live entirely on the mission layer. No
	# city-space collision tests, no street emitters or secondary blasts.
	for i in 7:
		var cloud:=MeshInstance3D.new()
		var fog:=preload("res://scripts/gas_plume.gd").fit(cloud)
		var angle:=TAU*(i-1)/6.+.274
		fog.set_shader_parameter("circulation",Basis(Vector3.UP,angle))
		fog.set_shader_parameter("shear",Vector3(.091*sin(angle),.057,.084*cos(angle)))
		cloud.hide()
		add_child(cloud)
		motion.append(cloud)
	for item in find_children("*","GeometryInstance3D",true,false):item.layers=LAYER
	room_env.background_mode=Environment.BG_COLOR
	room_env.background_color=Color("111323")
	room_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	room_env.ambient_light_color=Color("ffeae6")
	room_env.ambient_light_energy=.31
	room_env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	room_env.tonemap_exposure=1.21
	room_env.tonemap_white=4.
	room_env.ssao_enabled=true
	room_env.ssao_radius=.623
	room_env.ssao_intensity=1.71
	room_env.ssao_detail=.44
	_light(Vector3(-5.51,3.58,-1.09),Color("ffd8a2"),3.37,6.68,true)
	_light(Vector3(4.63,3.06,-.964),Color("ffb07c"),3.82,6.82,true)
	_light(Vector3(-.67,3.14,2.72),Color("fee4ae"),3.75,6.74,true)
	_light(Vector3(-1.66,2.48,-4.59),Color("f68375"),1.33,4.66)
	_light(Vector3(5.08,1.68,-4.177),Color("ffd576"),.78,2.32)
	for x in [-6.43,3.86,6.68]:_light(Vector3(x,2.14,-5.042),Color("7ec6ff"),.98,4.84)
	for p:Vector2 in Plan.COVER:mask_lights.append(_light(floor_at(p,1.451)+Vector3.LEFT*.32,SKY,1.1,3.78))
	for side in [-1.,1.]:
		for z in [6.127,8.418]:
			_light(Vector3(side*1.117,1.016,z),Color("ffb05e"),.283,3.8)
		_light(Vector3(side*7.86,5.8,2.3),Color("79abff"),1.286,10.7)
	_light(Vector3(1.78,3.134,9.376),Color("b9d6ff"),1.08,5.39,true)
	feature=_light(Vector3(-1.453,2.481,6.647),Color("ffc281"),.0,3.97,true)
	flash=_light(Vector3.ZERO,Color("ff5637"),.0,4.3)
	halo=_light(Vector3.ZERO,Color("ffe578"),.42,1.6)

func _furnish(finish:ShaderMaterial)->void:
	var road:=Props.new()
	road.front()
	facade=road.mount(self,finish)
	road._sign(facade,"NO SOLICITING",Vector3(-.019,1.513,6.361),.116,.803,Props.PALE)
	facade.hide()
	var leather:=Props.new()
	leather.satchel()
	pack=leather.mount(self,finish)
	for i in 3:
		var item:=Props.new()
		item.loot(i)
		var site:=floor_at(Plan.TARGETS[i],HEIGHTS[i])
		places.append(site)
		var good:=item.mount(self,finish,site)
		loot.append(good)
		if i==0:item._sign(good,"TIPS",Vector3(.0,.183,.164),.082,.22,Props.INK)
		if i==2:
			var clock:=Props.new()
			clock.pendulum()
			bob=clock.mount(good,finish,Vector3(.0,1.154,.188))
			carried=MeshInstance3D.new()
			carried.mesh=good.mesh
			carried.material_override=finish
			pack.add_child(carried)
			loose_bob=MeshInstance3D.new()
			loose_bob.mesh=bob.mesh
			loose_bob.material_override=finish
			loose_bob.position=bob.position
			carried.add_child(loose_bob)
			roost.make(good,finish)
			bird.make(carried,finish)
	for i in 2:
		var spinner:=Props.new()
		for j in 5:
			var angle:=j*TAU/5.
			spinner.oval(Vector3(sin(angle)*.188,.0,cos(angle)*.188),Vector3(.06,.012,.061),[Props.PALE,Props.SAGE,Props.ROSE][j%3],.0,.0,Props.FOAM,8)
		wash.append(spinner.mount(self,finish,Vector3(-7.388+i*.968,1.215,4.84)))
		var p:=Node3D.new()
		p.name="Rita" if i==0 else "Ed"
		var variant:=13 if i==0 else 8
		p.set_meta("index",variant)
		p.set_meta("flee",.0)
		add_child(p)
		art.person(p,Color("d04456") if i==0 else Color("4898b9"),variant)
		art.contact_shadow(p,Vector2(.46,.43))
		art.pause_when_hidden(p)
		actors.append(p)

func _dot(p:Vector2,col:Color,h:=.057)->void:
	trail.surface_set_color(col)
	trail.surface_add_vertex(floor_at(p,h))

func _bar(a:Vector2,b:Vector2,width:float,tint:Color)->void:
	var tangent:=(a-b).normalized().orthogonal()*(width*.5)
	_dot(a-tangent,tint)
	_dot(a+tangent,tint)
	_dot(b-tangent,tint)
	_dot(b-tangent,tint)
	_dot(a+tangent,tint)
	_dot(b+tangent,tint)

func _loop(at:Vector2,r:float,width:float,tint:Color,dash:=false,angle:=.0)->void:
	var last:=at+Vector2.from_angle(angle)*r
	for i in 48:
		var next:=at+Vector2.from_angle(angle+(i+1)*TAU/48.)*r
		if not dash or i%3:_bar(last,next,width,tint)
		last=next

func _cone(person:Watch)->void:
	var path:=person.sight()
	var tint:=SUN.lerp(DANGER,minf(1.,person.suspicion*2.4))
	var base:=Color(tint,.31)
	var outside:=Color(tint,.11)
	var line:=Color(tint,.77)
	for i in path.size():
		if i==0 or i==path.size()-1:_bar(person.at,path[i],.026,line)
		if i==0:continue
		_dot(person.at,base)
		_dot(path[i-1],outside)
		_dot(path[i],outside)
		_bar(path[i-1],path[i],.024,line)
	if person.stage==Watch.FOLLOW:_loop(person.last_heard,.314,.038,Color(SUN,.86),true)
	if person.seeing:_loop(person.at,.394,.046,DANGER)

func paint(job:Node3D)->void:
	var time:float=job.time
	var success:bool=job.host.finished
	facade.visible=success and job.host.clear_time>=1.47
	feature.light_energy=2.67 if facade.visible else .0
	bob.rotation.z=.237*sin(4.21*time)
	roost.sing(-.112+.009*sin(5.*time))
	bird.sing(job.host.clear_time-EXIT_CALL if success else 4.19-job.chime if job.chime>3.2 else -job.chime)
	pack.visible=job.stage>=1
	if pack.visible:
		pack.global_transform=job.hero.body.global_transform
		carried.visible=job.stage==3
		var swing:float=sin(job.hero.stride)*job.hero.speed
		var shout:=.0 if job.chime<3.19 else pow(sin(8.37*(job.chime-3.19)),2.)*.104
		var tilt:=smoothstep(1.98,3.46,job.host.clear_time) if success else .0
		var axis:=Basis(Vector3.BACK,.135*swing+shout-.08*tilt)*Basis(Vector3.UP,-1.036*tilt)
		carried.transform=Transform3D(axis.scaled_local(Vector3.ONE*.411),Vector3(.016+.032*tilt,.021,.312))
		loose_bob.rotation.z=bob.rotation.z-swing*.932

	for i in 2:
		wash[i].rotation.y=time*(3.4+2.75*i)
		var resident:Watch=job.people[i]
		actors[i].position=floor_at(resident.at,.018)
		actors[i].rotation.y=-resident.facing-PI*.5
		art.animate(actors[i],clampf(resident.speed*.275,.0,.61),resident.speed)
		mask_lights[i].light_energy=1.12+.156*sin(time*8.35+i)
	trail.clear_surfaces()
	if not success or job.wave>.0:trail.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	if not success:
		for who in job.people:_cone(who)
		for p:Vector2 in Plan.COVER:
			_loop(p,job.MUFFLE,.034,Color(SKY,.68),true,time*.27)
		_loop(job.pos,.418,.059,HERO)
		if job.stage==3:_loop(Plan.TARGETS[3],.92,.066,Color(SUN,.96))
	if job.wave>.0:
		var f:float=1.-job.wave/job.RING_TIME
		_loop(job.origin,(1.-pow(1.-f,2.))*job.radius,.055,Color(SKY if job.quiet else SUN,(1.-f)*.85))
	if not success or job.wave>.0:trail.surface_end()
	halo.position=floor_at(Plan.TARGETS[job.stage],1.452)
	halo.light_energy=.62+sin(time*4.88)*.192
	flash.position=floor_at(job.pos,1.5)
	flash.light_energy=2.8*(.5+.5*sin(time*19.)) if job.busted>.0 else .0
	_disperse(job.map,job.puff_at,job.gas_left/1.24,.87,false)

# Clip the footprint of each billow against solid partitions as it grows.
# Doors still pass gas. Low furniture stays inside the volume and occludes
# it per pixel, while high counters push the flow up their faces.
static func _confine(plan:Plan,at:Vector2,r:float)->Rect2:
	var box:=Rect2(at-Vector2.ONE*r,Vector2.ONE*2.*r)
	for wall:Rect2 in plan.cover:
		if not box.intersects(wall):continue
		var delta:=at-at.clamp(wall.position,wall.end)
		if delta.is_zero_approx():return Rect2()
		var edge:=box.end
		var axis:=delta.abs().max_axis_index()
		if delta[axis]<.0:edge[axis]=wall.position[axis]
		else:box.position[axis]=wall.end[axis]
		box.end=edge
	return box

func _disperse(plan:Plan,source:Vector2,left:float,radius:float,wide:bool)->void:
	for i in motion.size():
		var puff:=motion[i]
		var age:=1.-left-(.024*i if wide else .035*i)
		var span:=.862 if wide else .747
		puff.visible=left>.0 and age>0. and age<span
		if not puff.visible:continue
		age/=span
		var axis:=Vector2.from_angle(TAU*(i-1)/6.+.274)
		var spread:=radius*(.416+.312*smoothstep(.0,.64,age))
		var offset:=axis*spread if i else Vector2.ZERO
		var stop:=plan.reach(source,offset) if i else 1.
		var travel:=offset*stop*.974
		var r:=minf(radius,.142+radius*(.312 if i else .588)*(.59+age))
		var box:=_confine(plan,source+travel,r)
		if not box.has_area() or minf(box.size.x,box.size.y)<.052:
			puff.hide()
			continue
		var lift:=(.17+.245*axis.x)*age+.414*age*age+.288*(1.-stop)
		var height:=minf(2.18,(.291+r*1.725)*(1.+.442*(1.-stop)))
		puff.position=floor_at(box.get_center(),maxf(.481+height*.156+lift,height*.503))
		puff.scale=Vector3(box.size.x,height,box.size.y)
		var density:=(.786 if i else .986) if wide else (.625 if i else .873)
		puff.material_override.set_shader_parameter("state",Vector4(age,density,.833+3.681*i,.189 if wide else .294))
