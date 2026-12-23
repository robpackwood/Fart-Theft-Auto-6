extends "res://docs/overnight/streetscape.gd"

# Compare the same address for each of the outer island's 16 palettes.
# Keep the angle relative to the street side when testing the long walls.
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	var grid:RefCounted=g.city.island
	var sites:={}
	var scores:={}
	var totals:=PackedInt32Array()
	totals.resize(16)
	for tile:Vector2i in grid.plates:
		var parcel:Dictionary=grid.plates[tile]
		var finish:int=parcel.finish
		totals[finish]+=1
		var high:int=parcel.floors-parcel.podium
		var offset:Vector3=parcel.base
		var score:=absf(offset.length()-185.)+maxf(0.,7.-high)*13.+.6*absf(offset.z)
		if not scores.has(finish) or scores[finish]>score:
			sites[finish]=tile
			scores[finish]=score
	print("DATA Sites ",totals)
	if sites.size()!=16:
		push_error("Missing a finish in the street survey")
		quit(1)
		return
	for i in 4:await process_frame
	for light in ["","dusk","night"]:
		if light=="dusk":g.city.toggle_golden_hour()
		if light=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		await view(light+"ringroad",Vector3(138.,1.812,46.),Vector3(138.,7.1,-38.),56.)
		await view(light+"northbank",Vector3(1.46,3.23,-117.1),Vector3(12.03,18.56,-213.),53.)
		await view(light+"eastline",Vector3(102.5,14.813,1.34),Vector3(225.,23.,1.57),49.)
		await view(light+"uppercity",Vector3(98.1,39.14,60.11),Vector3(178.,25.,-46.),55.)
		await view(light+"bayline",Vector3(-93.2,11.8,6.2),Vector3(-185.,28.,65.8),51.)
		await view(light+"district",Vector3(46.,4.43,-54.4),Vector3(52.,21.11,-217.1),47.)
		for index in 16:
			var tile:Vector2i=sites[index]
			var parcel:Dictionary=grid.plates[tile]
			var dir:int=grid.upper_floors.facing(tile)
			var face:=Vector3.BACK.rotated(Vector3.UP,dir*PI*.5)
			var side:=Vector3.UP.cross(face)
			var depth:float=parcel.upper.x if dir%2 else parcel.upper.z
			var height:float=parcel.floors*parcel.pitch
			var shaft:Vector3=parcel.base+parcel.setback
			var roof:=shaft+Vector3.UP*height
			var centre:=roof-Vector3.UP*minf(6.16,(parcel.floors-parcel.podium-.5)*3.08)
			var key:String=light+"site%02d"%index
			if light=="":print("DATA ",key," tile ",tile," floors ",parcel.floors," top ",roof," face ",dir)
			await view(key,centre+face*(depth*.5+8.06)+side*7.74,centre+face*2.,58.)
			var sill:=centre+face*(depth*.5)+Vector3.UP*.913
			await view(key+"bay",sill+face*3.91+side*3.72,sill,47.)
			await view(key+"cap",roof+face*10.8+side*7.8+Vector3.UP*6.42,roof,58.)
			var ground:Vector3=parcel.base+Vector3.UP*1.7
			await view(key+"street",ground+face*14.1+side*6.1,ground+Vector3.UP*5.91,64.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS survey")
	quit(int(failed))
