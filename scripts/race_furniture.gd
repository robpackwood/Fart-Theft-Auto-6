extends Node3D

# Keep a moving window of four physical gates. Pool the fabric, poles,
# housings and light strips across restarts and across all three routes.
const Line:=preload("res://scripts/race_line.gd")
const Relief:=preload("res://scripts/relief.gd")
const Casing:=preload("res://scripts/casing.gd")
const FABRIC:=preload("res://scripts/flag_cloth.gdshader")
const PRINT:=[preload("res://assets/print/race.png"),preload("res://assets/print/turn.png"),preload("res://assets/print/finish.png"),preload("res://assets/print/arrow.png")]
const GATES:=4
var route:Line
var sides:Array[Node3D]=[]
var signs:Array[Node3D]=[]
var finishes:Node3D
var casing:=Casing.new()
var flags:Array[MeshInstance3D]=[]
var lights:Array[MeshInstance3D]=[]
var surfaces:Array[Material]=[]
var strips:Array[Material]=[]
var textile:Mesh
var frame_mat:Material
var base_mat:Material
var mast:CylinderMesh
var beam:BoxMesh
var arrow:QuadMesh
var slot:=PackedInt32Array()

func _print(plate:int,streaming:=false,edge:=0.)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=FABRIC
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		mat.set_shader_parameter("ripstop",load("res://assets/detail/ripstop.res"))
	mat.set_shader_parameter("print_map",PRINT[plate])
	mat.set_shader_parameter("streaming",1. if streaming else 0.)
	mat.set_shader_parameter("edge",edge)
	mat.set_shader_parameter("glow",.74 if streaming else 1.2)
	return mat

func _mesh(parent:Node3D,m:Mesh,mat:Material,at:Vector3)->MeshInstance3D:
	var prop:=MeshInstance3D.new()
	prop.mesh=m
	prop.material_override=mat
	prop.position=at
	prop.visibility_range_end=223.
	prop.visibility_range_end_margin=5.
	parent.add_child(prop)
	return prop

func _mast(parent:Node3D,side:int)->void:
	var end:=1. if side else -1.
	casing.piece(parent,Vector3(0,.135,0),Vector3(.62,.34,.55),.086,base_mat)
	casing.piece(parent,Vector3(0,.332,0),Vector3(.36,.115,.34),.033,frame_mat)
	var pole:=_mesh(parent,mast,frame_mat,Vector3(0,2.587,0))
	pole.visibility_range_end=160.
	var ribbon:=_mesh(parent,textile,surfaces[side],Vector3(-.462*end,2.80,.04))
	ribbon.extra_cull_margin=.23
	flags.append(ribbon)
	var bar:=_mesh(parent,beam,strips[0],Vector3(0,2.59,.055))
	bar.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lights.append(bar)
	var cantilever:=_mesh(parent,beam,frame_mat,Vector3(-.46*end,4.905,0))
	cantilever.rotation.z=PI*.5
	cantilever.scale.y=.231

func _sign(holder:Node3D)->void:
	casing.piece(holder,Vector3.ZERO,Vector3(5.51,1.412,.165),.061,base_mat,165.)
	for i in [-1.,1.]:
		var stand:=_mesh(holder,mast,frame_mat,Vector3(i*2.16,-1.68,-.113))
		stand.scale.y=.75
	_mesh(holder,arrow,surfaces[5],Vector3(.0,.0,.092))

func _build()->void:
	frame_mat=casing.metal(Color("8591a5"),.21,.24)
	base_mat=casing.metal(Color("121522"),.35,.41)
	mast=CylinderMesh.new()
	mast.top_radius=.044
	mast.bottom_radius=.064
	mast.radial_segments=8
	mast.rings=1
	mast.height=4.74
	beam=BoxMesh.new()
	beam.size=Vector3(.073,4.268,.052)
	arrow=QuadMesh.new()
	arrow.size=Vector2(5.36,1.34)
	var fabric:=PlaneMesh.new()
	fabric.orientation=PlaneMesh.FACE_Z
	fabric.size=Vector2(.882,4.18)
	fabric.subdivide_width=7
	fabric.subdivide_depth=37
	textile=fabric
	for i in 4:surfaces.append(_print(i>>1,true,float(i%2)))
	surfaces.append(_print(2))
	surfaces.append(_print(3))
	for tint:Color in [Color("4ffff1"),Color("ffad0a")]:
		var strip:=StandardMaterial3D.new()
		strip.albedo_color=tint
		strip.emission_enabled=true
		strip.emission=tint
		strip.emission_energy_multiplier=3.8
		strips.append(strip)
	for n in GATES:
		for i in 2:
			var base:=Node3D.new()
			add_child(base)
			_mast(base,i)
			sides.append(base)
		var holder:=Node3D.new()
		add_child(holder)
		signs.append(holder)
		_sign(holder)
	finishes=Node3D.new()
	add_child(finishes)
	var board:=QuadMesh.new()
	board.size=Vector2(11.23,1.38)
	_mesh(finishes,board,surfaces[4],Vector3.ZERO)

func load_course(line:Line)->void:
	if sides.is_empty():_build()
	route=line
	slot.resize(GATES)
	slot.fill(-2)
	finishes.hide()
	advance(0)

func advance(target:int)->void:
	# Keep one gate behind so it never disappears in front of the chase
	# camera. The modulo keeps every other set of signs in place.
	for n in range(target-1,target+GATES-1):
		var i:=posmod(n,GATES)
		if slot[i]==n:continue
		slot[i]=n
		var valid:=n>=0 and n<route.gate.size()
		sides[i*2].visible=valid
		sides[i*2+1].visible=valid
		signs[i].hide()
		if valid:_move(i,n)

func _move(i:int,n:int)->void:
	var turn:=route.turn[n]
	var finish:=n==route.gate.size()-1
	var distance:=route.gate[n]
	var mid:=route.point(distance)
	var dir:=route.direction(distance-.1)
	var right:=Line.right(dir)
	var yaw:=Line.heading(dir)
	var plate:=1 if turn or finish else 0
	var baseline:=mid-dir*5.4 if turn else mid
	for j in 2:
		var k:=i*2+j
		var at:=Line.street(baseline+right*(5.58 if j else -5.58))
		at.y=Relief.ground(at)+.045
		sides[k].position=at
		sides[k].rotation.y=yaw
		flags[k].material_override=surfaces[plate*2+j]
		lights[k].material_override=strips[plate]
		flags[k].visible=not finish
	if turn:
		var holder:=signs[i]
		var at:=Line.street(mid+dir*5.21)
		at.y=Relief.ground(at)+2.47
		holder.position=at
		holder.rotation.y=yaw
		holder.get_child(-1).rotation.z=PI if turn<0 else 0.
		holder.show()
	if finish:
		var at:=Line.street(mid)
		at.y=Relief.ground(at)+4.32
		finishes.position=at
		finishes.rotation.y=yaw
		finishes.show()
