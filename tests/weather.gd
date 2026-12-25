extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Weather:=preload("res://scripts/island_weather.gd")
var failures:=0
var g:Driver
var c:Node3D
var w:Weather
var changes:=0

func _initialize()->void:call_deferred("run")

func check(good:bool,line:String)->void:
	if good:print("OK ",line)
	else:
		failures+=1
		push_error("FAIL "+line)

func key(code:Key,shift:=false)->void:
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.shift_pressed=shift
	root.push_input(event,true)

func film_matches()->bool:
	if c.paint_materials.is_empty():return false
	for mat:ShaderMaterial in [c.sidewalk,c.facade_sidewalk,c.asphalt]+c.paint_materials.values():
		var film:Variant=mat.get_shader_parameter("wetness")
		if film==null or not is_equal_approx(float(film),w.applied):return false
	return absf(w.applied-w.film)<.01

func drainage()->void:
	const Drain:=preload("res://scripts/runoff.gd")
	var pool:=Drain.new()
	var coarse:=Drain.new()
	pool.settle(.234,false)
	check(pool.levels.y>.5 and pool.levels.y<.675 and absf(pool.levels.z-.234)<.00001,"Steady drizzle stays below the drain lip")
	pool.settle(.0,false)
	var divergence:=.0
	for step in 30:
		for j in 60:pool.advance(1.,1./60.)
		coarse.advance(1.,1.)
		divergence=maxf(divergence,absf(coarse.levels.y-pool.levels.y))
	check(divergence<.0001,"Catchment integration is stable at long frame times")
	check(pool.levels.y>.99 and pool.levels.z>.98,"Heavy rain fills the gutter and feeds the inlet")
	pool.advance(.0,6.)
	check(pool.levels.y>.5 and pool.levels.y<.96,"Residual water runs after the rain ends")
	pool.advance(.0,90.)
	check(pool.levels==Vector4.ZERO,"No water left running on a dry street")
	var system:=w.runoff
	var grates:MultiMesh=c.get_node("StormGrates").multimesh
	check(system.drains.size()==100 and system.drains.size()==grates.instance_count,"All public works inlets have a catchment")
	var near:=0
	for i in system.drains.size():
		var p:Vector3=system.drains[i]
		var x:float=floori(i/10.)-5
		var z:float=i%10-5
		var at:Vector2=Vector2(x,z)*c.BLOCK+c.STORM_DRAIN_OFFSET
		if not (p-Drain.MID).is_equal_approx(Vector3(at.x,0,at.y)):
			check(false,"Drains follow installed castings")
			return
		system.track(p)
		near=maxi(near,system.water.multimesh.visible_instance_count)
	check(near>0 and near<=Drain.MAX_NEAR,"Only nearby gutters enter the draw list")
	system.track(Vector3(245.,12.,243.))
	check(system.water.multimesh.visible_instance_count==0,"No repeated phantom grate outside the city blocks")
	system.track(g.camera.global_position)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	c=g.city
	w=c.weather
	w.random.seed=530612
	c.rain_changed.connect(func():changes+=1)
	var sun:float=c.sun.light_energy
	var haze:float=c.atmosphere.fog_density
	key(KEY_R)
	check(c.wet and w.phase==w.STORM and c.rain_sheets.visible and is_equal_approx(c.road_grip(),.70),"R still calls up heavy rain immediately")
	check(film_matches(),"Storm wets lanes, sidewalks and paint together")
	if not c.rain_sheets:
		quit(1)
		return
	var low:float=c.sun.light_energy
	var strength:float=c.rain_material.get_shader_parameter("strength")
	var rain_sheet_id:int=c.rain_sheets.get_instance_id()
	drainage()
	var cover=c.shelters
	var counts:Dictionary=cover.counts
	check(counts.get(&"Bridge")==204 and counts.get(&"Receiving")==392 and counts.get(&"Canvas",0)>700 and counts.get(&"Shop",0)>40
		and counts.get(&"WeatherRoof")==10 and counts.get(&"Platform")==10,"Canopies, platforms, storefronts and all bridge segments intercept rain")
	check(cover.data.get_data_size()<262144 and c.rain_material.get_shader_parameter("sheltered"),"Sparse roof map reaches the live material within 256 KiB")
	var field=c.rain_sheets
	var total:=0
	for batch:MultiMesh in field.batches:
		total+=batch.instance_count
	check(total==46550,"Bounded rain budget across four concentric volumes")
	field.drift=Vector3(95.995,95.995,95.995)
	field.advance(Vector3.ZERO,Vector2(1.,-1.),1.,.015)
	check(field.drift.distance_to(Vector3(.0505,.010,95.9395))<.00002,"Integrated wind and fall clock wrap without a discontinuity")
	var held:Vector3=field.drift
	field.advance(Vector3(5.,.0,.0),Vector2.LEFT,1.,.0)
	check(field.drift==held and field.speed==Vector3.ZERO,"Camera adjustments in photo mode hold the rain in place")
	field.advance(Vector3(51.,11.,-77.),Vector2.LEFT,1.,.016)
	check(field.speed==Vector3.ZERO,"Camera cuts do not drag a trail")
	field.advance(Vector3(51.2,11.,-77.),Vector2.LEFT,1.,.016)
	check(field.speed.x>1. and field.speed.x<13.,"Vehicle movement enters the shutter speed smoothly")
	check(not c.update_storm(16.04) and w.glow>.0 and w.discharge.visible and w.discharge.light_energy>low,"The flash precedes the sound when a large step crosses the strike")
	var axis:=Vector3(w.bolt.x,w.bolt.w*.73,w.bolt.y).normalized()
	check(w.discharge.global_basis.z.dot(axis)>.999 and not w.discharge.shadow_enabled
		and is_equal_approx(c.sun.light_energy,low),"Cloud light follows the bolt without turning or brightening the sun")
	var replies:=0
	for i in 62:
		if c.update_storm(.09):replies+=1
	check(replies==1 and not w.discharge.visible and is_zero_approx(w.discharge.light_energy) and is_equal_approx(c.sun.light_energy,low),"One delayed thunderclap with normal lighting restored")
	key(KEY_R)
	check(not c.wet and not w.locked and is_equal_approx(c.sun.light_energy,sun),"R returns to fair weather")
	check(film_matches() and w.film==.0,"Clear preset removes the entire surface film")
	var seen:={}
	for i in 9:
		key(KEY_R,true)
		seen[w.phase]=true
		match w.phase:
			w.DRIZZLE:
				field.advance(g.camera.global_position,Vector2.ZERO,w.rain,.01)
				check(field.batches[2].visible_instance_count<field.batches[2].instance_count/3,"Drizzle reduces submitted geometry")
				check(c.wet and c.rain_material.get_shader_parameter("strength")<strength and c.road_grip()>.7 and c.road_grip()<1.,"Fine rain with intermediate grip")
				g.sound.rain(true,false,false,w.rain)
				var db:float=g.sound.rain_player.volume_db
				g.sound.rain(true,false,false,1.)
				check(g.sound.rain_player.volume_db>db+8.,"Light rain is quieter")
				var calls:=0
				for j in 201:
					if c.update_storm(.21):calls+=1
				check(calls==0,"Drizzle has no lightning")
			w.MIST:
				check(not c.wet and c.atmosphere.fog_density>haze*4. and c.sun.light_energy<sun,"Sea mist reduces visibility without rain")
			w.SUNSHOWER:
				check(c.wet and c.sun.light_energy>low and c.atmosphere.fog_density<haze*3.,"Sunlit showers")
			w.BREAKS:
				check(not c.wet and not c.rain_sheets.visible and c.asphalt.get_shader_parameter("wetness")>.5,"Sky clears before water evaporates")
				check(film_matches(),"Wet paving persists after the last visible drops")
				var tire:=Vector3(1.32,0.,11.)
				check(c.tyre_water(tire)>.5 and c.foot_surface(tire)==0,"Tyres still pick up a puddle after rain ends")
				check(is_zero_approx(c.tyre_water(Vector3(9.,.0,11.))),"No puddle spray from a dry lot")
			w.SQUALL:
				check(w.wind(Vector3.RIGHT,2.).length()>1.4,"Coastal gust")
	check(seen.size()==w.TITLE.size() and not w.locked,"Cycle all patterns and return to Auto")
	w.cycle(c,g.camera,-1)
	check(w.locked and w.phase==w.BREAKS,"Backward cycling wraps from Auto")
	w.cycle(c,g.camera)
	w.cycle(c,g.camera)
	w.cycle(c,g.camera,-1)
	check(not w.locked and w.phase==w.BREEZE,"Backward cycling can restore Auto")
	w.select(c,g.camera,w.DRIZZLE,false)
	w.begin(w.BREAKS,20.)
	for frame in 70:w.tick(c,g.camera,.25)
	var runoff:=w.runoff.levels
	var previous:=w.save_front()
	var street_film:=w.film
	var distance:float=w.elapsed
	w.select(c,g.camera,w.CLEAR)
	w.resume(c,g.camera,previous)
	check(runoff==w.runoff.levels,"An event restores the curb depth, discharge and tracer phase")
	check(not c.wet and w.phase==w.BREAKS and w.elapsed==distance and w.film==street_film,"A temporary event restores the exact front")
	check(film_matches(),"Leaving an event restores the pavement too")
	for frame in 32:w.tick(c,g.camera,.25,false)
	check(w.elapsed==distance and runoff.y==w.runoff.levels.y,"Timed runs hold both the front and the water level")
	for frame in 130:w.tick(c,g.camera,.25)
	check(w.film<street_film and w.film>.0 and w.phase==w.BREAKS,"Sun gradually dries the road")
	check(film_matches(),"All three surfaces follow evaporation")
	w.select(c,g.camera,w.SUNSHOWER)
	for frame in 96:w.tick(c,g.camera,1.)
	check(c.wet and w.locked and w.hold>0.,"A chosen pattern stays put")
	var first:int=changes
	var states:={}
	w.select(c,g.camera,w.BREEZE,false)
	var abrupt:=0
	var invalid:=0
	for frame in 12000:
		var prev:=w.air
		var grip:float=c.road_grip()
		var rain:bool=c.wet
		w.tick(c,g.camera,.25,true,true)
		w.lightning(c,.25)
		states[w.phase]=true
		if absf(c.road_grip()-grip)>.01 or prev.distance_to(w.air)>.086:abrupt+=1
		if rain!=c.wet and c.rain_sheets.visible:invalid+=1
		if c.wet!=(w.rain>.02) or w.film<.0 or w.film>1. or not w.air.is_finite():invalid+=1
	print("50 simulated minutes  ",states.size()," climates  ",changes-first," precipitation switches  ",abrupt," jumps  ",invalid," inconsistent frames")
	check(states.size()>=7 and changes-first>=6 and abrupt==0 and invalid==0,"Natural fronts and gradual grip without rain indoors")
	check(c.rain_sheets.get_instance_id()==rain_sheet_id and c.rain_sheets.get_child_count()==4,"All conditions reuse the original world rain volumes")
	w.select(c,g.camera,w.BREEZE,false)
	await preload("res://tests/audio_shutdown.gd").finish(self,g)
	if not failures:print("PASS weather")
	quit(1 if failures else 0)
