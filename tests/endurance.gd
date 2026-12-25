extends SceneTree

# Repeat a fixed stint past the coast and through town in night rain.
# Report frame intervals separately from the scripted update. Moving the
# car directly keeps the same viewpoint from lap to lap despite traffic.
const Driver:=preload("res://tests/test_driver.gd")
var g:Node3D
var count:=0
var start:=0
var previous:=0
var elapsed:=0.
var samples:=PackedFloat32Array()
var frames:=PackedFloat32Array()
var car:Node3D
var round_id:=0
var turns:=4
var bad:=false
var last_lap:=0
var lap_start:=0
var csv:FileAccess
var simulation := false

func _initialize()->void:call_deferred("run")

func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	var save:=ProjectSettings.globalize_path("user://").simplify_path()
	simulation="--simulation" in OS.get_cmdline_user_args()
	if not save.begins_with(folder+"/") or (DisplayServer.get_name()=="headless")!=simulation:
		push_error("Run Test-GasCity.ps1 -DriveLaps 4 to use an isolated graphical profile.")
		quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--laps="):turns=clampi(int(arg.get_slice("=",1)),1,8)
	root.mode=Window.MODE_FULLSCREEN if "--drive-fullscreen" in OS.get_cmdline_user_args() else Window.MODE_WINDOWED
	if not simulation:
		print("Drive requested ", "fullscreen" if root.mode==Window.MODE_FULLSCREEN else "windowed", " / ",Engine.get_architecture_name())
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	if simulation:
		print("Fixed 60 Hz simulation only. Frame times measure test throughput without rendering.")
	else:
		var view:Camera3D=g.camera
		var start_view:=[view.transform,view.fov,view.cull_mask]
		var boot:=Time.get_ticks_msec()
		var screen:=preload("res://scripts/street_warmup.gd").new()
		screen.warm(g)
		await screen.tree_exited
		await process_frame
		if [view.transform,view.fov,view.cull_mask]!=start_view or not g.game_interface.title_screen.page.visible:
			push_error("Street warmup left the camera or menu in a preview state")
			bad=true
		print("First render and warmup ",Time.get_ticks_msec()-boot," ms")
		print("Actual window ",root.size," 3D scale ",root.scaling_3d_scale," focus ",root.has_focus()," renderer ",RenderingServer.get_current_rendering_method())
	g._start_island()
	# The benchmark teleports through the start gate at a fixed speed.
	# Retire the timed event so it cannot manufacture a personal best
	# or stop the simulation on its results panel.
	g.coast_clock.leave(g)
	car=g.current_car
	g.city.toggle_rain(g.camera)
	g.city.change_time()
	g.using_pad=false
	seed(6632)
	csv=FileAccess.open("user://endurance.csv",FileAccess.WRITE)
	if not csv or not car:
		push_error("Cannot start the drive or write its report")
		quit(2)
		return
	print("Performance samples ",csv.get_path_absolute())
	report("sim_s,wall_s,frames,step_ms,p95_ms,frame_ms,f95_ms,nodes,objects,orphans,resources,heap_mb,gpu_mb,draws,triangles,pipelines,tweens,marks,people,parked,born,clouds,mist,driving")
	start=Time.get_ticks_usec()
	previous=start
	lap_start=start
	while true:
		var now:=Time.get_ticks_usec()
		var dt:=1./60. if simulation else clampf((now-previous)*.000001,.001,.2)
		frames.append((now-previous)*.001)
		previous=now
		var before:=Time.get_ticks_usec()
		step(dt)
		samples.append((Time.get_ticks_usec()-before)*.001)
		count+=1
		if elapsed>=(round_id+1)*12.:
			measure()
			round_id+=1
			if round_id%10==0:
				if simulation:
					print("Simulated lap ",round_id/10,"   ",count-last_lap," updates")
				else:
					print("Lap ",round_id/10,"  ",snappedf((count-last_lap)*1000000./maxi(1,now-lap_start),.01)," FPS")
				last_lap=count
				lap_start=now
		if elapsed>=120.*turns or (not simulation and now-start>turns*150000000):
			break
		await process_frame
	csv.close()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if round_id!=turns*10:
		push_error("Drive incomplete after %d of %d samples (%.1f of %.1f simulated seconds)"%[round_id,turns*10,elapsed,120.*turns])
		quit(1)
		return
	if bad:
		push_error("Unstable pools or orphaned nodes in test drive")
		quit(1)
		return
	print("PASS endurance")
	quit()

func step(dt:float)->void:
	var t:=fposmod(elapsed,120.)
	g.terrain.begin_step()
	var angle:=.04-TAU*minf(t,87.)/87.
	var p:Vector2=g.city.island.shore(angle,37.35)
	var a:Vector2=g.city.island.shore(angle-.006,37.35)
	if t>=87.:
		var leg:=TAU*(t-87.)/33.
		p=Vector2(402.*cos(leg),69.)
		a=p+Vector2(-1 if sin(leg)>=0 else 1,0.)
	var gap:=p-a
	if g.coast_clock.open() or not g.current_car:
		push_error("Lost the driver at %s"%t)
		bad=true
		g.current_car=car
		g.player.hide()
	car.position=Vector3(p.x,0,p.y)
	car.rotation=Vector3(0,atan2(gap.x,gap.y),0)
	car.set_meta("speed",43.)
	# The moving test overrides transforms. Keep the limiter and tire
	# history continuous on the coast as they are in ordinary driving.
	var dynamics=g.vehicle_effects.control(car)
	dynamics.speed=43.
	dynamics.heading=car.rotation.y
	dynamics.position=car.position
	g.player.position=car.position
	g.heat=0.
	if count%139==38:
		g.gas=100.
		g.toot()
	g._process(dt)
	# This camera car is teleported at 43 m/s, straight through other
	# traffic, with no way to steer or bail out. Clear only its own fire
	# so the lap still measures traffic, debris, smoke and nearby wrecks.
	# The occupied-car countdown and loss sequence run in tests/wrecks.
	if g.wrecks.fires.has(car):
		g.wrecks.release(car)
	# Count frames directly to avoid rounding down the last sample.
	elapsed=(count+1)/60. if simulation else elapsed+dt

func report(line:String)->void:
	csv.store_line(line)
	csv.flush()
	print(line)

func measure()->void:
	var crowd:Node=g.island_crowds
	if crowd._active.size()+crowd._resting.size()!=crowd.LIMIT or g.clouds.size()>18 or g.island_traffic.fleet.size()!=g.island_traffic.MOVING+g.island_traffic.PARKED:
		bad=true
	if Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)>0:
		bad=true
	samples.sort()
	frames.sort()
	var data:=[roundi(elapsed),roundi((Time.get_ticks_usec()-start)*.000001),count]
	for list in [samples,frames]:
		var total:=0.
		for value in list:total+=value
		data.append(snappedf(total/list.size(),.01))
		data.append(snappedf(list[floori(list.size()*.95)],.01))
	for key in [Performance.OBJECT_NODE_COUNT,Performance.OBJECT_COUNT,Performance.OBJECT_ORPHAN_NODE_COUNT,Performance.OBJECT_RESOURCE_COUNT]:
		data.append(int(Performance.get_monitor(key)))
	data.append(roundi(OS.get_static_memory_usage()/1048576.))
	data.append(roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.))
	for key in [Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME,Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME,Performance.PIPELINE_COMPILATIONS_DRAW]:
		data.append(int(Performance.get_monitor(key)))
	data.append_array([get_processed_tweens().size(),g.vehicle_effects.marks.size(),g.people.size(),g.island_crowds._resting.size(),g.island_crowds._born,g.clouds.size(),g.vehicle_effects.droplets.size(),int(g.current_car!=null)])
	report(",".join(data.map(func(v):return str(v))))
	samples.clear()
	frames.clear()
