extends "res://docs/cinema/views.gd"

# Same lens and animation time in both projects. Keep production materials,
# expressions and cabin meshes. The camera, time of day and inputs are staged.
func snap(label: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	await super.snap(label,eye,aim,fov)
	if label=="default" and "residents" in requested:
		await neighbours()
	if label in ["fingerFront","heartsFront"] and ("expressions" in requested or (label=="heartsFront" and "aviators" in requested)):
		# Sample actual portrait material controls in the same light and lens.
		# Restore the driver's shared material before changing the camera.
		var face = g.player.get_meta("cartoon_hero").face
		var material: ShaderMaterial = face.finish
		var saved := {}
		for key in ["effort","phase","pose_time","attention","speech"]:
			saved[key] = material.get_shader_parameter(key)
		var cues := {
			"Smile": Vector4(0,0,.83,0),
			"Focus": Vector4(0,.92,0,0),
			"Blink": Vector4.ZERO,
			"Glance": Vector4.ZERO,
			"Voice": Vector4.ZERO,
		}
		if "aviators" in requested:
			cues={"Smile":cues.Smile}
		for cue in cues:
			var name_: String = label.trim_suffix("Front")+cue
			requested.append(name_)
			var blink_at := 2.535 if label=="fingerFront" else 3.275
			material.set_shader_parameter("pose_time",blink_at if cue=="Blink" else 1.21)
			material.set_shader_parameter("phase",0.)
			material.set_shader_parameter("effort",cues[cue])
			material.set_shader_parameter("attention",Vector2(.0032,-.0016) if cue=="Glance" else Vector2.ZERO)
			material.set_shader_parameter("speech",Vector4(.49,.14,.28,.69) if cue=="Voice" else Vector4.ZERO)
			await super.snap(name_,eye,aim,fov)
			if "aviators" in requested and label=="heartsFront":
				g.stores.wardrobe.wear("shades",1)
				await super.snap("heartsAviators",eye,aim,fov)
				var subject = g.player.get_meta("cartoon_hero")
				var turn: Vector3 = subject.head.rotation
				subject.head.rotation.z-=.116
				var centre: Vector3 = face.to_global(Vector3(0,.10,.067))
				var lens := centre+Vector3(-.246,.031,.929)
				await super.snap("heartsAviatorsTurn",lens,centre,18.5)
				g.city.toggle_golden_hour()
				await super.snap("heartsAviatorsSun",lens,centre,18.5)
				g.city.toggle_golden_hour()
				g.city.change_time()
				g.city.toggle_rain(g.camera)
				await super.snap("heartsAviatorsNight",lens,centre,18.5)
				g.city.toggle_rain(g.camera)
				g.city.change_time()
				subject.head.rotation=turn
				g.stores.wardrobe.wear("shades",0)
		for key in saved:
			material.set_shader_parameter(key,saved[key])
	if label in ["fingerShirt","heartsShirt"] and "silhouettes" in requested:
		var lead: Node3D = g.player.get_meta("cartoon_hero")
		var who := label.trim_suffix("Shirt")
		var centre := Vector3(g.player.position)+Vector3.UP*1.084
		var camera_at := centre+Vector3(-2.27,.094,.202)
		await super.snap(who+"Side",camera_at,centre,34.)
		await super.snap(who+"Angle",centre+Vector3(-1.57,.115,1.651),centre,34.)
		await super.snap(who+"Rear",centre+Vector3(1.63,.133,-1.55),centre,34.)
		lead.speed=.23
		lead.stride=1.08
		lead._pose(.0)
		lead.performer.sync()
		lead.drape(1./60.)
		await super.snap(who+"Stride",centre+Vector3(-1.92,.112,-1.26),centre,34.)
		lead.speed=.0
		lead.stride=.0
		lead._pose(.0)
		lead.performer.sync()
	if label not in ["finger","hearts"]: return
	var hero = g.player.get_meta("cartoon_hero")
	var car: Node3D = g.cars[0]
	var cab = car.get_node("Cockpit")
	var old: Transform3D = car.transform
	var visible_before := car.visible
	if "matrix" in requested:
		for i in 9:
			g.city.weather.select(g.city,g.camera,i)
			var key := label+"Sky"+str(i)
			requested.append(key)
			await super.snap(key,eye,aim,fov)
		g.city.weather.select(g.city,g.camera,0,false)
	for suffix in ["Day","Sun","Night"]:
		if suffix=="Sun": g.city.toggle_golden_hour()
		if suffix=="Night":
			g.city.change_time()
			g.city.toggle_rain(g.camera)
		await super.snap(label+suffix,eye,aim,fov)
		hero.speak(Vector4(.51,.12,.25,.35),1.)
		await super.snap(label+suffix+"Talk",eye,aim,fov)
		hero.speak(Vector4.ZERO,1.)
		hero.speed=.227
		hero.stride=.91
		if suffix=="Sun" and label+"Greet" in requested:
			hero.greeting=.81
			hero.passing_by=false
			hero.speed=.0
			hero._pose(.0)
			await super.snap(label+"Greet",g.player.position+Vector3(-.32,1.32,1.9),g.player.position+Vector3.UP*1.28,32.)
			hero.greeting=2.
			hero.speed=.227
		hero._pose(.0)
		hero.drape(1./60.)
		var focus: Vector3 = g.player.position+Vector3.UP*.95
		await super.snap(label+suffix+"Walk",focus+Vector3(-.8,.14,3.18),focus,35.)
		hero.speed=.0
		hero.stride=.0
		hero._pose(.0)
		g.player.hide()
		car.position = Vector3(1.83,0.,10.)
		car.rotation = Vector3.ZERO
		car.show()
		g.current_car = car
		cab._process(1.)
		if not cab.head.visible or cab.head.mesh!=hero.face.mesh:
			push_error("Missing lead in cabin")
			quit(1)
			return
		var target: Vector3 = cab.head.to_global(Vector3(0,.06,.05))
		await super.snap(label+suffix+"Drive",target+Vector3(.54,.01,-.46),target,41.)
		g.current_car=null
		cab._process(1.)
		car.transform = old
		car.visible = visible_before
		g.player.show()
	g.city.toggle_rain(g.camera)
	g.city.change_time()
	if g.city.golden_hour: g.city.toggle_golden_hour()

func neighbours()->void:
	g.player.hide()
	for i in [7,9,11,12,16]:
		var actor:Node3D=g.people[i]
		var old:=actor.transform
		var active:=actor.process_mode
		var shown:=actor.visible
		actor.process_mode=Node.PROCESS_MODE_INHERIT
		actor.show()
		actor.rotation=Vector3(0,PI,0)
		actor.position=Vector3(.2,.0,7.6)
		g.art.animate(actor,.21)
		var animation:AnimationPlayer=actor.get_meta("animation")
		var running:=animation.speed_scale
		animation.seek(.18,true)
		animation.speed_scale=.0
		await super.snap("resident"+str(i),Vector3(.42,1.38,9.64),Vector3(.2,1.14,7.6),37.)
		animation.speed_scale=running
		actor.transform=old
		actor.visible=shown
		actor.process_mode=active
	g.player.show()

func tracking(lead:Node3D)->void:
	const Stride:=preload("res://scripts/stride.gd")
	const DT:=1./30.
	const FRAMES:=210
	lead.performer.set_process(false)
	g.city.toggle_golden_hour()
	for role in [1,2]:
		g.stores.wardrobe.cast_lead(role)
		lead.face.set_process(false)
		var z:=3.6
		var phase:=.91
		for i in range(-25,FRAMES):
			var t:=float(i)*DT
			var approach:=smoothstep(1.1,6.91,t)
			var pace:=lerpf(3.64,1.41,smoothstep(.39,1.78,t))*(1.-smoothstep(3.18,3.96,t))
			if "turntable" in requested:
				pace=1.49*(1.-smoothstep(5.29,6.06,t))
			phase+=DT*PI*pace/Stride.length_at(pace)
			z+=pace*DT
			g.player.position=Vector3(-.31,0.,z)
			lead.clock=t+3.3
			lead.speed=pace/Stride.SPRINT
			lead.stride=fposmod(phase,TAU)
			lead.greeting=t-3.81 if t>=3.81 else 2.
			lead.listening=.91*smoothstep(3.24,3.92,t)
			lead.focus_turn=Vector2(.092 if role==1 else -.08,.021)
			var jaw:=smoothstep(4.13,4.43,t)*(1.-smoothstep(5.82,6.24,t))*(.21+.13*sin(t*14.)+.09*sin(t*23.))
			lead.speak(Vector4(jaw,.43*jaw,.32*jaw,.37*jaw),DT)
			if "turntable" in requested:
				lead.greeting=2.
				lead.listening=.0
			lead._pose(.0)
			lead.performer._process(DT)
			var target:=Vector3(-.31,lerpf(.94,1.498,approach),z)
			var angle:=lerpf(-.38,.235,approach)*(1. if role==1 else -1.)
			g.camera.position=target+Vector3(sin(angle),.061,cos(angle))*lerpf(3.48,1.21,approach)
			g.camera.look_at(target)
			g.camera.fov=lerpf(36.,18.,approach)
			if "close" in requested:
				# Start at the side of the face and arc toward the eyes.
				# Hold the same lens through a blink, glance and reply.
				target = lead.face.to_global(Vector3(0,.098,.056))
				angle = lerpf(-.47,.18,smoothstep(.0,6.48,t))*(1. if role==1 else -1.)
				g.camera.position=target+Vector3(sin(angle),.051,cos(angle))*lerpf(1.31,.924,approach)
				g.camera.look_at(target)
				g.camera.fov=19.9
			if "turntable" in requested:
				angle=lerpf(-.44,-2.69,smoothstep(.31,5.85,t))
				target=Vector3(-.31,.977,z)
				g.camera.position=target+Vector3(sin(angle)*2.74,.137,cos(angle)*2.74)
				g.camera.look_at(target)
				g.camera.fov=37.
			lead.face.partner_eye=g.camera.position
			if "close" in requested:
				var glance:=smoothstep(2.97,3.11,t)*(1.-smoothstep(3.71,3.84,t))
				lead.face.partner_eye+=Vector3(.46 if role==1 else -.46,-.19,.0)*glance
			lead.face._process(DT)
			lead.face.finish.set_shader_parameter("effort",Vector4(.0,.0,smoothstep(5.51,6.77,t)*(.36 if role==1 else .68),.0))
			if "close" in requested:
				var smile:=smoothstep(5.7,6.62,t)*(.24 if role==1 else .83)
				lead.face.finish.set_shader_parameter("effort",Vector4(.0,.0,smile,.0))
			RenderingServer.global_shader_parameter_set("gas_portrait_time",t+.82)
			await RenderingServer.frame_post_draw
			if i<0:continue
			var frame:=root.get_texture().get_image()
			var index:int=i+FRAMES*(role-1)
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg("user://walk%03d.jpg"%index,.99)!=OK:
				push_error("Invalid frame "+str(index))
				quit(1)
				return
			if i%60==0:print("VIEW ",index)
	print("PASS tracking")
