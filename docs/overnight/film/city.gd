extends SceneTree
# Two shuttles, one river, real timetable. A take starts partway through
# a scheduled inter-station run. The camera follows the moving carriage.
const Driver:=preload("res://tests/test_driver.gd")
const RATE:=30
var g:Driver
var t:=0
var args:=OS.get_cmdline_user_args()

func _initialize()->void:call_deferred("run")

func setup()->bool:
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not OS.get_user_data_dir().simplify_path().begins_with(base+"/"):
		quit(2)
		return false
	seed(9673)
	root.unfocusable=true
	root.gui_disable_input=true
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.set_process_unhandled_input(false)
	g.get_node("RenderReport").set_process_input(false)
	g.get_node("RenderReport").hide()
	g.pacing.automatic=false
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.player.hide()
	g.camera.cull_mask=0xfffff
	if "night" in args:g.city.change_time()
	elif not "day" in args:g.city.toggle_golden_hour()
	if "rain" in args:g.city.toggle_rain(g.camera)
	g.city.weather.hold=220.
	g.camera.far=3600.
	print("ROLL ",root.size," ",args)
	return true

func run()->void:
	if not setup():return
	for shot in ["sky","span","express","leader","crosstown","red","windward","avenue","river","crest","junction"]:
		if shot in args or "all" in args:
			await expose(shot)
	print("PASS city footage ",t)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	quit()

func expose(shot:String)->void:
	var b=g.metro.tracks[1]
	var a=g.metro.tracks[0]
	a.reset(2,1)
	b.reset(2,1)
	a.advance(a.DWELL+4.26)
	b.advance(b.DWELL+2.63)
	if shot=="junction":
		b.reset(1,1)
		b.advance(b.DWELL+2.32)
	if shot=="windward":a.advance(1.1)
	if shot=="leader":b.advance(.42)
	if shot=="express":b.advance(.23)
	if shot=="span":b.advance(.51)
	print("TAKE ",shot," ",t," A ",a.car.global_position," B ",b.car.global_position)
	var n:=6*RATE
	for frame in n:
		g._process(1./RATE)
		var u:=float(frame)/n
		var p:Vector3=b.car.global_position
		var q:Vector3=a.car.global_position
		var eye:=Vector3.ZERO
		var aim:=Vector3.ZERO
		var fov:=43.
		var bank:=.0
		match shot:
			"sky":
				eye=Vector3(185.-56.*u,88.-39.*u,103.-96.*u)
				aim=Vector3(17.-21.*u,25.-13.*u,-25.-32.*u)
				fov=41.-4.*u
				bank=.013*sin(u*PI)
			"span":
				eye=Vector3(160.-36.*u,10.+6.*u,-27.-16.*u)
				aim=Vector3(p.x*.42+138.*.58,10.+2.*u,-69.)
				fov=37.
			"express":
				eye=p+Vector3(28.-6.*u,4.5-4.1*u,8.+6.*u)
				aim=p+Vector3(8.+4.*u,1.01,0.)
				fov=30.+3.*u
				bank=-.024
			"leader":
				eye=p+Vector3(20.1+4.*u,1.2+1.87*u,-3.5-3.*u)
				aim=p+Vector3(15.57,1.16,0.)
				fov=34.
			"crosstown":
				eye=Vector3(128.+24.*u,11.+13.*u,-86.-8.*u)
				aim=Vector3(139.*.45+p.x*.55,15.7,-69.)
				fov=36.
			"red":
				eye=Vector3(148.-20.*u,3.03+9.9*u,40.-20.*u)
				aim=Vector3(135.+8.*u,4.09-1.73*u,0.)
				fov=38.
			"windward":
				eye=q+Vector3(4.17-1.*u,4.72-4.2*u,26.-4.12*u)
				aim=q+Vector3(0.,1.23,15.24)
				fov=32.
			"avenue":
				eye=Vector3(-25.9+3.*u,3.1-1.82*u,16.+10.*u)
				aim=Vector3(-23.,6.8-4.41*u,-22.-11.*u)
				fov=40.
			"river":
				eye=Vector3(143.-9.*u,17.04+20.*u,30.-82.*u)
				aim=Vector3(125.-27.*u,5.22+6.*u,-92.-12.*u)
				fov=45.
			"crest":
				eye=Vector3(140.-6.*u,5.82+12.*u,-43.+51.*u)
				aim=Vector3(143.-9.*u,6.-4.*u,2.+35.*u)
				fov=47.
			"junction":
				eye=Vector3(-19.+8.*u,20.+4.*u,-64.+2.*u)
				aim=Vector3(-23.+24.*u,13.02,-70.)
				fov=55.
		g.camera.global_position=eye
		g.camera.look_at(aim)
		g.camera.rotate_object_local(Vector3.BACK,bank)
		g.camera.fov=fov
		g.city.update_weather(g.camera,g.wind)
		g.camera.reset_physics_interpolation()
		if frame%90==0:print("DATA ",shot," ",t," ",p,q)
		t+=1
		await process_frame
