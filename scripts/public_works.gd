extends RefCounted

# Use blank walls, clear of doors, attraction entrances and bus stops.
# Even at the bench end there is a through route behind the equipment.
const LOTS:=[Vector2i(-2,3),Vector2i(3,-4),Vector2i(0,2),Vector2i(-1,-3)]
const KIT:=preload("res://assets/detail/WaterMain.res")
const RANGE:=66.
var sites:Array[MeshInstance3D]=[]
var finish:=ShaderMaterial.new()

func setup(city:Node3D)->void:
	finish.shader=preload("res://scripts/public_works.gdshader")
	finish.set_shader_parameter("concrete",preload("res://assets/materials/concrete.res"))
	finish.set_shader_parameter("steel",preload("res://assets/materials/pressed.res"))
	for tile in LOTS:
		var zone:=MeshInstance3D.new()
		zone.name="Paving%d"%sites.size()
		zone.mesh=KIT
		zone.material_override=finish
		zone.position=Vector3((tile.x+.5)*city.BLOCK,.14,(tile.y+.5)*city.BLOCK+6.268)
		zone.visibility_range_end=114.
		zone.visibility_range_end_margin=6.
		city.add_child(zone)
		sites.append(zone)
		city.obstacle(zone,Vector3.ZERO,Vector2(3.006,1.069))
		for shape:Vector4 in [Vector4(-1.224,.551,1.063,.915),Vector4(.779,.802,.584,.63),Vector4(1.279,.438,.57,.94)]:
			var size:=Vector3(shape.y,shape.z,shape.w)
			var at:=Vector3(shape.x,.5*size.y,.0)
			city.register_camera_prop(zone,at,size)
			city.street_shadows.box(zone.to_global(at),size)
			var shadow:MeshInstance3D=city._prop_shadow(zone,Vector3(shape.x,.009,.0),Vector2(size.x*1.17,size.z*1.139))
			shadow.visibility_range_end=78.
			shadow.visibility_range_end_margin=5.

const Pose:=preload("res://scripts/breaker_pose.gd")
const BREAKER:=preload("res://assets/detail/PavementBreaker.res")
const UNIFORM:=[768,772,776,782]
var operators:Array[Operator]=[]

class Operator extends Node3D:
	var shapes:=[]
	var tool:=MeshInstance3D.new()
	var actor:=Node3D.new()
	var animator:AnimationPlayer
	var face:MeshInstance3D
	var assigned:=false
	var last:=-1.

	func assign(on:bool)->void:
		if on==visible:return
		visible=on
		animator.active=on
		face.set_process(false)
		for pair in shapes:
			if on:pair[0].append(pair[1])
			else:pair[0].erase(pair[1])
		last=-1.

	func animate(seconds:float,d2:float)->void:
		var close:=d2<21.*21.
		if face.is_processing()!=close:face.set_process(close)
		if not close and last>=.0 and absf(seconds-last)<.083:return
		last=seconds
		var clock:=fposmod(seconds,Pose.CYCLE)
		animator.seek(clock,true)
		tool.position.y=Pose.stroke(TAU*clock/Pose.CYCLE)

func staff(city:Node3D,art:RefCounted)->void:
	var library:AnimationLibrary
	for i in sites.size():
		var group:=Operator.new()
		group.name="Operator"
		sites[i].add_child(group)
		group.tool.mesh=BREAKER
		group.tool.material_override=finish
		group.tool.position.x=.044
		group.add_child(group.tool)
		var actor:=group.actor
		actor.position.x=group.tool.position.x-Pose.MOUNT
		actor.rotation.y=-PI*.5
		group.add_child(actor)
		art.person(actor,Color("344861"),UNIFORM[i],"Freight District")
		var model:Node3D=actor.get_meta("actor_model")
		model.scale=Vector3.ONE*model.scale.x
		model.position=Vector3.ZERO
		group.face=actor.get_meta("portrait")
		var player:AnimationPlayer=actor.get_meta("animation")
		if not library:
			var outfit:MeshInstance3D=group.face.outfit
			var rig:Skeleton3D=outfit.get_node(outfit.skeleton)
			library=Pose.new(outfit.skin,rig.global_basis.x.length(),3).take(player,outfit)
		player.stop()
		player.remove_animation_library(&"")
		player.add_animation_library(&"",library)
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play(Pose.Posture.IDLE)
		group.animator=player
		city._prop_shadow(actor,Vector3.UP*.012,Vector2(.581,.601))
		city.register_camera_prop(group,Vector3(-.293,.86,.0),Vector3(.701,1.72,.582),group)
		group.assign(false)
		operators.append(group)

func attend(city:Node3D,camera:Camera3D,seconds:float)->void:
	finish.set_shader_parameter("seconds",seconds)
	for i in operators.size():
		var worker:=operators[i]
		var p:=worker.global_position
		var d2:=camera.global_position.distance_squared_to(p)
		if d2>RANGE*RANGE:
			worker.assign(false)
			worker.assigned=false
			continue
		var minute:=int(city.clock_minutes)-i*17
		var open:bool=minute>=432 and minute<1032 and not city.wet
		# Keep shift changes out of shot. Batteries run through the night.
		if not worker.assigned or (d2>9. and not camera.is_position_in_frustum(p+Vector3.UP)):
			worker.assign(open)
			worker.assigned=true
		if worker.visible:worker.animate(seconds+i*1.717,d2)
