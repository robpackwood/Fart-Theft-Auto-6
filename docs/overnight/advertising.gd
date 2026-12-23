extends "res://docs/overnight/streetscape.gd"

var mounts:={}
var diner:=Vector3(INF,INF,INF)
var tallest:Node3D
var sizes:={}

func survey()->void:
	var total:=0
	var count:=0
	for board:Node3D in g.city.find_children("CornerMarquee","Node3D",true,false):
		var words:=""
		var high:=0.
		var low:=INF
		for piece in board.get_children():
			if piece is Label3D:
				words+=piece.text
				high=maxf(piece.position.y,high)
				low=minf(piece.position.y,low)
		var h:=high+low
		total+=1
		print("DATA marquee ",words," ",board.global_position," ",h)
		sizes[board]=h
		if not mounts.has(words) or board.global_position.length()<mounts[words].global_position.length():
			mounts[words]=board
		if tallest==null or sizes[tallest]<h:tallest=board
	for tile:Vector2i in g.city.plates:
		if posmod(tile.x-tile.y,4)!=2:continue
		var plate:Dictionary=g.city.plates[tile]
		if not g.city.castle_stops.has(plate.base+Vector3(0.,0.,6.1)):continue
		var center:Vector3=plate.base+Vector3(0.,plate.shaft+2.10,2.34)
		print("DATA rooftop ",tile," ",center)
		count+=1
		if center.length()<diner.length():diner=center
	print("DATA totals ",total," ",mounts.keys()," ",count," ",diner)
	if not mounts.has("SPIN") or count<1:failed=true

func detail(key:String,board:Node3D,offset:Vector3,target:=Vector3.ZERO,fov:=40.)->void:
	var cap:=Vector3(0.,sizes[board]+.56,0.)
	await view(key,board.to_global(cap+offset),board.to_global(cap+target),fov)

func run()->void:
	if not setup():return
	for i in 5:await process_frame
	survey()
	if not failed:
		var spin:Node3D=mounts.SPIN
		await view("signroad",Vector3(.21,1.71,2.29),spin.to_global(Vector3(.0,1.8,.0)),43.)
		await view("signcorner",Vector3(-4.79,1.68,-1.42),spin.to_global(Vector3(.0,1.82,.0)),54.)
		await detail("signface",spin,Vector3(.35,-1.69,7.02),Vector3(0.,-1.41,.0))
		await detail("signdrum",spin,Vector3(1.61,.49,2.71),Vector3(0.,0.,.19))
		await detail("signtube",spin,Vector3(-1.39,-1.62,1.34),Vector3(-.34,-1.29,.21))
		await detail("signbase",spin,Vector3(1.89,-4.064,1.69),Vector3(0.,-3.179,.0))
		await detail("signhinge",spin,Vector3(2.47,-2.01,-.83),Vector3(.0,-1.936,-.611))
		await detail("signhigh",tallest,Vector3(.9,-3.77,10.4),Vector3(0.,-2.68,.0))
		for word:String in mounts:
			if word!="SPIN":await detail("sign"+word.to_lower(),mounts[word],Vector3(-1.376,.246,3.034))
		await view("dinercorner",diner+Vector3(-7.1,-3.68,10.15),diner+Vector3(0,-2.14,.0),50.)
		await view("dinerroof",diner+Vector3(3.21,.88,4.02),diner,43.)
		await view("dinertop",diner+Vector3(-2.19,3.64,1.44),diner,44.)
		await view("dinerbun",diner+Vector3(-2.17,.4,1.28),diner+Vector3(-1.39,.18,.64),51.)
		await view("dinerpost",diner+Vector3(.18,-1.49,3.13),diner+Vector3(0,-1.17,0),54.)
		g.city.toggle_golden_hour()
		await detail("signgold",spin,Vector3(-2.89,-1.88,6.09),Vector3(0.,-1.36,.0),43.)
		await view("dinergold",diner+Vector3(4.7,.41,-2.81),diner,39.)
		g.city.change_time()
		g.city.toggle_rain(g.camera)
		await view("signwet",Vector3(-4.79,1.68,-1.42),spin.to_global(Vector3(.0,1.82,.0)),54.)
		await detail("signnight",spin,Vector3(.61,-1.82,6.76),Vector3(0.,-1.43,.0),42.)
		await detail("signrain",spin,Vector3(-1.18,.52,2.85))
		await view("dinerlight",diner+Vector3(-4.7,-1.17,3.2),diner,41.)
		await view("dinerstreet",diner+Vector3(-7.1,-3.68,10.15),diner+Vector3(0,-2.14,.0),50.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS advertising")
	quit(int(failed))
