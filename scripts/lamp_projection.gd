extends RefCounted

# One instanced volume for each active pair of low beams. The headlight
# housing is already a child of the moving chassis on every model.
const Mount:=preload("res://scripts/lamp_mounts.gd")
const Fleet:=preload("res://scripts/fleet.gd")
const LIMIT:=10
const REACH:=24.
const FAR:=48.
var beams:MultiMesh
var holder:MultiMeshInstance3D
var active:Array[Node3D]=[]
var close:Array[Node3D]=[]
var distances:=PackedFloat32Array()

const REAR:=1
const WHITE:=2
const INDICATOR:=3
const HALOGEN:=4
const LED:=0
var returns:MultiMesh
var sources:=0
var signals:MultiMesh
var lit_pairs:=0

func wet_road(owner:Node3D)->void:
	returns=MultiMesh.new()
	returns.transform_format=MultiMesh.TRANSFORM_3D
	returns.use_custom_data=true
	returns.mesh=BoxMesh.new()
	# Front pair, rear pair, reversing pair and up to two indicators.
	returns.instance_count=8*LIMIT
	returns.visible_instance_count=0
	var pool:=MultiMeshInstance3D.new()
	pool.name="ReflectedLamps"
	pool.multimesh=returns
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.ignore_occlusion_culling=true
	pool.extra_cull_margin=32.
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/lamp_return.gdshader")
	material.set_shader_parameter("bitumen_field",preload("res://assets/detail/tar.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		material.set_shader_parameter("impacts",load("res://assets/detail/capillary_wave.res"))
	material.render_priority=-20
	pool.material_override=material
	owner.add_child(pool)

func reflect_lamp(ground:Transform3D,pose:Transform3D,offset:Vector3,side:float,kind:int,strength:float,water:float)->void:
	if strength<.001:return
	offset.x*=side
	var emitter:=pose*offset
	var frame:=ground.basis
	var height:float=frame.y.dot(emitter-ground.origin)
	if offset.z<.0:
		frame.z=-frame.z
		frame.x=-frame.x
	returns.set_instance_transform(sources,Transform3D(frame,emitter))
	returns.set_instance_custom_data(sources,Color(float(kind),strength,maxf(.09,height),water))
	sources+=1

func reflections(car:Node3D,pose:Transform3D,id:int,power:Vector4,night:bool,water:float,energy:float)->void:
	# The grade belongs to the road, while the bulbs move with the chassis.
	var ground:=car.global_transform
	var braking:bool=car.get_meta("braking_lens",false)
	var reversing:bool=car.get_meta("reversing_lens",false)
	var turn:float=car.get_meta("indicator_side",.0)
	var stop:=1. if braking else (.194 if night else .0)
	var head:=HALOGEN if Mount.PROFILE[id]==Mount.REFLECTOR else LED
	if not night:energy*=.34
	for i in 2:
		var side:float=2.*i-1.
		var back:=energy*power[i+2]
		var front:=energy*power[i]
		if night and water>.058:
			reflect_lamp(ground,pose,Mount.FRONT[id],side,head,1.16*front,water)
		reflect_lamp(ground,pose,Mount.REAR[id],side,REAR,back*stop,water)
		if reversing:reflect_lamp(ground,pose,Mount.REVERSE[id],side,WHITE,.754*back,water)
		if turn==side:
			var indicator:Vector3=Mount.REAR[id]
			indicator.x+=.064
			reflect_lamp(ground,pose,indicator,side,INDICATOR,back*.663,water)
			indicator=Mount.FRONT[id]
			indicator.x+=.076
			reflect_lamp(ground,pose,indicator,side,INDICATOR,front*.596,water)

# Two compact volumes per car at most. Share the brake pair's coverage
# with the amber lamp. The second volume is only for a front turn signal.
func signal_mount(owner:Node3D)->void:
	signals=MultiMesh.new()
	signals.transform_format=MultiMesh.TRANSFORM_3D
	signals.use_custom_data=true
	signals.mesh=BoxMesh.new()
	signals.instance_count=LIMIT*2
	signals.visible_instance_count=0
	var pool:=MultiMeshInstance3D.new()
	pool.name="SignalSpill"
	pool.multimesh=signals
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.ignore_occlusion_culling=true
	pool.extra_cull_margin=4.
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/brake_spill.gdshader")
	material.render_priority=-19
	pool.material_override=material
	owner.add_child(pool)

func pair(frame:Transform3D,width:float,range_m:Vector2,watts:Color)->void:
	frame.basis=frame.basis*Basis.from_scale(Vector3(width,range_m.x,range_m.y))
	signals.set_instance_transform(lit_pairs,frame)
	signals.set_instance_custom_data(lit_pairs,watts)
	lit_pairs+=1

func signal_spill(g:Node3D,car:Node3D,pose:Transform3D,id:int,power:Vector4,strength:float)->void:
	var fade:=1.-smoothstep(16.,24.,g.camera.global_position.distance_to(pose.origin))
	if fade<=.0:return
	var gain:float=fade*strength*(1. if g.city.night else .19)
	var stop:float=1. if car.get_meta("braking_lens",false) else (.109 if g.city.night else .0)
	var turn:float=car.get_meta("indicator_side",.0)
	for end in (2 if turn!=.0 else 1):
		var socket:Vector3=Mount.REAR[id] if end==0 else Mount.FRONT[id]
		var frame:=Transform3D(pose.basis,pose*Vector3(.0,socket.y,socket.z))
		var left:=power.z if end==0 else power.y
		var right:=power.w if end==0 else power.x
		if end!=0:
			# Rotate right and back together to preserve culling.
			frame.basis=Basis(-pose.basis.x,pose.basis.y,-pose.basis.z)
			turn=-turn
			stop=.0
		var watts:=Color(left*stop,right*stop,left*.716 if turn<.0 else .0,right*.716 if turn>.0 else .0)*gain
		if watts.r+watts.g+watts.b+watts.a<.003:continue
		var limit:=Vector2.ONE*2.68
		for i in 2:
			if watts[i]+watts[i+2]<.045:continue
			var origin:=frame.origin+frame.basis.x*socket.x*(i*2.-1.)
			var target:=origin+frame.basis.z*2.68
			var hit:Vector3=g.city.camera_clearance(origin,target,close,car)
			limit[i]=origin.distance_to(hit)+.14
		pair(frame,socket.x,limit,watts)

func mount(owner:Node3D)->void:
	signal_mount(owner)
	wet_road(owner)
	beams=MultiMesh.new()
	beams.transform_format=MultiMesh.TRANSFORM_3D
	beams.use_custom_data=true
	beams.mesh=BoxMesh.new()
	beams.instance_count=LIMIT
	beams.visible_instance_count=0
	holder=MultiMeshInstance3D.new()
	holder.name="DippedBeams"
	holder.multimesh=beams
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.ignore_occlusion_culling=true
	holder.extra_cull_margin=32.
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://scripts/dipped.gdshader")
	glass.set_shader_parameter("dipped",preload("res://assets/detail/lowbeam.res"))
	glass.render_priority=-21
	holder.material_override=glass
	owner.add_child(holder)

func rank(car:Node3D,range_sq:float)->void:
	var pos:=distances.bsearch(range_sq,false)
	if pos>=LIMIT:return
	distances.insert(pos,range_sq)
	active.insert(pos,car)
	if active.size()>LIMIT:
		active.pop_back()
		distances.remove_at(LIMIT)

func project(g:Node3D)->void:
	active.clear()
	distances.clear()
	close.clear()
	sources=0
	lit_pairs=0
	var night:bool=g.city.night
	var water:float=g.city.weather.film
	if (not night and water<.096) or g.immersion.active:
		returns.visible_instance_count=0
		signals.visible_instance_count=0
		beams.visible_instance_count=0
		return
	var camera:Vector3=g.camera.global_position
	var current:Node3D=g.current_car
	if current and current.is_visible_in_tree():
		rank(current,-1.)
		close.append(current)
	for car:Node3D in g.vehicle_obstacles:
		if car==current or not car.visible:continue
		var d:=camera.distance_squared_to(car.global_position)
		if d>(FAR+REACH)*(FAR+REACH):continue
		close.append(car)
		if d>FAR*FAR:continue
		if night:
			if not car.get_meta("running_lamps",false):continue
		elif not (car.get_meta("braking_lens",false) or car.get_meta("reversing_lens",false) or car.get_meta("indicator_side",.0)!=.0):continue
		rank(car,d)
	var count:=0
	for car:Node3D in active:
		if car.has_meta("rolling") or car.has_meta("burning"):continue
		var output:Vector4=car.get_meta("lamp_power",Vector4.ONE)
		var pose:=Mount.frame(car)
		var id:=Fleet.design(car)
		var strength:=1.-smoothstep(32.,FAR,camera.distance_to(pose.origin))
		if car!=current:strength*=.773
		if strength<.001:continue
		reflections(car,pose,id,output,night,water,strength)
		signal_spill(g,car,pose,id,output,strength)
		if not night or output.x+output.y<.001:continue
		var centre:Vector3=Mount.FRONT[id]
		var width:=centre.x
		centre.x=.0
		var origin:=pose*centre
		var dir:=-pose.basis.z
		var dx:=pose.basis.x*width
		var reach:=origin+dir*REACH
		if g.camera.is_position_behind(origin) and g.camera.is_position_behind(reach) and g.camera.is_position_behind(reach+dx*21.) and g.camera.is_position_behind(reach-dx*21.):
			continue
		# Test the cones independently. The camera query already knows
		# about building setbacks, cars and breakable roadside fixtures.
		var left:=origin-dx
		var right:=origin+dx
		var a:Vector3=g.city.camera_clearance(left,reach-dx,close,car)
		var b:Vector3=g.city.camera_clearance(right,reach+dx,close,car)
		var basis:=pose.basis*Basis.from_scale(Vector3(width,1.+Mount.PROFILE[id],1.))
		beams.set_instance_transform(count,Transform3D(basis,origin))
		beams.set_instance_custom_data(count,Color(strength*output.x,strength*output.y,left.distance_to(a),right.distance_to(b)))
		count+=1
	beams.visible_instance_count=count
	returns.visible_instance_count=sources
	signals.visible_instance_count=lit_pairs
