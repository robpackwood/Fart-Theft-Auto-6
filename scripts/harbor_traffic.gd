extends "res://scripts/harbor_hull.gd"
# Two continuous, oppositely directed circuits. Distances are baked once
# so every vessel keeps a constant speed around the headlands.
const CRAFT:=[11,7]
const SPEED:=[10.4,-6.85]
const KEEL:=[6.5,10.8]
const DYES:=["16808e","df442f","1c4577","ecad2e","288bb8","942744","0a6a56"]
var routes:Array[Curve3D]=[]
var vessels:Array[MeshInstance3D]=[]
var nearby:=false
var chart:ShaderMaterial
var shown:=0

func prepare(parent:Node3D,island:RefCounted,ocean:ShaderMaterial)->void:
	_world=Node3D.new()
	_world.name="HarborFleet"
	parent.add_child(_world)
	chart=ocean
	_paint.shader=preload("res://scripts/coastal_landmarks.gdshader")
	_paint.set_shader_parameter("masonry",preload("res://assets/materials/white_stucco_02_diff.jpg"))
	_paint.set_shader_parameter("plate",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	_paint.set_shader_parameter("names",preload("res://assets/vessel_names.res"))
	for k in 2:
		var mesh:=craft(k==1)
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
			ship.set_instance_shader_parameter("enamel",paint(k,i))
			ship.set_instance_shader_parameter("registry",vessels.size())
			ship.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
				craft_pose=Vector4(center.x,center.z,dir.x,dir.z)
				pigment=paint(k,i)
		var key:="skiff" if k==0 else "ferry"
		chart.set_shader_parameter(key,craft_pose)
		if craft_pose!=Vector4.ZERO:chart.set_shader_parameter(key+"_paint",Vector3(pigment.r,pigment.g,pigment.b))

func weather(is_storm:bool)->void:
	_paint.set_shader_parameter("storm",is_storm)
