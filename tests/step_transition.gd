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
	street.queue_free()
	await process_frame
	await process_frame
	if not failed:print("PASS step_transition")
	quit(failed)
