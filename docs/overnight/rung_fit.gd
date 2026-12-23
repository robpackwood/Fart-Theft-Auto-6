extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.sound.voices.gain=.0
	g.city.weather.hold=180.
	g.campaign.live=true
	g.campaign.logbook.start()
	g.campaign.join("watt")
	g.campaign.odd_jobs.deck.hide()
	g.player.show()
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var job=g.campaign.odd_jobs.job
	var plant=job.plant
	var climb=job.climb
	var hero=job.host.hero
	hero.set_process(false)
	for role in [1,2]:
		g.stores.wardrobe.cast_lead(role)
		g.player.position=plant.to_global(plant.LIP+Vector3(0,-7.,.48))
		climb.start(job)
		var worst:=.0
		var contacts:=0
		for n in 121:
			climb.step(1./30.)
			var u:float=climb.RUNGS*(climb.time-climb.PULL)/(climb.TOP-climb.PULL)
			var r:=floori(u-climb.HAND_DELAY)
			var i:=1-posmod(r,2)
			var p:Vector3=plant.LIP+Vector3((2*i-1)*.278,climb.STEP*(r-climb.RUNGS+5),0)
			if p.y>=plant.LIP.y:p.x+=(2*i-1)*.131
			var at:Vector3=plant.to_global(p)
			var palm:Node3D=hero.palms[i]
			var contact:=palm.to_global(Vector3(0,-.066,0)).distance_to(at)
			if r>=0 and r<17:
				contacts+=1
				worst=maxf(worst,absf(contact-.045))
			if n not in [33,35,36,39,109]:continue
			print("DATA grip ",role," ",n," ",contact)
			var ey:Vector3=plant.to_global(p+Vector3((i*2-1)*.56,.21,.33))
			await shot("rung"+str(role)+"at"+str(n),ey,at,43.)
			if n==35 or n==109:
				var target:Vector3=g.player.position+Vector3.UP*1.05
				await shot("climb"+str(role)+"at"+str(n),target+plant.global_basis*Vector3(2.58,.43,.95),target,49.)
		print("DATA contact count ",contacts," maximum radial error ",worst)
		if contacts<80 or worst>.018:failed=true
	finish()
