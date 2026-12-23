extends "res://docs/overnight/streetscape.gd"

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	var corners:=[[],[],[]]
	var counts:=[0,0,0]
	var flowers:=0
	for part in g.city.find_children("*","GeometryInstance3D",true,false):
		if part.material_override!=g.city.seaside._foliage:continue
		if part is MeshInstance3D:
			for k in 3:
				if part.mesh==g.city.seaside._plants[k]:
					counts[k]+=1
					if absf(part.global_position.y-.389)<.01:corners[k].append(part.global_position)
		elif part is MultiMeshInstance3D:
			for k in 3:
				if part.multimesh.mesh==g.city.seaside._plants[k]:counts[k]+=part.multimesh.instance_count
	for bed:MultiMeshInstance3D in g.city.garden_flower_beds:flowers+=bed.multimesh.instance_count
	print("DATA border sizes ",counts," plots ",g.city.garden_flower_beds.size()," flower instances ",flowers)
	if corners.any(func(c):return c.is_empty()):
		push_error("Missing street flowers")
		quit(1)
		return
	for species in 3:
		corners[species].sort_custom(func(a,b):return a.length_squared()<b.length_squared())
		var p:Vector3=corners[species][0]
		print("DATA planting ",species," ",corners[species].size()," ",p)
		var key:=str(species)
		await view("bed"+key,p+Vector3(1.165,.86,1.122),p+Vector3.UP*.21,43.)
		await view("bloom"+key,p+Vector3(.663,.667,.656),p+Vector3(.19,.409,.19),40.)
		await view("planter"+key,p+Vector3(2.27,1.189,1.67),p+Vector3.UP*.363,39.)
		var tile:Vector2i=g.city.PLAZAS[species]
		var center:=Vector3(tile.x+.5,0,tile.y+.5)*23.
		var plot:=center+Vector3(2.83,.25,4.25)
		await view("petals"+key,plot+Vector3(-.467,.353,.128),plot+Vector3.UP*.14,43.)
		await view("gardenpath"+key,plot+Vector3(-1.537,.945,.967),plot+Vector3.UP*.168,43.)
		await view("gardenwall"+key,center+Vector3(4.15,1.53,7.749),center+Vector3(4.113,.572,5.238),46.)
	var edge:=Vector3(184.,0,46.)
	await view("flowerwalk",edge+Vector3(-7.1,1.11,-2.123),edge+Vector3(-7.36,.273,-5.044),49.)
	g.city.toggle_golden_hour()
	var rose:Vector3=corners[2][0]
	await view("rosebed",rose+Vector3(1.12,.842,.874),rose+Vector3.UP*.292,42.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	var amber:Vector3=corners[1][0]
	await view("wetbed",amber+Vector3(1.165,.86,1.122),amber+Vector3.UP*.21,43.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS flower beds")
	quit(int(failed))
