extends RefCounted

# All panels are rigid, Y-up in metres and look out along local +Z.
# The same graded material responds to rain and loss of power across town.
const FRAME := preload("res://assets/detail/FoundryFrame.res")
const HOIST := preload("res://assets/detail/FreightHoist.res")
const SWITCH := preload("res://assets/detail/SwitchBoard.res")
var finish := ShaderMaterial.new()
var counts := {}

func _init()->void:
	finish.shader = preload("res://scripts/district_metal.gdshader")
	finish.set_shader_parameter("brick",preload("res://assets/materials/factory_brick_diff.jpg"))
	finish.set_shader_parameter("brushed",preload("res://assets/detail/brightwork.res"))
	finish.set_shader_parameter("oxide",preload("res://assets/detail/quay_rust.res"))

func put(lot:Node3D, shape:ArrayMesh, side:int, offset:=Vector3.ZERO, casts:=true)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=shape
	piece.material_override=finish
	piece.name=shape.resource_name+str(side)
	piece.rotation.y=side*PI*.5
	piece.position=piece.basis*(offset+Vector3.BACK*4.5)
	if not casts:piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(piece)
	counts[shape.resource_name]=int(counts.get(shape.resource_name,0))+1
	return piece

const BRASS:=preload("res://assets/detail/BrassRecess.res")
const CHROME:=preload("res://assets/detail/ChromeRecess.res")

func recess(lot:Node3D,style:int)->void:
	# Keep the existing marble columns and the Oven's tiled stoop.
	if style in [0,8,16]:return
	put(lot,CHROME if style in [1,2,14,15] else BRASS,0)

const DISH:=preload("res://assets/detail/MicroLink.res")
const FLUE:=preload("res://assets/detail/TwinFlue.res")
const FAN:=preload("res://assets/detail/ExtractorFan.res")

func rooftop(city:Node3D,lot:Node3D,tile:Vector2i,deck:Vector3,industrial:bool,downtown:bool,restaurant:bool)->void:
	var offset:=Vector3.ZERO
	var yaw:=.0
	var plant:ArrayMesh
	if industrial:
		# Pair the inclined shoe with one of the three north-light ridges.
		var ridge:=posmod(tile.x+tile.y,3)-1
		offset=Vector3(2.55*ridge,0,-1.38 if tile.x%2 else 1.71)
		plant=FLUE
	elif downtown:
		offset=Vector3(-2.55,0,-2.55)
		yaw=posmod(7*tile.x+tile.y,5)*.485-.72
		plant=DISH
	elif restaurant:
		offset=Vector3(2.53,0,2.41)
		plant=FAN
	else:return
	var unit:=put(lot,plant,0)
	unit.position=deck+offset
	unit.rotation.y=yaw
	var bounds:=plant.get_aabb()
	city.register_camera_prop(unit,bounds.get_center(),bounds.size)

func foundry(city:Node3D, lot:Node3D, tile:Vector2i)->void:
	for side in 4:put(lot,FRAME,side)
	var left:=posmod(tile.x+2*tile.y,3)
	if left!=0:
		var lift:=put(lot,HOIST,2 if left==1 else 1)
		var bounds:=lift.mesh.get_aabb()
		city.register_camera_prop(lift,bounds.get_center(),bounds.size)
	var box:=put(lot,SWITCH,2,Vector3(-1.46,0,0),false)
	city.obstacle(box,Vector3(0,.96,.331),Vector2(.58,.494))

const Front := preload("res://scripts/frontage.gd")
const LANDING := preload("res://assets/detail/IronLanding.res")
const FLIGHT := preload("res://assets/detail/ReturnStair.res")
const BALCONY := preload("res://assets/detail/BelvedereRail.res")
const SHADE := preload("res://assets/detail/RivieraShade.res")
const FINS := preload("res://assets/detail/ExchangeFins.res")

# The original diamond rail belongs on bare windows. Keep it off the
# stairwell, the deep office reveals and the planted loggias.
static func guard(style:int,normal:Vector3,x:float)->bool:
	match style:
		Front.BRICK:return normal.z<-.5 or absf(x)>1.
		Front.MANSARD:return absf(x)>1.
		Front.OFFICE,Front.MILL:return false
	return true

func _mount(city:Node3D,lot:Node3D,rows:Dictionary,shape:ArrayMesh,side:int,x:float,y:float,reverse:=false)->void:
	var wall:=Basis(Vector3.UP,side*PI*.5)
	var pivot:=Vector3(x,y,6.121 if reverse else 4.5)
	var pose:=Transform3D(wall.rotated(Vector3.UP,PI if reverse else 0.),wall*pivot)
	if not rows.has(shape):rows[shape]=[]
	rows[shape].append(pose)
	if shape==LANDING or shape==BALCONY:
		var box:AABB=pose*shape.get_aabb()
		city.register_camera_prop(lot,box.get_center(),box.size)

func upper(city:Node3D,lot:Node3D,tile:Vector2i,plan:int,floors:int)->void:
	var rows:={}
	for row in range(1,floors):
		var centre:=1.21+row*1.55
		match plan:
			Front.BRICK:
				for side in [1,3]:
					_mount(city,lot,rows,LANDING,side,0.,centre-.60)
					if row<floors-1:
						_mount(city,lot,rows,FLIGHT,side,0.,centre-.60,row%2==0)
			Front.MANSARD:
				for side in [1,2,3]:
					if side==2 and row==1:continue
					_mount(city,lot,rows,BALCONY,side,0.,centre-.534)
			Front.OFFICE:
				for side in [1,2,3]:
					# Half the office blocks have a paired sun screen, the
					# others a continuous bank on the two side elevations.
					if side==2 and posmod(row+tile.x,3)!=0:continue
					if posmod(tile.x-tile.y,2)==0 and row%3==1:continue
					_mount(city,lot,rows,FINS,side,0.,centre)
			Front.RESORT:
				# Avoid the projecting glass bays at the penthouse level.
				var pavilion:=tile==Vector2i(-1,-1) or tile==Vector2i(0,-2) or posmod(7*tile.x+3*tile.y,4)==1
				if pavilion and row==floors-1:continue
				for side in [1,2,3]:
					_mount(city,lot,rows,SHADE,side,0.,centre)
	for shape:ArrayMesh in rows:
		var poses:Array=rows[shape]
		var group:=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_3D
		group.mesh=shape
		group.instance_count=poses.size()
		var bounds:AABB=poses[0]*shape.get_aabb()
		for i in poses.size():
			group.set_instance_transform(i,poses[i])
			bounds=bounds.merge(poses[i]*shape.get_aabb())
		group.custom_aabb=bounds
		var piece:=MultiMeshInstance3D.new()
		piece.name=shape.resource_name
		piece.multimesh=group
		piece.material_override=finish
		lot.add_child(piece)
		counts[piece.name]=int(counts.get(piece.name,0))+poses.size()
