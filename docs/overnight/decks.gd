extends "res://docs/overnight/streetscape.gd"

const LOTS:={
	"exchange":Vector2i(3,-1),"plaza":Vector2i(4,0),"marine":Vector2i(4,-2),
	"loom":Vector2i(-5,0),"bank":Vector2i(2,-1),"office":Vector2i(4,-3),
	"factory":Vector2i(-4,-3),"diner":Vector2i(0,0),"tenement":Vector2i(-1,3)
}
func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	for light in ["","rain","dusk","night"]:
		if light=="rain":g.city.toggle_rain(g.camera)
		if light=="dusk":g.city.toggle_golden_hour()
		if light=="night":g.city.change_time()
		for name in LOTS:
			var tile:Vector2i=LOTS[name]
			if not g.city.plates.has(tile):
				push_error("No roof at "+str(tile))
				failed=true
				continue
			var address:Dictionary=g.city.plates[tile]
			var h:float=address.shaft+.015
			var upper:bool=address.tower
			if upper:h=g.city.tower_tops[tile]-1.75
			var elev:=Vector3.UP*h
			var roof:Vector3=address.base+elev
			var key:String=light+name
			var target:=Vector3(.062,.92,.529) if upper else Vector3(1.746,.234,-1.27)
			await view(key+"deck",roof+target+Vector3(1.691,1.05,1.071),roof+target,41.)
			await view(key+"above",roof+Vector3(5.838,6.402,5.126),roof+Vector3(.27,.246,.09),69.)
			if name=="tenement":
				await view(light+"reserve",roof+Vector3(3.982,1.246,4.181),roof+Vector3(2.793,.883,2.256),56.)
				await view(light+"reserveview",roof+Vector3(.054,2.033,.528),roof+Vector3(2.84,.837,2.264),51.)
			if name=="bank":
				await view(light+"extractor",roof+Vector3(3.789,.802,4.218),roof+Vector3(2.518,.479,2.49),47.)
			if name=="loom":
				await view(light+"skylight",roof+Vector3(3.719,1.199,5.401),roof+Vector3(1.677,.366,1.673),47.)
			await view(key+"surface",roof+Vector3(3.125,1.063,3.44),roof+Vector3(1.88,.121,2.076),39.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS decks")
	quit(int(failed))
