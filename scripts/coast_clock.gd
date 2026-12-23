extends RefCounted

const Units := preload("res://scripts/units.gd")

# Compare like-for-like passages on the 384-gate ring. The comparison
# always comes from a complete lap, never a sum of unrelated best sectors.
const SAVE:="user://island-drive.cfg"
const SECTION:=96
const COUNT:=4*SECTION
const HEADINGS:=["NORTH POINT","WIND FARM","REGATTA BAY","EAST POINT LIGHT"]
const RIBBON:=[190000,240000,300000]
const PRIZE:=["GOLD","SILVER","BRONZE","FINISHER"]
const Board:=preload("res://scripts/coast_board.gd")
var board:Control
var marks:=PackedInt32Array()
var record:=PackedInt32Array()
var previous:=PackedInt32Array()
var ready:=false
var finished:=false
var active_car:Node3D
var record_run:=false
var saved:=true
var wrong_way:=false
var paid:=0
var last:=Vector2.INF
var last_ms:=0
var gates:Node3D

static func timecode(ms:int)->String:
	return "%d:%02d.%02d"%[ms/60000,(ms/1000)%60,(ms%1000)/10]

static func margin(ms:int)->String:
	if absi(ms)<10:return "EVEN"
	return "%.2f s %s"%[absf(ms)*.001,"AHEAD" if ms<0 else "BEHIND"]

static func grade(ms:int)->int:
	for i in RIBBON.size():
		if ms<=RIBBON[i]:return i
	return RIBBON.size()

func load_best()->void:
	if not FileAccess.file_exists(SAVE):return
	var file:=ConfigFile.new()
	if file.load(SAVE)!=OK:return
	var data=file.get_value("coast","gates",null)
	if not (data is PackedInt32Array and data.size()==COUNT+1):return
	var before:=-1
	for ms:int in data:
		if ms<=before:return
		before=ms
	record=data

func store()->bool:
	var file:=ConfigFile.new()
	file.set_value("coast","gates",record)
	return file.save(SAVE+".writing")==OK and DirAccess.rename_absolute(SAVE+".writing",SAVE)==OK

func open()->bool:
	return is_instance_valid(board) and board.visible

func begin(g:Node3D)->void:
	g.coast_next=0
	g.coast_distance=0.
	g.coast_elapsed=0.
	g.coastal_drive=true
	ready=true
	active_car=g.current_car
	last=Vector2(active_car.position.x,active_car.position.z)
	last_ms=0
	wrong_way=false
	marks=PackedInt32Array()
	previous=record
	record_run=false
	finished=false
	paid=0
	saved=true
	if not gates:
		gates=preload("res://scripts/coast_gates.gd").new()
		g.city.add_child(gates)
		gates.build(g.city.island)
	gates.show()
	var horn:="L3" if g.using_pad else "H"
	g.message("KEEP THE OCEAN ON YOUR RIGHT\nTap "+horn+" for passing room. Hold "+("R1" if g.using_pad else "F")+" to boost.",4.)

func leave(g:Node3D)->void:
	g.coastal_drive=false
	ready=false
	active_car=null
	if gates:gates.hide()

func permitted(g:Node3D)->bool:
	return ready and g.current_car!=null and g.street_guide.open_road(g) and not (g.passenger or g.club.active or g.pursuit.active or g.heat>0.)

func reset(g:Node3D)->bool:
	if not permitted(g):return false
	var car:Node3D=g.current_car
	var raised:bool=not g.terrain.planar
	if raised:g.terrain.begin_step()
	var original:=car.transform
	var island:RefCounted=g.city.island
	var clear:=false
	# The two lanes offer the same distance to the first turn. Try a
	# slightly further grid position if traffic has stopped at the line.
	for setback in 4:
		for lane:float in [37.35,40.65]:
			var a:=.048+.007*setback
			var pos:Vector2=island.shore(a,lane)
			var dir:Vector2=pos-island.shore(a-.012,lane)
			var place:=Vector3(pos.x,0.,pos.y)
			if preload("res://scripts/roadside.gd").park(g,car,place,atan2(dir.x,dir.y)).is_finite():
				clear=true
				break
		if clear:break
	if not clear:
		car.transform=original
		if raised:g.terrain.finish_step(g)
		g.message("East Point is backed up. Try again in a few seconds.",3.)
		return false
	g._hide_headlights(car)
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.bodywork.restore(car)
	car.set_meta("speed",0.)
	car.set_meta("road_speed",0.)
	car.set_meta("wake_velocity",Vector3.ZERO)
	car.remove_meta("tire_sample")
	g.player.position=car.position
	g.street_guide.cancel()
	g.clear_clouds()
	g.nitrous.cut()
	g.gas=100.
	g.cabin=0.
	g.horn_cooldown=0.
	g.fart_cooldown=0.
	g.camera_shake=0.
	g.destination_map._set_pin("",Vector3.INF)
	g.camera_subject=null
	g._center_view()
	g.update_camera(1.)
	begin(g)
	if raised:g.terrain.finish_step(g)
	g.update_hud()
	return true

func caption(g:Node3D)->String:
	var mark:int=g.coast_next
	var elapsed:=roundi(g.coast_elapsed*1000.)
	var prefix:="ISLAND DRIVE    %d%%    %s"%[mark*100/COUNT,timecode(elapsed)]
	if wrong_way:return prefix+"\nWRONG WAY    •    Turn around"
	if g.coast_distance>(58. if mark==0 else 34.) and elapsed>0:return prefix+"\nRejoin the yellow route    •    %s"%Units.distance(g.coast_distance)
	var compare:="GOLD  3:10"
	if not record.is_empty():
		compare="BEST  "+timecode(record[-1]) if mark<1 else margin(marks[-1]-record[mark-1])
	elif elapsed>RIBBON[0]:
		var tier:=grade(elapsed)
		compare=PRIZE[tier]+("  "+timecode(RIBBON[tier]).left(4) if tier<RIBBON.size() else "")
	var section:=clampi((mark-1)/SECTION,0,3)
	return prefix+"\n"+HEADINGS[section]+"    •    "+compare

func tick(g:Node3D,delta:float)->void:
	var car:Node3D=g.current_car
	if g.coast_elapsed>0. or (car and absf(float(car.get_meta("speed",0.)))>.3):
		g.coast_elapsed+=delta
	if not car:
		last=Vector2.INF
		return
	var path:PackedVector2Array=g.city.island.loop
	var p:=Vector2(car.position.x,car.position.z)
	if car!=active_car or not last.is_finite() or p.distance_squared_to(last)>24.*24.:
		last=p
		last_ms=roundi(g.coast_elapsed*1000.)
		active_car=car
	var ms:=roundi(g.coast_elapsed*1000.)
	var n:int=g.coast_next
	var point:=path[posmod(-n,path.size())]
	var along:=(path[posmod(-n-1,path.size())]-path[posmod(-n+1,path.size())]).normalized()
	var nose:=Vector2(-car.basis.z.x,-car.basis.z.z)
	wrong_way=nose.dot(along)<-.46 and absf(car.get_meta("speed",0.))>2.
	g.coast_distance=p.distance_to(point)
	# Interpolate the passage of the transverse line. At the finish the
	# clock stops as the axle crosses it, not thirteen metres early.
	var gap:=(point-p).dot(along)
	var prior:=(point-last).dot(along)
	var crossed:=gap<=.001 and prior>=-.001
	var fraction:=clampf(prior/maxf(.001,prior-gap),0.,1.) if crossed else 1.
	var wide:=last.lerp(p,fraction).distance_to(point)
	var stamp:=roundi(lerpf(last_ms,ms,fraction))
	last=p
	last_ms=ms
	if ms<=0 or wide>13. or (not crossed and (n%SECTION==0 and gap>.001 or gap>2.)):return
	if not marks.is_empty() and stamp<=marks[-1]:stamp=ms
	if not marks.is_empty() and stamp<=marks[-1]:return
	marks.append(stamp)
	g.coast_next+=1
	if n==COUNT:
		complete(g)
	elif n>0 and n%SECTION==0:
		g.gas=100.
		var gag:String=["Popped the gas cap. The guy behind you put his windows up.","Those turbines were off until you farted.","The sailboats just hit a new speed record."][n/SECTION-1]
		var split:=margin(stamp-previous[n]) if not previous.is_empty() else timecode(stamp)
		g.message(HEADINGS[n/SECTION-1]+"   •   "+split+"   •   GAS REFILLED\n"+gag,3.4)

func complete(g:Node3D)->void:
	finished=true
	g.campaign.finish("coast",marks[-1])
	g.coastal_drive=false
	g.coast_elapsed=marks[-1]*.001
	g.score+=6000
	gates.hide()
	record_run=record.is_empty() or marks[-1]<record[-1]
	if record_run:
		record=marks.duplicate()
		saved=store()
	if g.wallet.award("Coast circuit",650):paid+=650
	var tier:=grade(marks[-1])
	for i in range(2,tier-1,-1):
		var bonus:int=[500,250,100][i]
		if g.wallet.award(PRIZE[i].capitalize()+" coast medal",bonus,"coast-tier-"+str(i)):paid+=bonus
	g.message("FULL CIRCUIT    •    "+timecode(marks[-1])+"    +6000\nYou passed wind in every direction.",4.)
	if permitted(g):
		g.game_interface.pay_timer=0.
		g.game_interface.earnings.modulate.a=0.
		show_board(g)

func show_board(g:Node3D)->void:
	if not board:
		board=Board.new()
		g.game_interface.add_child(board)
		board.setup(g)
	board.present(g,self)
