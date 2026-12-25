extends RefCounted

# One table for all panels, panes and mirrors. Gather after the camera and
# physics have settled, including photo mode and authored camera cuts.
const Fleet:=preload("res://scripts/fleet.gd")
const COUNT:=8
const LIMIT:=28.
var field:Texture3D
var buffer:Image
var poses:ImageTexture
var nearby:Array[Node3D]=[]
var distance:=PackedFloat32Array()
var previous:=PackedByteArray()
var bounds:Dictionary={}
var active:=0

func _init()->void:
	if DisplayServer.get_name()=="headless":return
	field=load("res://assets/detail/traffic_volume.res")
	buffer=Image.create(COUNT,5,false,Image.FORMAT_RGBAF)
	poses=ImageTexture.create_from_image(buffer)
	nearby.resize(COUNT)
	distance.resize(COUNT)

func bind(surface:ShaderMaterial)->void:
	if not field:return
	preload("res://scripts/reflected_shops.gd").bind(surface)
	surface.set_shader_parameter("nearby_cars",poses)
	surface.set_shader_parameter("vehicle_shapes",field)
	surface.set_shader_parameter("traffic_ready",true)

func refresh(g)->void:
	if not field:return
	var camera:Camera3D=g.get_viewport().get_camera_3d()
	var was:=active
	active=0
	if is_instance_valid(camera) and g.city.island.traced:
		var eye:=camera.global_position
		distance.fill(LIMIT*LIMIT)
		for car:Node3D in g.vehicle_obstacles:
			if not is_instance_valid(car) or not car.is_visible_in_tree():continue
			var d:=car.global_position.distance_squared_to(eye)
			if d>=distance[COUNT-1] or not car.has_meta("body_color"):continue
			var design:=Fleet.design(car)
			if not bounds.has(design):
				var horizon:=car.get_node_or_null("Horizon") as MeshInstance3D
				if not horizon or design<0 or design>=15:continue
				var box:=horizon.mesh.get_aabb()
				var size:=box.end.max(-box.position)+Vector3(.058,.058,.058)
				bounds[design]=size
			var at:=COUNT-1
			while at>0 and d<distance[at-1]:
				distance[at]=distance[at-1]
				nearby[at]=nearby[at-1]
				at-=1
			distance[at]=d
			nearby[at]=car
			active=mini(active+1,COUNT)
	if active==0 and was==0:return
	for i in active:
		var car:=nearby[i]
		var id:=Fleet.design(car)
		var size:Vector3=bounds[id]
		var p:=car.global_position
		var q:=car.global_basis.orthonormalized().get_rotation_quaternion().inverse()
		var color:Color=car.get_meta("body_color")
		var brake:bool=car.get_meta("braking_lens",false)
		if car.has_meta("wagon"):
			var lamps:=car.get_node_or_null("BrakeLamps") as Node3D
			brake=lamps and lamps.visible
		var power:Vector4=car.get_meta("lamp_power",Vector4.ONE)
		buffer.set_pixel(i,0,Color(p.x,p.y,p.z,id+1))
		buffer.set_pixel(i,1,Color(q.x,q.y,q.z,q.w))
		buffer.set_pixel(i,2,Color(color.r,color.g,color.b,float(brake)))
		buffer.set_pixel(i,3,Color(power.x,power.y,power.z,power.w))
		buffer.set_pixel(i,4,Color(size.x,size.y,size.z,1.-smoothstep(17.,LIMIT,sqrt(distance[i]))))
	for i in range(active,was):
		buffer.set_pixel(i,0,Color(0.,0.,0.,0.))
		nearby[i]=null
	var bytes:=buffer.get_data()
	if bytes!=previous:
		poses.update(buffer)
		previous=bytes
