extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0
var switches:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,words:String)->void:
	if ok:print("OK ",words)
	else:
		failures+=1
		push_error("FAIL "+words)

func key(code:Key)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var city:=g.city
	var ui:=g.game_interface
	var story:=g.campaign
	var label:=ui.clock_label
	var borough:=city.island.upper_floors
	var clocks:=0
	for set_piece in city.find_children("ClockTowers","MultiMeshInstance3D",true,false):
		if set_piece.material_override==borough.clock and set_piece.multimesh.mesh==preload("res://assets/detail/CivicClock.res"):
			clocks+=set_piece.multimesh.instance_count
	check(clocks==4,"All four civic towers use the same running clock and separate hand geometry")
	story.start_as(1)
	g._process(.5)
	check(label.text=="2:00 PM" and city.clock_minutes==840.,"Phone holds new game time")
	story.close_phone()
	g._toggle_pause()
	g._process(.5)
	g._toggle_pause()
	check(city.clock_minutes==840.,"Pause holds the clock")
	var two:=Vector4(.0,1.,sqrt(.75),.5)
	var dial:Vector4=borough.clock.get_shader_parameter("hands")
	check(dial.is_equal_approx(two),"Paused hands agree at two o'clock")
	city.time_changed.connect(func(_night:bool):switches+=1)
	city.weather.select(city,g.camera,city.weather.CLEAR)
	g._process(.5)
	check(label.text=="2:01 PM" and switches==0,"Weather lock allows time to pass without rebuilding the lights")
	for frame in 7170:city.advance_clock(1./60.)
	check(label.text=="6:00 PM" and city.golden_hour and not city.night and switches==1,"Golden hour after two minutes")
	var bright:=city.sun.light_energy
	city.advance_clock(25.)
	check(city.sun.light_energy<bright and city.twilight>0. and switches==1,"Dusk fades without toggling the lamps")
	var car:=g.player_car
	g.player.position=car.position+Vector3.LEFT*1.57
	g._change_vehicle()
	g.boarding.finish()
	city.set_clock(1139.5)
	check(label.text=="6:59 PM" and not city.night and g.current_car==car,"Still light before 7 PM in the car")
	g._process(.25)
	var lamps:=car.get_node_or_null("Headlights")
	check(label.text=="7:00 PM" and city.night and not city.golden_hour and switches==2 and ui.moon_icon.visible and not ui.sun_icon.visible,"Night begins on the 7 PM tick")
	check(lamps!=null and lamps.visible and city.street_lights[0].visible and city.boulevard._neon_finish.get_shader_parameter("night"),"Headlights, street lights and neon switch on")
	city.advance_clock(150.)
	check(label.text=="12:00 AM" and city.night and switches==2,"Midnight wraps with lights still on")
	city.advance_clock(179.75)
	check(label.text=="5:59 AM" and city.night,"Night lasts through 5:59 AM")
	g._process(.25)
	check(label.text=="6:00 AM" and not city.night and switches==3 and ui.sun_icon.visible and not ui.moon_icon.visible,"Day begins on the 6 AM tick")
	check(lamps!=null and not lamps.visible and not city.street_lights[0].visible and not city.boulevard._neon_finish.get_shader_parameter("night"),"Headlights, street lights and neon switch off")
	city.advance_clock(180.)
	check(label.text=="12:00 PM" and not city.night and city.twilight==.0,"Noon uses PM and daylight")
	dial=borough.clock.get_shader_parameter("hands")
	check(dial.is_equal_approx(Vector4(0.,1.,0.,1.)),"Both hands point up at noon")
	key(KEY_K)
	check(city.golden_hour and label.text=="6:00 PM","K moves the clock to golden hour")
	key(KEY_N)
	check(city.night and label.text=="9:00 PM","N selects night")
	key(KEY_N)
	check(not city.night and label.text=="8:00 AM","N returns to morning")
	city.set_clock(1387.)
	g._save_side_progress(true)
	city.set_clock(720.)
	g._load_side_progress()
	check(city.night and label.text=="11:07 PM","Side progress restores time to the minute")
	dial=borough.clock.get_shader_parameter("hands")
	check(dial.is_equal_approx(Vector4(sin(TAU*7./60.),cos(TAU*7./60.),sin(TAU*667./720.),cos(TAU*667./720.))),"Loaded time sets both hands to the exact minute including the hour's fractional rotation")
	story.join("final")
	g._process(.25)
	check(story.race.active and not city.night and city.golden_hour and city.clock_minutes==1387.,"A sunset race holds street time")
	story.hold()
	check(city.night and label.text=="11:07 PM","The street lights return after the race")
	story.join("forecast")
	g._process(.25)
	check(city.clock_minutes==1387.,"A staged broadcast holds street time")
	story.hold()
	city.advance_clock(720.)
	check(city.clock_minutes==1387. and city.night,"A full cycle is twelve minutes")
	# The key crosses the avenue, with both the camera and weather locked.
	var orbit := {}
	for at in [480., 750., 840., 1020., 1080., 1139.99, 1140., 1439.99, 0., 359.99, 360.]:
		city.set_clock(at)
		orbit[at]=city.sun.global_basis.z
	var am:Vector3=orbit[480.]
	var pm:Vector3=orbit[1020.]
	var noon:Vector3=orbit[750.]
	var midday_length:=Vector2(noon.x,noon.z).length()/noon.y
	var late_length:=Vector2(pm.x,pm.z).length()/pm.y
	check(am.x*pm.x<-.4 and noon.y>.8 and midday_length<late_length*.5,"Opposite shadows at 8 and 5 and short shadows at solar noon")
	for edge in [[1139.99,1140.],[1439.99,0.],[359.99,360.]]:
		check(orbit[edge[0]].angle_to(orbit[edge[1]])<.0002,"Light direction is continuous at "+str(edge[1]))
	city.set_clock(480.)
	var initial_axis:=city.sun.global_basis.z
	var original_map:=city.street_shadows.atlas
	city.advance_clock(1./60.)
	var turn:=initial_axis.angle_to(city.sun.global_basis.z)
	check(turn>1e-5 and turn<.00022,"Each running frame advances the light")
	check(city.street_shadows.atlas==original_map and city.street_shadows.last_axis.is_equal_approx(city.sun.global_basis.z),"The same projected texture follows the key across frames")
	city.set_lighting(false,false)
	check(city.sun.global_basis.z.is_equal_approx(orbit[840.]),"A fixed day race overrides a moving daytime sun")
	city.sync_clock()
	check(city.sun.global_basis.z.is_equal_approx(city.street_shadows.last_axis) and city.sun.global_basis.z.angle_to(initial_axis)<.00022,"Exiting a daytime race restores the exact street angle")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.25).timeout
	if failures==0:print("PASS city_clock")
	quit(failures)
