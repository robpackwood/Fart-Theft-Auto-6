extends "res://docs/overnight/streetscape.gd"

# Each of the six towers has a distinct bay count and roof outline.
const SITES:={
	"quay":Vector2i(2,-4), "terminal":Vector2i(2,0),
	"arcade":Vector2i(3,-5), "exchange":Vector2i(3,-1),
	"marine":Vector2i(4,-2), "plaza":Vector2i(4,0)
}
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	for light in ["","dusk","night"]:
		if light=="dusk":g.city.toggle_golden_hour()
		if light=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for label in SITES:
			var tile:Vector2i=SITES[label]
			if not g.city.plates.has(tile) or not g.city.tower_tops.has(tile):
				push_error("Cannot find the office on "+str(tile))
				failed=true
				continue
			var address:Dictionary=g.city.plates[tile]
			var origin:Vector3=address.base
			var z:float=address.shaft
			var roof:float=g.city.tower_tops[tile]-1.75
			var profile:Array=g.city._tower_style(tile)
			if light=="":
				print("DATA ",label," tile ",tile," floors ",address.floors-address.podium," base ",z," cap ",roof," bays ",profile[4]," roof ",profile[5])
			var sky:=origin+Vector3.UP*roof
			var section:=origin+Vector3(0,z+2.,0.)
			var mark:String=light+label
			await view(mark,sky+Vector3(8.02,1.64,9.536),sky+Vector3(.04,-1.894,.56),51.)
			await view(mark+"pier",section+Vector3(5.73,-.245,4.306),section+Vector3(3.128,.084,1.872),43.)
			await view(mark+"roof",sky+Vector3(4.86,3.18,6.893),sky+Vector3(.03,.233,.19),54.)
			await view(mark+"street",origin+Vector3(9.978,1.68,15.665),origin+Vector3(.12,8.894,.72),69.)
		await view(light+"boulevard",Vector3(68.556,10.804,26.805),Vector3(64.848,12.146,-35.554),49.)
		await view(light+"flyover",Vector3(85.611,21.38,34.117),Vector3(77.636,10.722,-20.378),51.)
		await view(light+"horizon",Vector3(123.813,5.692,18.667),Vector3(76.101,10.894,-2.325),44.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS rooflines")
	quit(int(failed))
