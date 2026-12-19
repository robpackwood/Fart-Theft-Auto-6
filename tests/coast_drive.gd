extends SceneTree
# Use normal controls through traffic, asking for room before overtaking.
# Only the subsequent timing and persistence checks use fixed positions.
const Road:=preload("res://scripts/coast_lanes.gd")
class Driver extends "res://tests/test_driver.gd":
	var steer:=0.
	var pedal:=0.
	func axis(id:JoyAxis)->float:
		match id:
			JOY_AXIS_TRIGGER_RIGHT:return maxf(pedal,0.)
			JOY_AXIS_TRIGGER_LEFT:return maxf(-pedal,0.)
			JOY_AXIS_LEFT_X:return steer
		return 0.
var g:Driver

func _initialize():call_deferred("run")

func run():
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_island()
	check(not g.boarding.active and g.current_car==g.cars[0],"Start with both pedals available before the race clock runs")
	seed(788)
	var car:=g.current_car
	var lane:PackedVector3Array=g.island_traffic.coast.lanes[1]
	var dt:=1./30.
	var stall:=0.
	var reversals:=0
	var time:=0.
	var shifted:=0.
	var throttle:=1.
	var pass_left:=.0
	var line:=.0
	var passes:=0
	var i:=lane.size()-5
	for n in 10800:
		var p:=car.position
		p.y=0.
		var speed:float=car.get_meta("speed",0.)
		i=Road.advance(p,lane,i)
		var tangent:=lane[i-1].direction_to(lane[i])
		var right:=tangent.cross(Vector3.UP)
		var hazard:=INF
		for vehicle:Node3D in g.island_traffic.fleet:
			if not vehicle.visible or not vehicle.has_meta("coast_route"):continue
			var d:=vehicle.position-p
			var ahead:=d.dot(tangent)
			if ahead<-6. or ahead>86.:continue
			var signed_distance:float=vehicle.basis.z.dot(tangent)
			shifted=maxf(shifted,vehicle.get_meta("coast_shift",0.))
			if signed_distance<-.37:
				hazard=minf(hazard,ahead)
		var limit:=48.
		if hazard<55. and g.horn_cooldown<=.01:g.honk()
		if hazard<32.:
			if pass_left<=0.:passes+=1
			pass_left=.24
		pass_left-=dt
		line=move_toward(line,-1.72 if pass_left>0. else 0.,dt*5.)
		var aim:=Road.steer(p-right*line,lane,i,maxf(10.,speed))
		var error:=angle_difference(car.rotation.y,atan2(-aim.x,-aim.z))
		g.steer=clampf(-error*3.22,-1.,1.)
		g.pedal=clampf((limit-speed)*.51,-1.,1.)
		if speed<.9:stall+=dt
		else:stall=0.
		if stall>.75:
			throttle=-.69
			stall=0.
			reversals+=1
		if throttle<0.:
			g.pedal=-1.
			throttle+=dt
			g.steer*=.1
		if reversals>=11 or g.coast_distance>45.:
			print("stuck ",g.coast_next," ",p," goal ",lane[i]," v ",speed," err ",error," heat ",g.heat," dist ",g.coast_distance)
			break
		if g.gas>25. and absf(error)<.072 and speed>19. and hazard>65. and not g.nitrous.car:
			g.toot()
			g.keys=[KEY_F]
		if g.gas<4. or hazard<50.:g.keys=[]
		g._process(dt)
		time+=dt
		if n%120==0:
			await process_frame
			if n%1800==0:print("Driving ",g.coast_next," gates at ",time," s")
		if not g.coastal_drive:break
	var lap:=g.coast_clock
	var passed:=lap.finished and lap.open() and passes>0 and shifted>1. and lap.marks.size()==385 and lap.saved
	print("Passing ",passes)
	print("LAP ",g.coast_clock.marks.size()," gates in ",g.coast_elapsed," s, ",reversals," reversals")
	if passed:
		check(lap.record_run and lap.grade(lap.marks[-1])==0 and lap.paid==1500,"A stock car can win gold in traffic using ordinary controls")
		check(g.bumper_stickers.COAST_STICKER in g.bumper_stickers.unlocked(g),"Completing the island unlocks the racing sticker")
		var proof:=preload("res://scripts/coast_clock.gd").new()
		proof.load_best()
		check(proof.record==lap.marks,"Every timing point of the best complete run survives reload")
		var when:=g.coast_elapsed
		g._process(.5)
		check(when==g.coast_elapsed and root.gui_get_focus_owner()==lap.board.again,"Results stop the clock and focus One More Lap")
		var first_gate:=lap.gates
		var first_board:=lap.board
		lap.board.again.pressed.emit()
		check(g.coastal_drive and not lap.open() and lap.gates==first_gate and g.coast_next==0 and g.gas==100.,"Restart reuses the same course and refills the tank")
		check(g.current_car==car and car.get_meta("speed")==0. and car.position.x>680. and car.position.z>20.,"Restart returns the same car to the grid at rest")
		g.keys=[]
		g.pedal=0.
		g._process(.25)
		check(g.coast_elapsed==0.,"Waiting at the line holds the clock")
		var path:PackedVector2Array=g.city.island.loop
		for i2 in 385:
			car.set_meta("speed",20.)
			var at:=path[posmod(-i2,384)]
			car.position=Vector3(at.x,0.,at.y)
			g.player.position=car.position
			g._coast_step(.62)
			if i2==190:
				g._toggle_pause()
				g.game_interface.retry_button.pressed.emit()
				check(lap.open() and lap.board==first_board and lap.board.gain[0].text.contains("BEHIND"),"Pause offers live comparison against the best sector")
				lap.board.close()
		check(lap.open() and not lap.record_run and lap.paid==650 and g.wallet.balance==2150,"A slower lap pays the purse without duplicate medal money")
		check(lap.record==proof.record,"Slower laps preserve the full best run")
		lap.board.go.pressed.emit()
		check(not lap.ready and not lap.open() and g.game_interface.gameplay.visible,"Free roam releases the course and restores normal controls")
	else:
		push_error("Could not complete the driving test or return race results")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	passed=passed and failures==0
	if passed: print("PASS coast_drive")
	quit(0 if passed else 1)

var failures:=0
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)
