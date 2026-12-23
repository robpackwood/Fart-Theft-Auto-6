extends "res://docs/overnight/fleet.gd"

# Keep the player, pedestrians and every drivable and moving car present.
# Advance both releases by the same simulation ticks before each view.
func advance(steps:int)->void:
	const DT:=1./60.
	for i in steps:
		g.game_time+=DT
		g._update_wind()
		g._update_traffic(DT)
		g.update_people(DT)
		g.city.update_storm(DT)
		g.city.update_weather(g.camera,g.wind)
		g.art.update_surface_weather(DT)
		g.city.pose_garden_flowers(g.wind,g.game_time)

func still(key:String,eye:Vector3,focus:Vector3,fov:float)->void:
	if not ("all" in requests or key in requests):return
	g.camera.position=eye
	g.camera.look_at(focus)
	g.city.update_weather(g.camera,g.wind)
	print("DATA ",key," camera ",eye," target ",focus," fov ",fov)
	await frame(key,eye,focus,fov)

func run()->void:
	if not setup():return
	g.set_meta("render_benchmark",true)
	g.player.show()
	for i in 8:await process_frame
	for mode in ["","gold","rain"]:
		if mode=="gold":g.city.toggle_golden_hour()
		if mode=="rain":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
			g._update_headlights(g.cars[0])
		g.update_camera(1.)
		advance(8)
		var eye:Vector3=g.camera.position
		var focus:Vector3=eye-g.camera.global_basis.z*10.
		await still("avenue"+mode+"walk",eye,focus,g.camera.fov)
		await still("avenue"+mode+"corner",Vector3(-4.941,1.648,5.124),Vector3(-1.451,1.991,-5.469),58.)
		await still("avenue"+mode+"sedan",Vector3(3.966,1.264,11.163),Vector3(1.47,.982,5.013),49.)
		await still("avenue"+mode+"shop",Vector3(-1.315,1.632,3.141),Vector3(-7.88,2.056,-7.46),57.)
		advance(60)
		await still("avenue"+mode+"drive",Vector3(-1.4,3.3,-3.5),Vector3(.0,1.48,-15.),56.)
		await still("avenue"+mode+"train",Vector3(-1.513,1.882,-8.491),Vector3(-4.135,4.968,-22.494),62.)
		await still("avenue"+mode+"high",Vector3(1.47,15.261,23.782),Vector3(-2.527,6.73,-21.65),51.)
		await still("avenue"+mode+"city",Vector3(37.91,37.527,67.84),Vector3(-3.742,11.96,-2.18),44.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.46).timeout
	if not failed:print("PASS avenue survey")
	quit(int(failed))
