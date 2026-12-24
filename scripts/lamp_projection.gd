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

func mount(owner:Node3D)->void:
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
	var night:bool=g.city.night
	var water:float=g.city.weather.film
	if (not night and water<.096) or g.immersion.active:
		returns.visible_instance_count=0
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
