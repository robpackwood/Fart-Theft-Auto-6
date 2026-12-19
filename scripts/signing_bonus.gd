extends Node3D

# Return to the Dutch Oven after the finale. The wall shows where the
# royalties went. Either installation responds to the driver's horn.
const Parts:=preload("res://scripts/wind_wall.gd")
const Take:=preload("res://scripts/single_chart.gd")
const Oven:=preload("res://scripts/dutch_oven.gd")
const MAT:=preload("res://scripts/studio_surface.gdshader")
const GRAIN:=preload("res://assets/materials/asphalt_07_height.jpg")
const ANGLE:=Vector3(2.067,0,0)
var version:=0
var machine:Array[MeshInstance3D]=[]
var finish:=ShaderMaterial.new()
var power:=.0
var angle:=.0
var elapsed:=.0
var horn_at:=0
var tempo:=.0
var broadcast:=false
var bank:Array[AudioStream]=[]
var sound:Array[AudioStreamPlayer3D]=[]
var g:Node3D
var recent:=-50.

func install(game:Node3D)->void:
	g=game
	name="ThanksMarty"
	var logbook:RefCounted=g.campaign.logbook
	if logbook.record.is_empty():return
	var next:int=logbook.choices.signal
	if version==next:return
	version=next
	recent=-50.
	halt()
	for m in machine:
		m.hide()
		m.queue_free()
	machine.clear()
	position=Vector3(34.5,3.955,-29.631)
	finish.shader=MAT
	finish.set_shader_parameter("grain",GRAIN)
	var frames:=Parts.new()
	var fans:=next==2
	for dir:float in [-1.,1.]:
		var at:=ANGLE*dir
		frames.frame_for(at,fans)
		var front:=Parts.new()
		if fans:front.impeller()
		else:front.cone()
		machine.append(front.mount(self,finish,at))
	machine.append(frames.mount(self,finish))
	for m in machine:
		m.visibility_range_end=90.
		m.visibility_range_end_margin=8.
	if sound.is_empty():
		for i in 4:
			var player:=AudioStreamPlayer3D.new()
			player.position=ANGLE*(1. if i%2 else -1.)
			player.unit_size=9.
			player.max_distance=38.
			add_child(player)
			sound.append(player)
		for family in ["toot","honk","bill"]:
			for i in 4:bank.append(load("res://assets/studio/%s%d.ogg"%[family,i]))
	show()

func halt()->void:
	broadcast=false
	power=.0
	for p in sound:p.stop()

func toot_back()->void:
	if version==0 or not g.current_car or g.mission!=10 or g.campaign.logbook.active!="" or g.lunch.active:return
	if g.game_time-recent<5.:return
	var gap:Vector3=g.current_car.position-Oven.CURB
	if absf(gap.x)>10.5 or gap.z< -2. or gap.z>8.:return
	recent=g.game_time
	g.gas=100.
	power=1.
	if version==1:
		horn_at=0
		tempo=.21
		broadcast=true
		g.radio_message("THE DUTCH OVEN   /   FREE AIR\nThe speakers play your solo. Tank full!",3.7)
	else:
		g.sound.refill()
		g.radio_message("THE DUTCH OVEN   /   WINDFALL\nToday’s special just filled your tank.",3.7)

func tick(dt:float)->void:
	if version==0:return
	if not broadcast and power<.01 and g.camera.position.distance_squared_to(position)>106.*106.:return
	elapsed+=dt
	if broadcast:
		tempo-=dt
		if tempo<=.0:
			var i:=horn_at
			horn_at+=1
			tempo+=Take.STEP
			broadcast=horn_at<8
			var note:=Take.LANES.find(g.campaign.logbook.record.phrase[i])
			if note>=0:
				if g.game_interface.theme_on:
					var player:=sound[i%4]
					player.volume_db=-5.+linear_to_db(g.game_interface.theme_player.volume)
					player.stream=bank[note*4+Take.SOLO_PITCH[i]]
					player.play()
				power=1.
	power=move_toward(power,.0,dt*(.29 if version==2 else 2.56))
	angle=fposmod(angle+dt*(1.89+power*10.),TAU)
	if version==2:
		machine[0].rotation.z=angle
		machine[1].rotation.z=-angle
	else:
		var pulse:=power*.031*sin(46.*elapsed)
		for j in 2:machine[j].position.z=pulse
	finish.set_shader_parameter("clock",elapsed)
	finish.set_shader_parameter("left",power)
	finish.set_shader_parameter("right",power)
