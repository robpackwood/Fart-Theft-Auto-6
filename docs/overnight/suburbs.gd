extends "res://docs/overnight/sideways.gd"

# Lock the cameras to lot centers and road directions. The geometry and
# placement of a replacement door must never change a comparison angle.
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var land:RefCounted=g.city.island
	var streets:RefCounted=land.suburbs
	if "verify" in requests:
		if not load("res://tests/house_fronts.gd").verify(g.city,g.stores.registry):
			failed=true
			push_error("Mismatched home transforms, shadows, rear fans or numbers")
	var sites:={}
	var fronts:={}
	var counts:=[0,0,0,0]
	for tile:Vector2i in streets.houses:
		var kind:int=streets.styles[tile]
		counts[kind]+=1
		if sites.has(kind) and tile!=streets.ADDRESS:continue
		var offset:Vector2=land.lots[tile].get_center()
		var outward:Vector3=streets.facings[tile]
		var axis:=Basis(Vector3.UP.cross(outward),Vector3.UP,outward)
		sites[kind]=tile
		fronts[kind]=Transform3D(axis,Vector3(offset.x,0.,offset.y))
	print("DATA residential ",counts," sites ",sites)
	for i in 4:
		var wall:Transform3D=fronts[i]
		var base:String=["cottage","courtyard","hillvilla","townhouse"][i]
		g.stores.windows.update(wall*Vector3(0,0,5.53),{})
		var top:float=streets.TOPS[i]
		await aim(base+"road",wall,Vector3(-.451,1.684,13.411),Vector3(0.,top*.5,3.872),49. if i<2 else 57.)
		await aim(base+"verge",wall,Vector3(5.139,1.644,11.64),Vector3(.895,2.323,4.122),51.)
		await aim(base+"letter",wall,Vector3(-1.466,1.567,7.16),Vector3(-2.133,1.128,6.041),38.)
		await aim(base+"globe",wall,Vector3(1.57,1.904,4.927),Vector3(1.244,2.186,4.154),46.)
		await aim(base+"bay",wall,Vector3(-2.722,1.432,6.907),Vector3(-3.188,1.48,4.),41.)
		await aim(base+"side",wall,Vector3(7.874,1.59,3.08),Vector3(5.331,1.43,1.941),43.)
		await aim(base+"gable",wall,Vector3(3.242,top+.27,10.74),Vector3(0.,top-1.642,3.918),42.)
		await aim(base+"return",wall,Vector3(2.427,2.183,-6.746),Vector3(.859,2.145,-4.002),44.)
		await aim(base+"porch",wall,Vector3(-1.324,1.133,7.632),Vector3(.561,1.381,4.068),47.)
	g.city.toggle_golden_hour()
	for i in 4:
		var wall:Transform3D=fronts[i]
		g.stores.windows.update(wall*Vector3(0,0,5.53),{})
		await aim("homesunset%d"%i,wall,Vector3(-4.188,1.651,11.674),Vector3(-.603,2.073,4.116),47.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for i in 4:
		var wall:Transform3D=fronts[i]
		g.stores.windows.update(wall*Vector3(0,0,5.53),{})
		await aim("homeporch%d"%i,wall,Vector3(.366,1.745,7.073),Vector3(0.,1.48,4.),46.)
		await aim("homefixture%d"%i,wall,Vector3(-1.547,1.841,5.061),Vector3(-1.23,2.161,4.151),41.)
		await aim("homewindows%d"%i,wall,Vector3(3.313,1.462,6.852),Vector3(3.126,1.507,4.),44.)
		await aim("homeroad%d"%i,wall,Vector3(1.586,1.661,12.322),Vector3(.142,2.317,4.05),49.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.43).timeout
	if not failed:print("PASS suburbs")
	quit(int(failed))
