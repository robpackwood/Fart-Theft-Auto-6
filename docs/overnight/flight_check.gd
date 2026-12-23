extends "res://docs/overnight/streetscape.gd"

# The train can arrive at any time. Treat the complete height of each car
# as occupied along both tracks and include the static platform structures.
var hazards:Array[AABB]=[]
var where:Array[String]=[]
var tall:={}
var highest:=0.

func obstacle(block:AABB,source:String)->void:
	if block.end.y<15. or block.position.y>65.:return
	var p:=block.get_center()
	var size:=block.size
	var radius:=Vector2(p.x,p.z).length()
	if absf(radius-71.)>11.+.5*Vector2(size.x,size.z).length():return
	if maxf(size.x,size.z)>100. and source!="rail" and not source.contains("Terrain_"):
		tall[source]=block
		return
	hazards.append(block)
	where.append(source)
	highest=maxf(highest,block.end.y)

func scene_objects()->void:
	for part in g.city.find_children("*","GeometryInstance3D",true,false)+g.metro.find_children("*","GeometryInstance3D",true,false):
		if g.city.boulevard._airship.is_ancestor_of(part):continue
		if part is MeshInstance3D and part.mesh:
			obstacle(part.global_transform*part.mesh.get_aabb(),String(part.get_parent().name)+"/"+String(part.name))
		elif part is MultiMeshInstance3D:
			var mm:MultiMesh=part.multimesh
			if not mm or not mm.mesh:continue
			var all: AABB=part.global_transform*mm.get_aabb()
			if all.end.y<15.:continue
			var local:=mm.mesh.get_aabb()
			for j in mm.instance_count:
				obstacle(part.global_transform*mm.get_instance_transform(j)*local,String(part.get_parent().name)+"/"+String(part.name))
	for line in g.metro.tracks:
		var car:=AABB()
		var first:=true
		for part:MeshInstance3D in line.car.find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			var view:AABB=line.car.global_transform.affine_inverse()*part.global_transform*part.mesh.get_aabb()
			if first:car=view
			else:car=car.merge(view)
			first=false
		var arr:Array=line.ROWS[line.id]
		car.position.z=arr[0]-17.
		car.size.z=arr[-1]-arr[0]+34.
		var track:AABB=line.base*car
		print("DATA Track ",line.id," ",track)
		obstacle(track,"rail")

func run()->void:
	if not setup():return
	for i in 5:await process_frame
	scene_objects()
	print("DATA Route ",hazards.size()," static objects, max elevation ",highest," large ",tall.size())
	for item in tall:print("DATA excluded ",item," ",tall[item])
	var boulevard:RefCounted=g.city.boulevard
	var air:Node3D=boulevard._airship
	var minimum:=INF
	var source:=""
	var low:=0.
	var frame:=AABB(Vector3(-9.,-4.48,-3.65),Vector3(17.5,8.3,7.3))
	if "reference" not in requests:
		var model:=air.get_node_or_null("Broadcast") as MeshInstance3D
		if not model or not frame.encloses(model.mesh.get_aabb()):
			push_error("Bounding volume must enclose the flight model")
			failed=true
	for i in 24:
		var worst:=INF
		var roof:=""
		var at:=0.
		for j in 36:
			boulevard.advance_flight((i*36+j)*214./864.-boulevard._flight_time)
			# A sample covers less than 0.52 m of the orbit. Cover the half
			# step plus yaw between samples, and allow for pitch and heave.
			var bounds:AABB=air.global_transform*frame
			bounds.position-=Vector3(.34,.04,.34)
			bounds.size+=Vector3(.68,.08,.68)
			for index in hazards.size():
				var b:=hazards[index]
				if b.position.x>bounds.end.x or b.end.x<bounds.position.x or b.position.z>bounds.end.z or b.end.z<bounds.position.z:continue
				var space:=bounds.position.y-b.end.y
				if space<worst:
					worst=space
					roof=where[index]
					at=b.end.y
		if worst<minimum:
			minimum=worst
			source=roof
			low=at
		print("DATA sector ",i," gap ",worst," roof ",at," ",roof)
	print("DATA minimum ",minimum," at ",source," roof ",low)
	if "reference" not in requests and (minimum<1. or not is_finite(minimum) or not tall.is_empty()):
		failed=true
		push_error("Airship clearance")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS flight route")
	quit(int(failed))
