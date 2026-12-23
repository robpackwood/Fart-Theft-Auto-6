extends "res://docs/overnight/streetscape.gd"

# The same pedestrian and upper-storey sight lines for every city style.
const LOTS:={
	"brownstone":Vector2i(-1,3), "mansard":Vector2i(-2,0),
	"seaside":Vector2i(0,-2), "mill":Vector2i(-5,0),
	"civic":Vector2i(2,-1), "customs":Vector2i(2,-4),
	"depot":Vector2i(2,0), "highrise":Vector2i(3,-1)
}

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for i in 4:await process_frame
	for light in ["","night"]:
		if light=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for label in LOTS:
			var tile:Vector2i=LOTS[label]
			if not g.city.plates.has(tile):
				push_error("Missing building on "+str(tile))
				failed=true
				continue
			var address:Dictionary=g.city.plates[tile]
			var origin:Vector3=address.base
			var h:=4.31 if address.podium>2 else 2.76
			var tower:bool=address.tower
			var key:String=light+label
			var goal:=origin+Vector3(4.573,h,-2.95)
			print("DATA sightline ",label," ",origin," rows ",address.podium)
			await view(key,origin+Vector3(7.34,h-.12,-2.08),goal,37.)
			await view(key+"side",origin+Vector3(6.94,h-.643,-.24),goal,45.)
			await view(key+"front",origin+Vector3(6.49,1.649,12.318),origin+Vector3(.057,3.78,3.71),59.)
			if tower:
				await view(key+"upper",origin+Vector3(6.38,address.shaft+2.01,2.74),origin+Vector3(3.17,address.shaft+1.96,.017),45.)
				await view(key+"long",origin+Vector3(11.44,1.69,13.24),origin+Vector3(.06,7.683,2.21),70.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS facade sightlines")
	quit(int(failed))
