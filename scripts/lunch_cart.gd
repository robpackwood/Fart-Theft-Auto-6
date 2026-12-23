extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

const Units := preload("res://scripts/units.gd")

const Pot := preload("res://scripts/casserole.gd")
const Press := preload("res://scripts/press.gd")
const Residents := preload("res://scripts/citizen_rig.gd")
const Oven := preload("res://scripts/dutch_oven.gd")
const GOLD := Color("ffca45")
const INK := Color("101a30")
const PAPER := Color("fff4d6")
const MINT := Color("70f7d0")

var g:Node3D
var cart:Node3D
var crock:MeshInstance3D
var bag:Node3D
var chef:Node3D
var staff:Dictionary[int,Node3D] = {}
var face:MeshInstance3D
var reach_dir:Vector3
var threshold:Vector3
var camera_end:Vector3
var tight := 0.
var aim_yaw := 0.
var pose:Catch
var circle:MeshInstance3D
var nameplate:Label3D
var card:Control
var customer:Label
var clock:Label
var task:Label
var meter:Label
var fill:Polygon2D
var zone:Polygon2D
var needle:Polygon2D
var start:Vector3
var finish:Vector3
var out:Vector3
var axis:Vector3
var cam:Vector3
var duration := 0.
var age := 0.
var roll := 0.
var previous_speed := 0.
var caught := false
var landed := false
var done := false
var saved_fov := 0.
var bearing:Control

class Catch extends Residents.Take:
	var follow := 0.
	var grip := Vector3.ZERO
	var miss := 0.

	func _process_modification_with_delta(_delta:float) -> void:
		var rig := get_skeleton()
		var center := rig.to_local(grip)
		var unit := 1./rig.global_basis.x.length()
		for side:float in [-1.,1.]:
			var arm := "Left" if side>0. else "Right"
			var shoulder := rig.get_bone_global_pose(rig.find_bone(arm+"Arm")).origin
			var elbow := rig.get_bone_global_pose(rig.find_bone(arm+"ForeArm")).origin
			var hand := rig.get_bone_global_pose(rig.find_bone(arm+"Hand")).origin
			var upper := elbow.distance_to(shoulder)
			var lower := hand.distance_to(elbow)
			# Target the lower outside corners, leaving space for the
			# thumb and the bent fingers wrapping around each side.
			var wrist := center+Vector3((.189+.075*miss)*side,-.084,-.077)*unit
			var span := clampf(shoulder.distance_to(wrist),absf(upper-lower)+.0001,upper+lower-.0001)
			var dir := shoulder.direction_to(wrist)
			var joint := (span*span+upper*upper-lower*lower)/(2.*span)
			var bend := Vector3(.34*side,-1.,-.24).slide(dir).normalized()
			elbow = shoulder+dir*joint+bend*sqrt(maxf(0.,upper*upper-joint*joint))
			_aim(rig,arm+"Arm",arm+"ForeArm",elbow-shoulder)
			_aim(rig,arm+"ForeArm",arm+"Hand",wrist-elbow)
			_aim(rig,arm+"Hand",arm+"HandIndex1",Vector3(-side*.076,.31,.98))
		_aim(rig,"Head","HeadTop_End",Vector3(.03,1.,.44-.68*follow+.19*miss))

func _type(base:Node3D,words:String,at:Vector3,width:float,tint:Color) -> Label3D:
	var sign := Label3D.new()
	sign.text = words
	sign.font = g.city.boulevard.display_font()
	sign.pixel_size = width/sign.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,48).x
	sign.font_size = 48
	sign.outline_size = 0
	sign.position = at
	sign.modulate = tint
	sign.visibility_range_end = 56.
	sign.visibility_range_end_margin = 6.
	base.add_child(sign)
	return sign

func _rack() -> void:
	var rack := Node3D.new()
	rack.name = "RoofKitchen"
	cart.add_child(rack)
	rack.position = Vector3(0,1.51,.39)
	for x:float in [-.54,.54]:
		g.box(rack,Vector3(x,.013,0),Vector3(.076,.162,1.042),INK)
	g.box(rack,Vector3(0,.122,0),Vector3(1.37,.088,1.17),Oven.GARNET)
	g.box(rack,Vector3(0,.174,0),Vector3(1.342,.02,1.15),GOLD)
	for d:float in [-1.,1.]:
		g.box(rack,Vector3(0,.138,.578*d),Vector3(1.37,.196,.043),Oven.RED)
		_type(rack,"THE DUTCH OVEN",Vector3(0,.14,.605*d),1.23,PAPER).rotation.y = 0. if d>0 else PI
	crock = Pot.new().pot(1.015,false)
	crock.position.y = .189
	crock.visibility_range_end = 128.
	rack.add_child(crock)

func _props() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 5.13
	torus.outer_radius = 5.31
	torus.rings = 72
	torus.ring_segments = 6
	circle = MeshInstance3D.new()
	circle.mesh = torus
	circle.scale.y = .27
	circle.material_override = g.city.material(GOLD,true)
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	circle.visibility_range_end = 93.
	add_child(circle)
	nameplate = _type(self,"LUNCH",Vector3.ZERO,1.66,GOLD)
	nameplate.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	nameplate.outline_size = 9
	nameplate.outline_modulate = INK
	bag = preload("res://scripts/takeout.gd").new().carton()
	add_child(bag)
	for d:float in [-1.,1.]:
		var stamp := _type(bag,"HOT!",Vector3(0,.018,.119*d),.234,Oven.RED)
		stamp.rotation = Vector3(-.078,0. if d>0. else PI,0.)
	bag.hide()

func build(game:Node3D,car:Node3D) -> void:
	g = game
	cart = car
	name = "LunchRush"
	_rack()
	_props()
	_ticket()

func _ticket() -> void:
	var ui:Control = g.game_interface
	card = Press.card(ui.gameplay,Rect2(25,20,468,102))
	ui.gameplay.move_child(card,g.destination_map.get_index())
	card.name = "LunchTicket"
	Press.strip(card,Rect2(0,0,468,102),Color("0b1428ef"),5)
	Press.strip(card,Rect2(0,0,10,102),GOLD,5)
	customer = Press.text(card,"",Rect2(23,3,328,35),25,GOLD)
	clock = Press.text(card,"",Rect2(323,5,125,31),16,PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
	task = Press.text(card,"",Rect2(22,35,430,31),17,PAPER,false)
	meter = Press.text(card,"",Rect2(22,66,150,26),15,Color.WHITE,false)
	Press.strip(card,Rect2(166,73,279,12),Color("444659"),3)
	fill = Press.strip(card,Rect2(166,73,279,12),MINT,3)
	zone = Press.strip(card,Rect2(260,72,91,14),GOLD,3)
	needle = Press.strip(card,Rect2(305,66,6,26),PAPER,2)
	# Reuse the game's off-screen direction indicator in this mode.
	bearing = g.wedding.ui.pointer.duplicate()
	card.add_child(bearing)
	bearing.hide()
	card.hide()

func _receiver(id:int) -> void:
	if not staff.has(id):
		var jacket:Color = [Color("ca2b31"),Color("32726a"),Color("2f4167")][id]
		var person:Node3D = g.make_person(Vector3.ZERO,jacket,[183,170,175][id])
		g.people.erase(person)
		var model:Node3D = person.get_meta("actor_model")
		var skeleton:Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
		var catcher := Catch.new()
		catcher.influence = 0.
		skeleton.add_child(catcher)
		person.set_meta("catcher",catcher)
		staff[id] = person
	chef = staff[id]
	chef.process_mode = Node.PROCESS_MODE_INHERIT
	pose = chef.get_meta("catcher")
	face = chef.find_child("Portrait",true,false)
	face.finish.set_shader_parameter("smile",.43)
	face.pose_alarm = 0.

func begin(door:Vector3,curb:Vector3,id:int) -> void:
	_receiver(id)
	circle.position = curb+Vector3.UP*.045
	out = door.direction_to(curb)
	axis = Vector3.UP.cross(out)
	# The inn’s directory pin is beside the notice board. Stand
	# on the threshold so dropped food misses the pavement bench.
	threshold = door-axis*1.7 if id==2 else door
	chef.position = threshold
	chef.look_at(chef.position+out)
	g.art.animate(chef,0.)
	nameplate.position = chef.position+Vector3.UP*2.48
	nameplate.text = "LUNCH"
	chef.show()
	card.show()
	circle.show()
	nameplate.show()
	customer.text = g.lunch.SHOPS[id]
	previous_speed = 0.
	roll = 0.
	crock.rotation = Vector3.ZERO
	ObjectValues.write(crock, "pressure",0.)
	pose.influence = 0.

func drive(dt:float,pressure:float,meters:float,here:bool) -> void:
	var speed:float = cart.get_meta("speed",0.)
	var turn:float = g.wedding.steer if here else 0.
	var braking := clampf((speed-previous_speed)/maxf(dt,.001),-28.,21.)
	previous_speed = speed
	var lag := 1.-exp(-8.*dt)
	roll = lerpf(roll,clampf(speed*.0033*turn,-.081,.081),lag)
	crock.rotation = Vector3(lerpf(crock.rotation.x,braking*.0024,lag),0.,roll)
	ObjectValues.write(crock, "pressure",pressure*(.57+.43*sin(22.*g.game_time)))
	nameplate.visible = here and meters>6.
	circle.visible = here
	chef.visible = meters<54. or chef.position.distance_squared_to(g.player.position)<2500.

func guide(job:RefCounted) -> void:
	var at:Vector3 = job.target
	var meters:float = g.player.position.distance_to(at)
	var map:Control = g.destination_map
	if map.destination_name==map.ACTIVE_MISSION and map.route.size()>1:
		for point:Vector2 in map.route:
			var to := Vector3(point.x,0,point.y)
			if Vector2(point.x-g.player.position.x,point.y-g.player.position.z).length()>8.:
				at = to
				break
	bearing.visible = meters>8.
	if bearing.visible:
		var delta:Vector3 = g.camera.global_basis.inverse()*(at-g.player.position)
		var unit := Vector2(delta.x,delta.z).normalized()
		bearing.position = Vector2(615,335)+unit*minf(430./maxf(absf(unit.x),.001),122./maxf(absf(unit.y),.001))
		bearing.get_child(0).rotation = unit.angle()+PI*.5
		bearing.get_child(1).text = Units.distance(meters)
	clock.text = "%.1f s    $%d"%[job.elapsed,job.PAY[job.order]]
	task.text = job.instruction()
	var value:float
	var ready:bool = job._ready_to_serve()
	if ready:
		meter.text = "LAUNCH!"
		meter.modulate = GOLD if job.bullseye() else PAPER
	elif job.order==job.CHEESE:
		value = job.warmth*.01
		meter.text = "HEAT    %d%%"%floori(job.warmth)
		meter.modulate = MINT if value>=.5 else Press.PINK
	elif job.order==job.DELI:
		value = 1.-job.racket*.01
		meter.text = "QUIET    %d%%"%floori(100.-job.racket)
		meter.modulate = MINT if value>=1. else Press.PINK
	else:
		value = 1. if job.called and g.pursuit.escapes>job.escapes else clampf(g.pursuit.search/maxf(.001,g.pursuit.span),0.,1.) if job.called else 0.
		meter.text = "ESCAPED" if value>=1. else "HIDE" if job.called else "HONK"
		meter.modulate = MINT if value>=1. else GOLD
	zone.visible = ready
	needle.visible = ready
	fill.visible = not ready
	if ready:needle.position.x = 163.+job.aim()*279.
	else:
		fill.scale.x = maxf(value,.001)
		fill.color = meter.modulate

# Keep the receiver clear of a bumper that is hanging over the
# sidewalk. Step down the frontage on the roomier side of the car.
func _stand_clear() -> Vector3:
	var side := -1. if (cart.position-threshold).dot(axis)>0. else 1.
	var place := threshold
	var room := -1.
	for step:float in [0.,.62,-.62,1.18,-1.18,1.76,-1.76,2.33,-2.33,2.86,-2.86,3.34,-3.34]:
		var spot := threshold+axis*side*step
		if step!=0. and not g.city.clear_at(spot,.37):continue
		if step!=0. and not g.city.clear_at(spot+axis*signf(step)*side*.76+out*.39,.51):continue
		var local := cart.to_local(spot)
		var gap := Vector2(maxf(absf(local.x)-1.08,0.),maxf(absf(local.z)-2.31,0.)).length()
		if gap>=1.15:return spot
		if gap>room:
			room = gap
			place = spot
	return place

func throw_bag(hit:bool) -> void:
	saved_fov = g.camera.fov
	caught = hit
	age = 0.
	landed = false
	done = false
	chef.show()
	circle.hide()
	nameplate.hide()
	chef.position = _stand_clear()
	start = crock.global_position+Vector3.UP*.58
	# Aim down the street, so the storefront, receiver and whole
	# flight path stay in frame even when arriving in reverse.
	var side := -1. if (start-chef.position).dot(axis)>0. else 1.
	if absf((cart.position-chef.position).dot(axis))<.55:
		var nose := -cart.global_basis.z
		if absf(nose.dot(out))>.14 and absf(nose.dot(axis))>.14:
			side = signf(nose.dot(axis)*nose.dot(out))
	chef.look_at(Vector3(start.x,chef.position.y,start.z))
	reach_dir = -chef.global_basis.z
	aim_yaw = atan2(reach_dir.x,reach_dir.z)
	finish = chef.position+reach_dir*.419+Vector3.UP*1.227
	if not hit:finish += axis*side*.53-Vector3.UP*.999
	var span := start.distance_to(finish)
	duration = clampf(.83+span*.048,.91,1.31)
	var middle := start.lerp(finish,.52)
	var camera_dir := (axis*side*1.15+out*.86).normalized()
	cam = middle+camera_dir*(4.2+span*.61)+Vector3.UP*1.13
	tight = 1.-smoothstep(2.4,3.69,out.dot(cart.position-chef.position))
	camera_end = chef.position+out*lerpf(1.52,.375,tight)+axis*side*lerpf(1.94,2.75,tight)+Vector3.UP*1.79
	bag.show()
	flight(0.)

func flight(dt:float) -> void:
	age += dt
	var f := clampf(age/duration,0.,1.)
	var after := maxf(0.,age-duration)
	landed = f>=1.
	done = after>.81
	var arc := 4.*f*(1.-f)
	var gap := start.distance_to(finish)
	var leap := arc*(1.12+gap*.116)
	if not caught:leap += 1.18*arc*tight
	var settle := sin(PI*clampf(after*3.7,0.,1.))
	if caught:leap -= .112*settle
	else:leap += .25*settle
	pose.influence = smoothstep(.01,.45,f)
	pose.miss = 0. if caught else smoothstep(.78,1.,f)
	pose.grip = chef.position+reach_dir*(.419+.06*arc)+Vector3.UP*(1.227+.232*arc-.112*settle+.072*pose.miss)
	face.pose_alarm = .31*arc+.74*pose.miss
	face.finish.set_shader_parameter("smile",.35+smoothstep(.86,1.,f)*(.56 if caught else -.32))
	pose.follow = smoothstep(0.,.51,f)-smoothstep(.61,1.,f)
	bag.position = start.lerp(finish,f)+Vector3.UP*leap
	bag.rotation = Vector3(arc*.21 if caught else f*TAU,lerp_angle(atan2(out.x,out.z),aim_yaw,f)+arc*.65,-.16*arc+(.0 if caught else f*1.38))
	ObjectValues.write(crock, "pressure",maxf(0.,1.7-age*2.85))
	var focus := start.lerp(finish,.48)
	focus.y = 1.87+arc*(.48 if caught else .48+.28*tight)
	var zoom := smoothstep(.67,1.25,age/duration)
	var swing := smoothstep(.59,lerpf(1.17,.91,tight),age/duration)
	g.camera.fov = lerpf(51.,42. if caught else 52.,zoom)
	g.camera.position = cam.lerp(camera_end,maxf(swing,zoom))
	g.camera.look_at(focus.lerp(chef.position+Vector3.UP*(1.34 if caught else .92),lerpf(zoom,swing,.67)))

func retire() -> void:
	if bag.visible:g.camera.fov = saved_fov
	bag.hide()
	pose.influence = 0.
	chef.hide()
	chef.process_mode = Node.PROCESS_MODE_DISABLED
	card.hide()
	circle.hide()
	nameplate.hide()
	crock.rotation = Vector3.ZERO
	ObjectValues.write(crock, "pressure",0.)
