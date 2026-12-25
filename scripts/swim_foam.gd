extends RefCounted

# Pool world-space disturbances for the swimmer and each member of the
# pod. Rasterise only the patch of displaced water around the action.
const LIMIT:=160
const LIFE:=2.42
const INTERVAL:=.085
const PIXELS:=512
const SCALE:=16.
const HALF:=PIXELS*.5/SCALE
const ROW:=12
enum { TRAIL, HAND, BREACH, DIVE }

class Mark:
	var at:Vector2
	var heading:Vector2
	var start:float
	var width:float
	var strength:float
	var kind:int
	var boost:float

var marks:Array[Mark]=[]
var last:=PackedVector2Array()
var sampled:=PackedFloat64Array()
var cursor:=0
var window:SubViewport
var group:MultiMesh
var buffer:=PackedFloat32Array()
var live:=0

func _init()->void:
	last.resize(4)
	sampled.resize(4)
	for i in LIMIT:marks.append(Mark.new())
	reset()

func reset()->void:
	cursor=0
	live=0
	sampled.fill(-10.)
	for item in marks:item.start=-10.
	if group:
		group.visible_instance_count=0
		window.render_target_update_mode=SubViewport.UPDATE_ONCE

func begin(parent:Node,water:ShaderMaterial)->void:
	reset()
	if DisplayServer.get_name()=="headless":return
	if not window:
		window=SubViewport.new()
		window.name="Surface foam"
		window.size=Vector2i(PIXELS,PIXELS)
		window.disable_3d=true
		window.transparent_bg=true
		window.handle_input_locally=false
		window.render_target_update_mode=SubViewport.UPDATE_ONCE
		parent.add_child(window)
		var sheet:=MultiMeshInstance2D.new()
		var paint:=ShaderMaterial.new()
		paint.shader=preload("res://scripts/swim_foam.gdshader")
		sheet.material=paint
		group=MultiMesh.new()
		group.transform_format=MultiMesh.TRANSFORM_2D
		group.use_custom_data=true
		group.mesh=QuadMesh.new()
		group.instance_count=LIMIT
		group.visible_instance_count=0
		group.custom_aabb=AABB(Vector3(-128.,-128.,-1.),Vector3(768.,768.,2.))
		buffer.resize(ROW*LIMIT)
		sheet.multimesh=group
		window.add_child(sheet)
	water.set_shader_parameter("churn_map",window.get_texture())

func end(water:ShaderMaterial)->void:
	reset()
	water.set_shader_parameter("churn_area",Vector4.ZERO)
	water.set_shader_parameter("churn_map",null)
	if window:
		window.render_target_update_mode=SubViewport.UPDATE_DISABLED
		window.queue_free()
		window=null
		group=null
		buffer.clear()

func emit(at:Vector2,heading:Vector2,clock:float,size:float,strength:float,kind:int,boost:=.0)->void:
	var item:=marks[cursor]
	cursor=(cursor+1)%LIMIT
	item.at=at
	item.heading=heading
	item.start=clock
	item.width=size
	item.strength=strength
	item.kind=kind
	item.boost=boost

func track(id:int,p:Vector2,clock:float,power:float,boost:=.0)->void:
	var dt:=clock-sampled[id]
	if dt<INTERVAL-1.e-6:return
	var delta:=p-last[id]
	var distance:=delta.length()
	if dt>.35 or distance>5.:
		last[id]=p
		sampled[id]=clock
		return
	# Keep equal time intervals across frame rates. Store the direction
	# actually travelled, including sideways drift during a turn.
	var steps:=floori((dt+.000001)/INTERVAL)
	var advance:=delta*(INTERVAL/dt)
	var stride:=advance.length()
	for j in steps:
		sampled[id]+=INTERVAL
		last[id]+=advance
		if power>.02 and stride>.031:
			var size:=maxf(.45,stride*1.23)
			var strength:=clampf(power*stride*2.64,.0,1.12)
			emit(last[id],advance/stride,sampled[id],size,strength,TRAIL,boost)

func draw(water:ShaderMaterial,p:Vector2,clock:float)->void:
	# Move by whole texels. A handprint doesn't crawl under the camera as
	# the athlete changes course. XY are the lower corner in ocean metres.
	var origin:=(p*SCALE).floor()/SCALE-Vector2.ONE*HALF
	live=0
	for item in marks:
		var age:=clock-item.start
		if age<.0 or age>=LIFE:continue
		live+=1
		if not group:continue
		var i:=(live-1)*ROW
		var size:=Vector2(item.width+age*.278,.61+age*1.22) if item.kind==TRAIL else Vector2.ONE*(item.width+age*1.385)
		var center:=(item.at-origin)*SCALE
		var x:=item.heading*size.x*(SCALE*2.)
		var y:=Vector2(-item.heading.y,item.heading.x)*size.y*(SCALE*2.)
		buffer[i]=x.x
		buffer[i+1]=y.x
		buffer[i+3]=center.x
		buffer[i+4]=x.y
		buffer[i+5]=y.y
		buffer[i+7]=center.y
		buffer[i+8]=age/LIFE
		buffer[i+9]=item.strength
		buffer[i+10]=item.kind
		buffer[i+11]=item.boost
	if group and live:
		group.buffer=buffer
		group.visible_instance_count=live
		water.set_shader_parameter("churn_area",Vector4(origin.x,origin.y,2.*HALF,1./PIXELS))
		window.render_target_update_mode=SubViewport.UPDATE_ONCE
	else:
		if group:group.visible_instance_count=0
		water.set_shader_parameter("churn_area",Vector4.ZERO)
