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

func mount(owner:Node3D)->void:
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
	if not g.city.night or g.immersion.active:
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
		if d>FAR*FAR or not car.get_meta("running_lamps",false):continue
		rank(car,d)
	var count:=0
	for car:Node3D in active:
		if car.has_meta("rolling") or car.has_meta("burning"):continue
		var output:Vector4=car.get_meta("lamp_power",Vector4.ONE)
		if output.x+output.y<.001:continue
		var pose:=Mount.frame(car)
		var id:=Fleet.design(car)
		var centre:Vector3=Mount.FRONT[id]
		var width:=centre.x
		centre.x=.0
		var origin:=pose*centre
		var dir:=-pose.basis.z
		var dx:=pose.basis.x*width
		var reach:=origin+dir*REACH
		if g.camera.is_position_behind(origin) and g.camera.is_position_behind(reach) and g.camera.is_position_behind(reach+dx*21.) and g.camera.is_position_behind(reach-dx*21.):
			continue
		var scale:=1.-smoothstep(32.,FAR,camera.distance_to(origin))
		if car!=current:scale*=.773
		if scale<.001:continue
		# Test the cones independently. The camera query already knows
		# about building setbacks, cars and breakable roadside fixtures.
		var left:=origin-dx
		var right:=origin+dx
		var a:Vector3=g.city.camera_clearance(left,reach-dx,close,car)
		var b:Vector3=g.city.camera_clearance(right,reach+dx,close,car)
		var basis:=pose.basis*Basis.from_scale(Vector3(width,1.+Mount.PROFILE[id],1.))
		beams.set_instance_transform(count,Transform3D(basis,origin))
		beams.set_instance_custom_data(count,Color(scale*output.x,scale*output.y,left.distance_to(a),right.distance_to(b)))
		count+=1
	beams.visible_instance_count=count
