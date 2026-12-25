extends "res://scripts/coastal_landmarks.gd"
# Two continuous, oppositely directed circuits. Distances are baked once
# so every vessel keeps a constant speed around the headlands.
const HULLS:=[preload("res://assets/detail/CoastLaunch.res"),preload("res://assets/detail/IslandFerry.res")]
const CRAFT:=[11,7]
const SPEED:=[10.4,-6.85]
const KEEL:=[6.5,10.8]
const DYES:=["16808e","df442f","1c4577","ecad2e","288bb8","942744","0a6a56"]
var routes:Array[Curve3D]=[]
var vessels:Array[MeshInstance3D]=[]
var nearby:=false
var chart:ShaderMaterial
var shown:=0
var glazing:=ShaderMaterial.new()
var spray:=ShaderMaterial.new()

func bow_drops()->MultiMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=450733
	var drops:=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	drops.mesh=QuadMesh.new()
	drops.instance_count=1900
	drops.custom_aabb=AABB(Vector3(-5.,-5.,-9.),Vector3(19.,11.,18.))
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	return drops

func prepare(parent:Node3D,island:RefCounted,ocean:ShaderMaterial)->void:
	_world=Node3D.new()
	_world.name="HarborFleet"
	parent.add_child(_world)
	chart=ocean
	spray.shader=preload("res://scripts/bow_spray.gdshader")
	spray.set_shader_parameter("froth",preload("res://assets/materials/sea_field.png"))
	var drops:=bow_drops()
	glazing.shader=preload("res://scripts/vessel_glass.gdshader")
	_paint.shader=preload("res://scripts/vessel.gdshader")
	_paint.set_shader_parameter("names",preload("res://assets/vessel_names.res"))
	for k in 2:
		var mesh:ArrayMesh=HULLS[k]
		var curve:=Curve3D.new()
		curve.bake_interval=3.
		curve.up_vector_enabled=false
		for i in 769:
			var a:float=(i%768)*TAU/768.+.033
			var farm:=1.-smoothstep(.31,.73,absf(angle_difference(a,PI)))
			var marina:=1.-smoothstep(.21,.62,absf(angle_difference(a,PI*.48)))
			var depth:=42.+marina*43.-farm*11. if k==0 else 92.+marina*34.+farm*63.
			var point:Vector2=island.shore(a,-depth)
			curve.add_point(Vector3(point.x,0.,point.y))
		curve.get_baked_length()
		routes.append(curve)
		for i in CRAFT[k]:
			var ship:=_mount("Launch%02d"%i if k==0 else "Ferry%02d"%i,mesh,Vector3.ZERO,0.,3+k,471.)
			ObjectValues.write(ship, "enamel",paint(k,i))
			ObjectValues.write(ship, "registry",vessels.size())
			var pane:=MeshInstance3D.new()
			pane.name="Cabin glass"
			pane.mesh=mesh.get_meta("panes")
			pane.material_override=glazing
			pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pane.extra_cull_margin=ship.extra_cull_margin
			ship.add_child(pane)
			ObjectValues.write(pane,"movement",3+k)
			var plume:=MultiMeshInstance3D.new()
			plume.name="Bow spray"
			plume.multimesh=drops
			plume.visibility_range_end=88.
			plume.material_override=spray
			plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plume.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			ship.add_child(plume)
			ObjectValues.write(plume,"movement",3+k)
			ship.hide()
			vessels.append(ship)
	_surface=null
	_world.hide()

func paint(k:int,i:int)->Color:
	return Color(DYES[(i*3+3*k)%DYES.size()])

func position_at(k:int,i:int,time:float)->Vector3:
	var route:=routes[k]
	var length:=route.get_baked_length()
	var distance:float=length*i/float(CRAFT[k])+time*SPEED[k]-(52. if k==1 else 0.)
	return route.sample_baked(fposmod(distance,length),false)

# Integrate the actual route backwards in metres. The launch travels
# the circuit in the opposite direction from the passenger ferry.
func wake_path(k:int,i:int,t:float)->PackedVector4Array:
	var line:=PackedVector4Array()
	line.resize(9)
	for j in line.size():
		var time:=t-10.*j/absf(SPEED[k])
		var p:=position_at(k,i,time)
		var dir:=(position_at(k,i,time+.55)-position_at(k,i,time-.55)).normalized()
		line[j]=Vector4(p.x,p.z,dir.x,dir.z)
	return line

func _clear()->void:
	_world.hide()
	shown=0
	nearby=false
	chart.set_shader_parameter("skiff",Vector4.ZERO)
	chart.set_shader_parameter("ferry",Vector4.ZERO)

func track(eye:Vector3,coast:float,time:float,lane_delay:=Vector2.ZERO)->void:
	if coast>565.:
		if nearby:_clear()
		return
	if not nearby:
		nearby=true
		_world.show()
	shown=0
	var index:=0
	for k in 2:
		var lane_time:=time+lane_delay[k]
		var nearest:=255.*255.
		var craft_pose:=Vector4.ZERO
		var pigment:=Color.BLACK
		var owner:=-1
		for i in CRAFT[k]:
			var ship:=vessels[index]
			index+=1
			var center:=position_at(k,i,lane_time)
			var gap:=eye.distance_squared_to(center)
			if gap>527.*527.:
				if ship.visible:ship.hide()
				continue
			var dir:=(position_at(k,i,lane_time+.55)-position_at(k,i,lane_time-.55)).normalized()
			ship.transform=Transform3D(Basis(dir,Vector3.UP,dir.cross(Vector3.UP)),center)
			if not ship.visible:ship.show()
			shown+=1
			if gap<nearest:
				nearest=gap
				owner=i
				craft_pose=Vector4(center.x,center.z,dir.x,dir.z)
				pigment=paint(k,i)
		var key:="skiff" if k==0 else "ferry"
		chart.set_shader_parameter(key,craft_pose)
		if owner>=0:
			chart.set_shader_parameter(key+"_paint",Vector3(pigment.r,pigment.g,pigment.b))
			chart.set_shader_parameter(key+"_path",wake_path(k,owner,lane_time))

func weather(is_storm:bool)->void:
	_paint.set_shader_parameter("storm",is_storm)
