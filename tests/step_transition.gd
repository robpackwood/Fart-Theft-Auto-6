extends "res://tests/footwork.gd"

func circuit(hz:int,adjust:bool,lead:int)->Vector4:
	var runner:=street.runner
	runner.reset()
	hero.choose_lead(lead)
	hero.planting.reset()
	actor.transform=Transform3D.IDENTITY
	hero.speed=.0
	hero.turn=.0
	var dt:=1./float(hz)
	var total:=.0
	var count:=0
	var stop_rate:=.0
	var low:=INF
	var prior:Array[Transform3D]=[Transform3D.IDENTITY,Transform3D.IDENTITY]
	var flat:Array[bool]=[false,false]
	var finish:=.0
	# Transition from rest into a curved jog, sprint and brake at
	# different points in the step cycle. Exercise both sides.
	for j in range(-hz/4,hz*6):
		var t:=dt*j
		var direction:=clampf(t-.21,.0,3.42)*(2.2 if lead==1 else -2.2)
		var input:=Vector2(-sin(direction),-cos(direction))
		var coast:=4.28+.07*lead
		if t<.0 or t>=coast:input=Vector2.ZERO
		var move:=runner.travel(input,t>3.87,false,1.,dt,0.)
		actor.position+=move
		runner.resolve(move,move,.0,dt)
		if runner.velocity.length()>.3:
			actor.rotation.y=atan2(-runner.velocity.x,-runner.velocity.z)
		hero.effort=clampf(runner.speed/Stride.SPRINT,.0,1.)
		hero.speed=move_toward(hero.speed,hero.effort,dt*6.6)
		hero.stride=runner.phase
		if adjust:hero.street_pose(dt,.0)
		else:hero._pose(.0)
		for i in 2:
			var foot:Transform3D=hero.feet[i].global_transform
			var ball:=foot*Vector3(0,-.09,-.126)
			var heel:=foot*Vector3(0,-.09,.055)
			var contact:=absf(heel.y-ball.y)<.0001 && absf(ball.y-.008)<.002
			if t>.35 && t<3.62 && flat[i] && contact:
				total+=ball.distance_to(prior[i]*Vector3(0,-.09,-.126))
				count+=1
			if t>coast && runner.speed<.135:
				stop_rate=maxf(stop_rate,foot.origin.distance_to(prior[i].origin)/dt)
			if t>5.72:
				finish=maxf(finish,foot.origin.distance_to(prior[i].origin))
			low=minf(low,minf(ball.y,heel.y))
			flat[i]=contact
			prior[i]=foot
	check(count>5,"Enough consecutive flat contacts to measure a turn")
	check(finish<.0001,"Both shoes settle after the last step")
	return Vector4(total*1000.,stop_rate,low,count)

func brake_sweep()->void:
	# Vary where the input is released, including both flight phases.
	var runner:=street.runner
	var worst:=.0
	var landed:=0
	for start in 24:
		runner.reset()
		actor.transform=Transform3D.IDENTITY
		hero.planting.reset()
		hero.choose_lead(1+start%2)
		runner.phase=TAU*start/24.
		runner.velocity=Vector3.FORWARD*Stride.SPRINT
		hero.speed=1.
		for j in range(-6,69):
			var last_a:=hero.feet[0].global_position
			var last_b:=hero.feet[1].global_position
			var move:=runner.travel(Vector2.UP if j<0 else Vector2.ZERO,true,false,.76 if start%4<2 else 1.,1./60.,0.)
			actor.position+=move
			runner.resolve(move,move,.0,1./60.)
			hero.stride=runner.phase
			hero.effort=clampf(runner.speed/Stride.SPRINT,.0,1.)
			hero.speed=move_toward(hero.speed,hero.effort,6.6/60.)
			hero.street_pose(1./60.,.0)
			if runner.speed<=.13:
				worst=maxf(worst,maxf(last_a.distance_to(hero.feet[0].global_position),
					last_b.distance_to(hero.feet[1].global_position))*60.)
		if not hero.planting.stopping && absf(hero.feet[0].global_position.y-.098)<.001 && absf(hero.feet[1].global_position.y-.098)<.001:
			landed+=1
	print("Stops finished ",landed," of 24, highest recovery speed ",worst)
	check(landed==24 && worst<4.2,"All wet and dry stops finish without a snapping ankle")
	actor.position.x+=30.
	hero.street_pose(.016,.0)
	check(hero.planting.fresh,"Warp drops the previous support")
	street.runner.launch(Vector3.FORWARD,.9,false)
	hero.street_pose(.016,.0)
	check(not hero.planting.live,"Launch releases both feet")

const Transfer:=preload("res://scripts/travel_pose.gd")

func capture_sweep()->void:
	var zero:=PackedVector3Array()
	zero.resize(Hero.Capture.STRIDE)
	for rate:float in [0.,.5,1.]:
		for clip in [Transfer.DRIVE,Transfer.BRAKE,Transfer.CORNER]:
			var peak:=.0
			var symmetry:=.0
			for sample in 33:
				var left:=zero.duplicate()
				var right:=zero.duplicate()
				var t:=sample/32.
				Transfer.add_sample(left,clip,t,rate,1.,1.)
				Transfer.add_sample(right,clip,t,rate,-1.,1.)
				for bone in 3:
					peak=maxf(peak,left[bone].length())
					symmetry=maxf(symmetry,left[bone].distance_to(right[bone]*Vector3(1,-1,-1)))
				symmetry=maxf(symmetry,left[4].distance_to(right[7]*Vector3(1,1,-1)))
				if clip!=Transfer.CORNER && sample in [0,32]:
					check(left==zero,"Change of pace has no step at its ends")
			check(peak>.035 && peak<.57 && symmetry<.0001,"Recorded direction and leading arm mirror together")
	for hz:int in [30,60,120]:
		var state:=Transfer.new()
		var onset:=.0
		var lean:=.0
		var braking:=.0
		var held:=.0
		for i in hz*3:
			var t:=float(i)/hz
			var pace:=minf(t*29.,minf(8.05,maxf(.0,(1.92-t)*36.5)))
			var curve:=1.97 if t>.52 && t<1.42 else .0
			state.advance(1./hz,pace,curve/hz,t*12.)
			var pose:=zero.duplicate()
			state.apply(pose)
			if t<.33:onset=maxf(onset,pose[Hero.Capture.CHEST].length())
			if t>.93 && t<1.38:lean=maxf(lean,pose[Hero.Capture.CHEST].z)
			if t>1.94 && t<2.18:braking=maxf(braking,pose[Hero.Capture.ARM].length())
			if t>2.65:held=maxf(held,pose[Hero.Capture.HEAD].length())
		print(hz," Hz start, bank, braking, residual ",Vector4(onset,lean,braking,held))
		check(onset>.025 && lean>.047 && braking>.015 && held<.0001,
			"Weight transfer reaches chest and arms then releases to the standing take")

func run()->void:
	root.add_child(street)
	street.add_child(actor)
	actor.add_child(hero)
	hero.set_process(false)
	for hz in [30,60,120]:
		for lead in [1,2]:
			var before:=circuit(hz,false,lead)
			var after:=circuit(hz,true,lead)
			print(hz," Hz ",lead," turn slip mm, stop m/s, sole height, samples ",before," -> ",after)
			check(after.x<before.x*.31 && after.w>=before.w*.63,"Curve preserves the planted ball of the foot")
			check(after.z>.003 && after.y<4.2,"Final step reaches the ground continuously")
	brake_sweep()
	capture_sweep()
	street.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS step_transition")
	quit(failed)
