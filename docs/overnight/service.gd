extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 5:await process_frame
	var wall:=elevation(Vector2i(-2,0),2)
	var dock:=elevation(Vector2i(-5,0),2)
	var factory:=elevation(Vector2i(-5,0),1)
	var precinct:=elevation(Vector2i(-3,1),2)
	var office:=elevation(Vector2i(2,-1),2)
	var diner:=elevation(Vector2i(0,0),2)
	await aim("aircon",wall,Vector3(.892,1.58,1.846),Vector3(1.34,1.27,.248))
	await aim("aircoil",wall,Vector3(1.896,1.616,1.152),Vector3(1.458,1.431,.386))
	await aim("airdisconnect",wall,Vector3(1.506,.791,1.043),Vector3(1.339,.712,.184))
	await aim("airblade",wall,Vector3(1.198,1.493,.987),Vector3(1.227,1.43,.376),49.)
	await aim("airside",wall,Vector3(2.406,1.26,.972),Vector3(1.626,1.46,.245))
	await aim("airmount",dock,Vector3(.724,1.142,1.354),Vector3(1.34,1.374,.235))
	await aim("airgrille",factory,Vector3(1.8,1.65,1.568),Vector3(1.27,1.41,.191))
	await aim("airplant",factory,Vector3(2.965,1.725,4.76),Vector3(.247,1.58,.199))
	await aim("airoffice",office,Vector3(2.181,1.471,2.452),Vector3(1.165,1.12,.24))
	await aim("airdiner",diner,Vector3(2.382,1.921,2.898),Vector3(.485,1.409,.24))
	await aim("airdesk",precinct,Vector3(.5,1.69,3.871),Vector3(.24,1.263,.212))
	g.city.toggle_golden_hour()
	await aim("airgold",dock,Vector3(.861,1.553,1.746),Vector3(1.34,1.232,.268))
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	await aim("airrain",wall,Vector3(1.972,1.541,1.724),Vector3(1.341,1.207,.292))
	await aim("airnight",factory,Vector3(2.105,1.244,2.923),Vector3(.596,1.217,.296))
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS cooling")
	quit(int(failed))
