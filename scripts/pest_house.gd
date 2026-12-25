extends "res://scripts/heist_set.gd"

const ObjectValues := preload("res://scripts/object_values.gd")

const Swarm:=preload("res://scripts/pest_swarm.gd")
const Prop:=preload("res://scripts/mission_prop.gd")
const BAIT:=preload("res://assets/missions/Bait.res")
const WORKER:=preload("res://assets/missions/Roach.res")
const MONARCH:=preload("res://assets/missions/Queen.res")
const GREEN:=Color("c4ff50")
const AMBER:=Color("ffb12f")
var colony:=MultiMesh.new()
var royal:=MultiMesh.new()
var footprints:=MultiMesh.new()
var padding:=PlaneMesh.new()
var treats:Array[MeshInstance3D]=[]
var street_front:MeshInstance3D
var door_lamps:Array[OmniLight3D]=[]

func porch(active:bool)->void:
	if not street_front or street_front.visible==active:return
	street_front.visible=active
	for light in door_lamps:light.visible=active

func _furnish(finish:ShaderMaterial)->void:
	# The cottage shares its subdivision's floor plan. No heist props or
	# patrols here. Waffle plates give the swarms an obvious food source.
	var plaster:=ShaderMaterial.new()
	plaster.shader=preload("res://scripts/porch.gdshader")
	preload("res://scripts/surface_library.gd").timber(plaster)
	plaster.set_shader_parameter("steel",preload("res://assets/materials/pressed.res"))
	plaster.set_shader_parameter("tile",preload("res://assets/materials/white_stucco_02_diff.jpg"))
	street_front=MeshInstance3D.new()
	street_front.name="Number2875"
	street_front.position=Vector3(0.,0.,5.649)
	street_front.mesh=preload("res://assets/detail/BreezyPorch.res")
	street_front.material_override=plaster
	add_child(street_front)
	for side in [-1.,1.]:
		door_lamps.append(_light(Vector3(1.295*side,1.782,6.312),Color("ffd089"),1.62,3.783))
	porch(false)
	var enamel:=Prop.coating()
	# Keep the spent pump on the washing machine, clear of the escape lanes.
	var pump:=Prop.mount(self,preload("res://assets/missions/Fogger.res"),enamel,Vector3(-6.42,1.215,4.84))
	pump.rotation.y=-2.78
	for at:Vector2 in Swarm.FOOD:
		var tray:=Props.new()
		for j in 26:
			var offset:=Vector2.from_angle(j*2.4)*(.31+.034*j)
			tray.oval(floor_at(offset,.009),Vector3(.036,.024,.025),Props.OCHRE,.0,.0,Props.MAT,6)
		var crumbs:=tray.mount(self,finish,floor_at(at,.046))
		treats.append(crumbs)
		var plate:=Prop.mount(crumbs,BAIT,enamel,Vector3.DOWN*.005)
		plate.rotation.y=at.x
		ObjectValues.write(plate, "ink_shift",at.y)
	# Two instanced draws cover the entire colony, including the queen.
	_batch(colony,Swarm.TOTAL,false)
	_batch(royal,1,true)
	# A soft footprint closes the small gap between each moving body and
	# the floor, including the porch where the large lamps are behind it.
	var shape:=MultiMeshInstance3D.new()
	shape.name="UnderWings"
	padding.size=Vector2(.411,.566)
	footprints.transform_format=MultiMesh.TRANSFORM_3D
	footprints.mesh=padding
	footprints.instance_count=Swarm.TOTAL+1
	footprints.visible_instance_count=0
	shape.multimesh=footprints
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shape.material_override=ShaderMaterial.new()
	shape.material_override.shader=preload("res://scripts/contact_shadow.gdshader")
	shape.extra_cull_margin=.11
	add_child(shape)

func _batch(batch:MultiMesh,count:int,big:bool)->void:
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.mesh=MONARCH if big else WORKER
	batch.instance_count=count
	for i in count:batch.set_instance_color(i,Color.WHITE)
	batch.visible_instance_count=0
	var draw:=MultiMeshInstance3D.new()
	draw.name="Queen" if big else "Roaches"
	draw.multimesh=batch
	draw.extra_cull_margin=.16
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/roach.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("finish_wingcase",load("res://assets/detail/wingcase.res"))
	draw.material_override=material
	add_child(draw)

# Heights match the oak boards, rug edges, porch treads and paving in
# Breezy Pines. A short interpolation across each nosing keeps the feet
# in contact without three hard jumps on the way to the sidewalk.
static func deck_height(z:float)->float:
	var base:=.0085
	for i in 3:
		var edge:=9.242+.343*i
		base-=(.1075 if i==0 else .097)*smoothstep(edge-.07,edge+.087,z)
	return base-.0175*smoothstep(10.18,10.49,z)

static func contact(p:Vector2)->float:
	if p.y>5.51:
		var saddle:=1.-smoothstep(.076,.181,absf(p.y-5.64))
		return deck_height(p.y)+.033*saddle
	var rug:=.92-absf(p.x) if absf(p.y-1.67)<1.915 or absf(p.y-4.97)<.425 else -1.
	if absf(p.y+.22)<1.81:rug=maxf(rug,1.895-absf(p.x-5.06))
	if absf(p.y+3.63)<1.455:rug=maxf(rug,1.715-absf(p.x+.31))
	if absf(p.y+2.56)<.515:rug=maxf(rug,1.345-absf(p.x+5.12))
	return .012+.021*smoothstep(-.055,.021,rug)

func _draw_bug(batch:MultiMesh,n:int,bug:Swarm.Roach,t:float)->void:
	var beat:=bug.phase+t*bug.pace*(29. if bug.fleeing or bug.next<bug.path.size() else 13.)
	var axis:=Basis(Vector3.UP,-bug.angle-PI*.5).scaled(Vector3.ONE*bug.size)
	var lift:=.0
	if batch==colony and treats[bug.room].visible:
		var gap:=bug.pos.distance_to(Swarm.FOOD[bug.room])
		lift=.031*(1.-smoothstep(.2,.31,gap))+.066*(1.-smoothstep(.14,.23,gap))
	var h:=contact(bug.pos)+lift
	if bug.pos.y>8.9:
		var reach:=.186*bug.size
		var dz:=sin(bug.angle)*reach
		var nose:=deck_height(bug.pos.y+dz)
		var tail:=deck_height(bug.pos.y-dz)
		axis=axis*Basis(Vector3.RIGHT,atan2(nose-tail,reach*2.))
		h=maxf(h,(nose+tail)*.5)
	var sole:=floor_at(bug.pos,h+.0054)
	footprints.set_instance_transform(n if batch==colony else colony.visible_instance_count,Transform3D(axis,sole))
	batch.set_instance_transform(n,Transform3D(axis,sole+Vector3.UP*(.0028*absf(sin(beat))-.004)))
	batch.set_instance_custom_data(n,Color(beat,.51+.49*cos(bug.phase),0.,1.))

# Draw the same edge as the hit test. Walls and counters cast shadows into it.
func _front(job:Node3D,at:Vector2,r:float,colour:Color,preview:bool)->void:
	var last:=at
	for j in 65:
		var axis:=Vector2.from_angle(j*TAU/64.)*r
		var p:Vector2=at+axis*job.swarm.map.reach(at,axis)
		if j>0 and p.distance_squared_to(last)<.72:
			if not preview or j%3:_bar(last,p,.031 if preview else .053,colour)
			if not preview:
				_dot(at,Color(colour,.035),.058)
				_dot(last,Color(colour,.21*colour.a),.058)
				_dot(p,Color(colour,.21*colour.a),.058)
		last=p

func render(job:Node3D)->void:
	var bugs:Swarm=job.swarm
	var n:=0
	for bug in bugs.brood:
		if bug.gone:continue
		_draw_bug(colony,n,bug,job.time)
		n+=1
	colony.visible_instance_count=n
	var spotted:=bugs.mask==7 and not bugs.queen.gone
	if spotted:_draw_bug(royal,0,bugs.queen,job.time)
	royal.visible_instance_count=int(spotted)
	footprints.visible_instance_count=n+int(spotted)
	for i in treats.size():treats[i].visible=bugs.left[i]>0
	var target:=bugs.nearest(job.pos)
	halo.position=floor_at(target.pos,1.24)
	halo.light_color=AMBER
	halo.light_energy=.71 if not target.gone else .0
	trail.clear_surfaces()
	var front:bool=job.cloud_left>.0
	if not job.host.finished and (not bugs.queen.fleeing or front):
		trail.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
		if not bugs.queen.fleeing:
			_loop(job.pos,.38,.039,HERO)
			if not front:_front(job,job.pos,job.range_now(),Color(GREEN,.66),true)
			if spotted:_loop(bugs.queen.pos,.68,.055,AMBER,true,job.time*1.68)
		if front:_front(job,job.source,job.radius,Color(GREEN,job.cloud_left/job.LIFE),false)
		trail.surface_end()
	_disperse(bugs.map,job.source,job.cloud_left/job.LIFE,job.radius,true)
