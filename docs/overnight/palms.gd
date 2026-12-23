extends "res://docs/overnight/streetscape.gd"

# Use the live avenue and park plantings. Match camera positions by placement,
# never by mesh bounds, which can change between models.
func planting(tree:MeshInstance3D,key:String,eye:Vector3,aim:Vector3,fov:float=46.)->void:
	var origin:=tree.global_position
	var radius:=Vector3(origin.x,0,origin.z).normalized()
	var basis:=Basis(Vector3.UP.cross(radius),Vector3.UP,radius).scaled(tree.scale)
	await view(key,origin+basis*eye,origin+basis*aim,fov)

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	var trees:Array[MeshInstance3D]=[]
	var park:Array[MeshInstance3D]=[]
	for child:MeshInstance3D in g.city.find_children("*","MeshInstance3D",true,false):
		if child.mesh!=g.city.boulevard._palm_mesh:continue
		trees.append(child)
		if child.scale.x>=1.16:park.append(child)
	if trees.is_empty() or park.is_empty():
		push_error("Missing palm instances")
		quit(1)
		return
	trees.sort_custom(func(a,b):return a.global_position.length_squared()<b.global_position.length_squared())
	park.sort_custom(func(a,b):return a.global_position.length_squared()<b.global_position.length_squared())
	for idx in mini(8,trees.size()):print("DATA street ",idx," ",trees[idx].global_position," scale ",trees[idx].scale)
	var tree:=trees.front() as MeshInstance3D
	var big:=park.front() as MeshInstance3D
	print("DATA park ",big.global_position," scale ",big.scale," trees ",trees.size())
	for model:ArrayMesh in [g.city.boulevard._palm_mesh,g.city.boulevard._distant_palm]:
		print("DATA mesh ",model.surface_get_array_index_len(0)/3," ",model.get_aabb())
	await planting(tree,"palmstreet",Vector3(.1,1.51,-7.84),Vector3(0,3.55,0),53.)
	await planting(tree,"palmstem",Vector3(-.6,1.43,-1.07),Vector3(.11,1.59,.12),42.)
	await planting(tree,"palmroots",Vector3(-.56,.64,-1.15),Vector3(.04,.233,0.),54.)
	await planting(tree,"fruit",Vector3(.16,3.73,-1.65),Vector3(.12,4.55,0),47.)
	await planting(tree,"plume",Vector3(-1.,4.69,-4.4),Vector3(.0,5.17,.2),55.)
	await planting(big,"palmpark",Vector3(.28,1.26,-9.37),Vector3(0,3.29,0),49.)
	await planting(big,"palmfronds",Vector3(.91,6.74,-4.09),Vector3(.19,5.23,-.56),50.)
	await planting(big,"palmabove",Vector3(.16,11.3,-1.37),Vector3(.19,4.69,0),50.)
	await planting(big,"palmlight",Vector3(.34,2.18,-.53),Vector3(-.45,5.58,-.74),71.)
	await planting(big,"palmfan",Vector3(-2.63,5.65,-2.78),Vector3(-.38,5.37,-1.26),41.)
	await view("palmrow",Vector3(1.65,1.54,2.33),Vector3(7.86,4.32,-18.3),48.)
	await view("palmavenue",Vector3(1.47,1.7,21.48),Vector3(-10.33,3.16,7.1),49.)
	g.city.toggle_golden_hour()
	await planting(big,"palmsunset",Vector3(.18,1.26,-7.98),Vector3(0,3.29,0),57.)
	await planting(tree,"palmglow",Vector3(.67,1.83,-4.45),Vector3(0,4.43,.2),59.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await planting(tree,"palmrain",Vector3(.1,1.51,-7.84),Vector3(0,3.55,0),53.)
	await planting(big,"palmnight",Vector3(.28,1.26,-9.37),Vector3(0,3.29,0),49.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS palms")
	quit(int(failed))
