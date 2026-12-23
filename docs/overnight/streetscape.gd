extends "res://docs/overnight/fleet.gd"
# Regular, walking-height and architectural cameras, in the shipping city.
func view(key:String,eye:Vector3,look:Vector3,fov:float=46.)->void:
	if "all" in requests or key in requests:
		await frame(key,eye,look,fov)

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:
		car.hide()
	for i in 4:await process_frame
	var kinds:={}
	for tile:Vector2i in g.city.plates:
		var id:int=g.city._frontage.style(tile,tile.x>=2 and tile.y<=0,tile.x<=-3 and tile.y<=1,(tile.x+tile.y)%3==0)
		if not kinds.has(id):kinds[id]=[]
		kinds[id].append(tile)
	for key in kinds:print("DATA building ",key," ",kinds[key])
	await view("spin",Vector3(-4.94,1.64,3.68),Vector3(-11.7,2.55,-7.1),50.)
	await view("tailor",Vector3(-9.51,1.50,-2.93),Vector3(-11.61,1.53,-6.78),41.)
	await view("glass",Vector3(-4.82,1.58,-9.76),Vector3(-6.93,1.31,-8.46),43.)
	await view("course",Vector3(-5.8,2.17,-10.1),Vector3(-6.89,2.31,-9.88),49.)
	await view("laundry",Vector3(4.69,1.59,3.16),Vector3(11.4,2.42,-6.94),47.)
	await view("diner",Vector3(-.775,1.73,18.1),Vector3(7.76,1.86,11.09),41.)
	await view("restaurant",Vector3(10.41,1.53,21.78),Vector3(11.45,1.51,15.70),42.)
	await view("shutter",Vector3(-100.49,1.74,3.8),Vector3(-101.89,1.75,7.11),42.)
	await view("windows",Vector3(-104.28,2.73,4.65),Vector3(-103.67,2.66,7.04),39.)
	await view("warehouse",Vector3(-99.22,1.67,-2.58),Vector3(-103.06,2.34,7.93),44.)
	await view("tower",Vector3(46.,1.78,1.55),Vector3(54.64,6.99,-9.77),62.)
	await view("office",Vector3(48.8,5.93,-7.26),Vector3(53.38,6.36,-11.),53.)
	await view("offices",Vector3(51.04,2.43,-11.38),Vector3(53.92,3.38,-9.84),49.)
	await view("avenues",Vector3(43.54,2.5,-1.04),Vector3(65.35,4.94,-3.4),53.)
	await view("outskirts",Vector3(-139.34,1.7,-.52),Vector3(-162.6,3.89,2.42),51.)
	await view("cornerlot",Vector3(-22.83,1.63,20.45),Vector3(-34.57,2.9,11.06),48.)
	await view("stucco",Vector3(-23.23,2.41,7.28),Vector3(-30.07,2.72,12.22),41.)
	await view("gables",Vector3(23.58,1.62,20.42),Vector3(35.41,3.46,11.9),46.)
	await view("deco",Vector3(1.92,1.74,-21.46),Vector3(8.44,3.08,-32.57),49.)
	await view("district",Vector3(11.45,8.26,-.94),Vector3(-20.34,4.07,-3.62),49.)
	g.city.toggle_golden_hour()
	await view("dusk",Vector3(-4.94,1.64,3.68),Vector3(-11.7,2.55,-7.1),50.)
	await view("sundown",Vector3(43.54,2.5,-1.04),Vector3(65.35,4.94,-3.4),53.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await view("neon",Vector3(-4.94,1.64,3.68),Vector3(-11.7,2.55,-7.1),50.)
	await view("lamps",Vector3(-9.51,1.50,-2.93),Vector3(-11.61,1.53,-6.78),41.)
	await view("takeout",Vector3(-.775,1.73,18.1),Vector3(7.76,1.86,11.09),41.)
	await view("wetbrick",Vector3(-100.49,1.74,3.8),Vector3(-101.89,1.75,7.11),42.)
	await view("business",Vector3(43.54,2.5,-1.04),Vector3(65.35,4.94,-3.4),53.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS architecture")
	quit(int(failed))
