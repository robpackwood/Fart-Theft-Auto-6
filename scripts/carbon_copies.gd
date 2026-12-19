extends Node3D
const Meter:=preload("res://scripts/billing_meter.gd")
const Roadside:=preload("res://scripts/roadside.gd")
const STOPS:=[Vector3(38.,0.,-3.96),Vector3(104.85,0.,118.91)]
const PARK:=[Vector3(34.,0,-1.83),Vector3(102.4,0,116.59)]
const PHOTO:=preload("res://scripts/bill_camera.gd")
var g:Node3D
var lens:=PHOTO.new()
var stands:Array[Meter]=[]
var active:=false
var index:=0
var elapsed:=0.
var printed:=false
var expect:=false
var play_sample:=false
var anchor:=Vector3.INF
var first_drive:=false
var at_deli:=false

func setup(host:Node3D,layer:CanvasLayer)->void:
	g=host
	layer.add_child(lens)
	lens.build(self,g)
	hide()

func place(on:bool)->void:
	visible=on
	if g.tax.props:g.tax.props.stand.visible=not on
	if not on or not stands.is_empty():return
	for i in 2:
		var meter:=Meter.new()
		add_child(meter)
		meter.build(STOPS[i],i)
		stands.append(meter)

func begin(beat:int)->void:
	active=true
	place(true)
	first_drive=false
	index=clampi(beat,0,1)
	at_deli=beat>=2
	g.mission=13
	for i in 2:
		var meter:=stands[i]
		meter.paper.hide()
		meter.ticker.text="SNIFF HERE" if i==0 else "HONK HERE"
		meter.light(false)
	var car:Node3D=g.cars[0]
	car.set_meta("occupied",false)
	car.set_meta("stolen",true)
	var found:=false
	for offset:float in [0.,-5.8,5.8,-12.,12.,-18.,18.]:
		if Roadside.park(g,car,PARK[1 if at_deli else 0]+Vector3.RIGHT*offset,-PI*.5).is_finite():
			found=true
			break
	if not found:Roadside.tow(g,car,PARK[1 if at_deli else 0])
	if index==0:
		g.player.position=Vector3(37.,0.,-1.48)
		g.player.rotation.y=-.29
		g.campaign.chat([["FLO","That meter says you farted on every street at once."],
			["YOU","I’ve been training, Flo. I’m not there yet."],
			["FLO","Give it a sample. Then get a picture of the bill."]])
	else:
		g.player.position=car.position
		g.current_car=car
		g.player.hide()
		g.campaign.chat([["FLO","Now try the horn. If it bills you for a fart, we’ve got them." if at_deli else "Silent But Deli. South end of town. See if the meter charges you for a honk."]])
	_reset()
	g._center_view()
	guide()

func _reset()->void:
	elapsed=0.
	printed=false
	expect=false
	play_sample=false
	anchor=Vector3.INF
	_route()

func _range()->float:
	return Vector2(g.player.position.x-STOPS[index].x,g.player.position.z-STOPS[index].z).length()

func _route()->void:
	var at:Vector3=STOPS[index]
	if index==1:
		if not g.current_car and not printed and _range()>22.:
			at=g.cars[0].position
			at.y=.0
		else:at=Vector3(STOPS[1].x,0.,116.66)
	var map:Control=g.destination_map
	if at!=anchor or (map.destination_name=="" and not map.has_pin()):
		anchor=at
		map._set_pin(map.ACTIVE_MISSION,anchor)

func _bill()->void:
	printed=true
	elapsed=0.
	expect=true
	play_sample=true
	stands[index].print_bill()
	g.wedding.ui.pop("$39.99",Color("ff947a"))

func toot(jumping:bool)->void:
	if printed or jumping or g.current_car:return
	if index==0 and _range()<=4.6:
		var dir:Vector3=STOPS[index]-g.player.position
		if dir.length_squared()>.01:g.player.rotation.y=atan2(dir.x,dir.z)
		_bill()
	elif index==1 and _range()<7.:
		g.message("FLO    The car horn, Marty. Use the car horn.",2.4)

func horn()->void:
	if printed or not g.current_car or index!=1 or _range()>10.:return
	if absf(float(g.current_car.get_meta("speed",0.)))>3.:
		g.message("Slow down by the deli so you can read the receipt.",2.6)
		return
	_bill()

func can_frame()->bool:
	return printed and _range()<12. and not (g.pursuit.active or g.heat>=.9 or g.jump_time>.0) and (not g.current_car or absf(float(g.current_car.get_meta("speed",0.)))<3.)

func start_photo()->void:
	if not can_frame():return
	expect=false
	stands[index].paper.scale.y=1.
	lens.open(stands[index])

func canceled()->void:
	expect=false
	guide()

func develop(perfect:bool)->void:
	if not active:return
	g.wedding.ui.pop("NAILED IT!" if perfect else "COPY SENT")
	if perfect:g.wallet.award("Perfect copy",55,"copy-perfect-"+str(index))
	if index==0:
		index=1
		g.campaign.checkpoint("copies",1)
		g.campaign.chat([["YOU","It’s charging me thirty-nine ninety-nine for two squeaks."],
			["FLO","Try the meter at Silent But Deli. Honk the horn this time."]])
		_reset()
		guide()
	else:
		g.campaign.chat([["YOU","Two squeaks. Same sample number. My car just farted."],
			["FLO","Or somebody’s selling the same fart twice. Len, call the printer."]])
		g.campaign.finish("copies")
		retire()
		g.campaign.resume_streets()

func retire()->void:
	active=false
	place(false)
	g.wedding.ui.current.hide()
	g.wedding.ui.pointer.hide()
	g.wedding.ui.last_stage=-1
	if g.destination_map.destination_name==g.destination_map.ACTIVE_MISSION:
		g.destination_map._set_pin("",Vector3.INF)
	g.mission=10

func step(dt:float)->void:
	_route()
	if g.gas<8.:g.gas=minf(8.,g.gas+dt*5.)
	if index==1 and not first_drive and g.current_car:
		first_drive=true
		g.wedding.tour.audio.ding(1)
	if index==1 and not at_deli and g.current_car and _range()<=11.:
		at_deli=true
		g.campaign.checkpoint("copies",2)
	if not printed:return
	elapsed+=dt
	stands[index].paper.scale.y=clampf(elapsed*1.51,.01,1.)
	if play_sample and elapsed>.69:
		play_sample=false
		g.sound._riff(&"tape",true)
	if expect and elapsed>1.24:
		expect=false
		if can_frame():start_photo()

func guide()->void:
	var pad:bool=g.using_pad
	var ui:Control=g.wedding.ui
	var task:=""
	var distance:=_range()
	if printed:
		task="Photograph receipt   [%s]"%("Down" if pad else "P") if can_frame() else "Stop by the receipt to take a photo"
		if g.heat>=.9 or g.pursuit.active:task="Lose the patrol, then get the photo"
		if expect:task="Printing…   Listen for the two squeaks"
	elif index==0:
		task="Fart at the meter   [%s]"%("R1" if pad else "F") if distance<=4.6 else "Walk to meter 14 on Puff Street"
		if g.current_car:task="Step out by the meter   [%s]"%("Triangle" if pad else "E")
	elif not g.current_car:
		task="Get in the blue car   [%s]"%("Triangle" if pad else "E") if distance>22. else "Get in a car to use its horn"
	elif distance>10.:
		task="Drive to Silent But Deli"
	elif absf(float(g.current_car.get_meta("speed",0.)))>3.:
		task="Stop near meter 82"
	else:task="Honk at the meter   [%s]"%("L3" if pad else "H")
	ui.header(2 if at_deli else index,3,"CARBON COPIES",task)
	ui.extra.hide()
	ui._point_at(anchor)
