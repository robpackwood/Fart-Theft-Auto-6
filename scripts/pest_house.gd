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
var treats:Array[MeshInstance3D]=[]

func _furnish(finish:ShaderMaterial)->void:
	# The cottage shares its subdivision's floor plan. No heist props or
	# patrols here. Waffle plates give the swarms an obvious food source.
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

func _draw_bug(batch:MultiMesh,n:int,bug:Swarm.Roach,t:float)->void:
	var beat:=bug.phase+t*bug.pace*(29. if bug.fleeing or bug.next<bug.path.size() else 13.)
	var axis:=Basis(Vector3.UP,-bug.angle-PI*.5).scaled(Vector3.ONE*bug.size)
	var lift:=.0
	if batch==colony and treats[bug.room].visible:
		var gap:=bug.pos.distance_to(Swarm.FOOD[bug.room])
		lift=.031*(1.-smoothstep(.2,.31,gap))+.066*(1.-smoothstep(.14,.23,gap))
	batch.set_instance_transform(n,Transform3D(axis,floor_at(bug.pos,.042+lift+.004*absf(sin(beat)))))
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
	for i in motion.size():
		var puff:=motion[i]
		var f:float=1.-job.cloud_left/job.LIFE
		var age:=f-i*.019
		puff.visible=front and age>.0 and age<.81
		if not puff.visible:continue
		var axis:Vector2=Vector2.from_angle(i*2.4)*job.radius*(.28 if i%3==0 else .71)
		var distance:float=bugs.map.reach(job.source,axis)
		puff.position=floor_at(job.source+axis*distance,.57+age*.72)
		puff.scale=Vector3.ONE*(.6+job.radius*.62)*(.71+age*.46)
		puff.material_override.set_shader_parameter("age",age/.81)
