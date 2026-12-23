extends "res://docs/overnight/streetscape.gd"

# Reuse the exact front door transforms of the open stores. This exercises
# the batched glazing and shader under identical cameras across versions.
const ADDRESSES:={0:"tailoring",2:"machines",3:"roaster",5:"goods",14:"grill",1:"travel",16:"oven",17:"deli"}

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:
		car.hide()
	var shops:={}
	for service in g.city.shops_open:
		if not service.has("style"):continue
		var style:int=service.style
		if style in ADDRESSES and not shops.has(style):shops[style]=service.lot
	var vendors:={}
	for service:Dictionary in g.city.other_shops:
		if not service.has("slot"):continue
		var tile:=Vector2i(floori(service.lot.position.x/23.),floori(service.lot.position.z/23.))
		if tile.x<=-3 and tile.y<=1 or tile.x>=2 and tile.y<=0:continue
		var group:=posmod(hash(tile),2)
		if not vendors.has(group):vendors[group]=service.lot
	for i in 5:await process_frame
	for lighting in ["","night"]:
		if lighting=="night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		for group in vendors:
			var anchor:Node3D=vendors[group]
			var side_key:String=lighting+("parcels" if group==0 else "bottles")
			var side_aim:=anchor.to_global(Vector3(4.58,1.29,-2.95))
			await view(side_key,anchor.to_global(Vector3(6.917,1.468,-2.74)),side_aim,35.)
			await view(side_key+"angle",anchor.to_global(Vector3(6.484,1.544,-1.318)),side_aim,40.)
		for style in shops:
			var lot:Node3D=shops[style]
			var tag:String=lighting+ADDRESSES[style]
			var base:=lot.global_position
			print("DATA display ",tag," ",base)
			var eye:=lot.to_global(Vector3(2.51,1.518,7.497))
			var aim:=lot.to_global(Vector3(2.6,1.337,4.49))
			await view(tag,eye,aim,36.)
			await view(tag+"angle",lot.to_global(Vector3(.35,1.528,6.66)),aim,38.)
			await view(tag+"entry",lot.to_global(Vector3(-.516,1.522,6.86)),lot.to_global(Vector3(0.,1.367,4.51)),43.)
			await view(tag+"front",lot.to_global(Vector3(1.61,1.67,11.09)),lot.to_global(Vector3(.05,1.724,4.51)),43.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS storefronts")
	quit(int(failed))
