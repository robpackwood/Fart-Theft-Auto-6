extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Story:=preload("res://scripts/story_log.gd")
var g:Driver
var j:Node
var tower_steam:MultiMeshInstance3D
var issues:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,why:String)->void:
	if not ok:
		issues+=1
		push_error(why)
	else:print("OK ",why)

func press(code:int,pad:=false)->void:
	for down in [true,false]:
		var event:InputEvent
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func tick(frames:int)->void:
	for i in frames:g._process(.05)


func sail(limit:float,dive:=true,sprint:=true,boost:=true)->void:
	var m=j.crossing
	var r=j.course
	g.keys=[KEY_W]
	if sprint:g.keys.append(KEY_SHIFT)
	var attempts:=0
	while attempts<1700 and not m.ready:
		var s:float=r.along(m.pos)
		if s>=limit:break
		if boost and m.charge>=1. and m.turbo<.21 and s>17.6 and s<277.:
			press(JOY_BUTTON_RIGHT_SHOULDER,true)
		if dive and r.threat>=0 and m.dive<=.0 and s>r.crossing[r.threat]-6.31:
			press(JOY_BUTTON_A,true)
		tick(1)
		attempts+=1
	g.keys=[]
	check(attempts<1700,"Course reachable at %.1f m, actual %.1f"%[limit,r.along(m.pos)])

func wait_for_note(tuned:=true)->void:
	var attempts:=0
	while attempts<260 and (j.outage>=.0 or j.panel.settle>.0 or (tuned and absf(j.panel.needle-j.panel.center)>.029)):
		tick(1)
		attempts+=1
	check(attempts<260,"Circuit %d ready, pressure %.3f / %.3f"%[j.stage,j.panel.needle,j.panel.center])

func posters(shaded:bool)->bool:
	if g.city.billboard_letters.size()!=46:return false
	for words:Label3D in g.city.billboard_letters:
		if words.shaded!=shaded:return false
	return true

func supply(running:bool)->bool:
	var plant:=tower_steam.get_parent() as MeshInstance3D
	var material:=plant.material_override as ShaderMaterial
	var works:=plant.get_node("Powerhouse") as Node3D
	return tower_steam.visible==running and material.get_shader_parameter("online")==running and works.finish.get_shader_parameter("online")==running

func restored(street:Vector3,light:bool,fov:float,env:Environment)->void:
	check(not j.host.active and not j.host.hero.guided and g.game_interface.gameplay.visible,"Exit hands back movement and HUD")
	check(g.city.night==light and not j.grid.active and j.grid.energy==j.grid.NORMAL and g.city.window_spill.supply==j.grid.NORMAL,"Power and street lighting restored")
	check(supply(true) and tower_steam.is_visible_in_tree(),"Cooling towers run again on the street")
	check(posters(not light),"Street adverts restored on exit")
	check(j.course.water.foam.window==null and j.course.water.foam.live==0,"Release foam viewport and path on departure")
	check(not j.crossing.lagoon.submerged and not j.course.water.visible and not j.course.water.registered,"Diving and wave overrides cleared")
	check(g.player.position.distance_to(street)<.55,"Returned to the ferry gate")
	check(absf(g.camera.fov-fov)<.7 and g.camera.environment==env,"Street camera restored")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	# Accelerated play advances the simulation, not the audio device.
	g.sound.voices.gain=.0
	var c:=g.campaign
	c.live=true
	c.logbook.start()
	var task:=c.odd_jobs
	var gate:Vector3=task.address("watt")
	var money:=g.wallet.balance
	var night:=g.city.night
	var fov:=56. if g.close_camera else 65.
	var env:=g.camera.environment
	tower_steam=g.city.get_node("Gas City Nuclear/Cooling Towers")
	check(supply(true) and tower_steam.is_visible_in_tree(),"Station is online before the job")
	c.join("watt")
	j=task.job
	if not j:
		push_error("Watt missing from the job list")
		quit(1)
		return
	var m=j.crossing
	var channel=j.course
	var daymarks:bool=channel.markers.size()==16
	for i in channel.markers.size():
		var mark:MeshInstance3D=channel.markers[i]
		var anchor:Vector2=channel.float_positions[i]
		var kind:="Port" if i<8 else "Starboard"
		daymarks=daymarks and mark.mesh.resource_name==kind and channel.flat(mark.position).is_equal_approx(anchor)
	check(daymarks,"Sixteen port and starboard buoys remain at their channel anchors")
	var ladder:=j.plant.get_node_or_null("Ladder") as MeshInstance3D
	check(ladder!=null and ladder.position.is_equal_approx(j.plant.LIP) and ladder.get_aabb().position.y< -8.6,"Climb spans the waterline and top rung")
	var tin_fit:bool=channel.cans.size()==9
	for i in channel.cans.size():
		var loc:Vector2=channel.FOOD[i]
		var tin:MeshInstance3D=channel.cans[i]
		tin_fit=tin_fit and tin.mesh==preload("res://assets/missions/Chili.res")
		tin_fit=tin_fit and channel.collect(channel.at(loc.x,loc.y+2.51))==-1
		tin_fit=tin_fit and channel.collect(channel.at(loc.x,loc.y+2.49))==i and not tin.visible
	check(tin_fit,"Nine chili cans collect once inside the original 2.5 m radius")
	channel.reset(0,0.)
	var actors:bool=m.pod.pod.size()==3
	for dolphin in m.pod.pod:
		actors=actors and dolphin.get_bone_count()==7 and dolphin.body.skin.get_bind_count()==7
		actors=actors and dolphin.body.mesh==preload("res://assets/missions/Bottlenose.res")
		actors=actors and dolphin.get_bone_parent(4)==3 and dolphin.get_bone_parent(5)==0
	check(actors and m.pod.pod[2].scale.x>m.pod.pod[1].scale.x,"Three skinned dolphins have separate tail and flipper poses")
	check(supply(false) and tower_steam.get_parent().is_visible_in_tree(),"Plant stays visible without steam or green rim lighting")
	check(task.active and task.deck.visible and task.hero.guided and j.stage==0 and channel.distance>300.,"The full hero reaches North Pier")
	check(gate.distance_to(Vector3(218.5,.0,-607.24))<.14,"Correct nuclear ferry gate")
	press(KEY_E)
	press(KEY_F)
	check(not j.ascending and m.bursts==0,"No shore shortcut or dry-land jet")
	press(KEY_TAB)
	tick(28)
	check(c.phone.visible and task.stopped and channel.water.clock==.0,"Phone freezes the tide")
	c.close_phone()
	sail(91.)
	check(m.below>.47 and m.lagoon.submerged and g.camera.position.y<-1.42,"Dive below the real hull")
	var time:float=channel.water.clock
	var player:=g.player.position
	press(KEY_ESCAPE)
	tick(20)
	check(g.paused and task.stopped and player==g.player.position and time==channel.water.clock,"Paused under a boat")
	press(KEY_ESCAPE)
	if g.paused:g._toggle_pause()
	sail(135.)
	check(m.clear_lane>0 and m.grazed==0 and m.bursts>=3,"Shoulder button boosts and dive avoids the collision")
	check(j.stage==2 and not m.lagoon.submerged and g.camera.environment==env,"Surface and checkpoint past both lanes")
	sail(179.)
	var foam:RefCounted=channel.water.foam
	var splashes:=PackedInt32Array([0,0,0,0])
	for item in foam.marks:
		if channel.water.clock-item.start<foam.LIFE:splashes[item.kind]+=1
	print("Foam history ",splashes)
	check(splashes[0]>18 and splashes[1]>0 and splashes[2]+splashes[3]>0,"Strokes and dolphin breaches leave distinct water contacts")
	var last_mark:int=foam.cursor
	var phase:float=m.pod.age
	var stock:Quaternion=m.pod.pod[0].get_bone_pose_rotation(3)
	check(phase>1. and not stock.is_equal_approx(Quaternion.IDENTITY),"Encounter is moving alongside the swimmer")
	press(KEY_ESCAPE)
	tick(12)
	check(foam.cursor==last_mark and foam.live>0,"Paused crossing holds its foam history")
	check(g.paused and m.pod.age==phase and stock==m.pod.pod[0].get_bone_pose_rotation(3),"Pause freezes the dolphin stroke")
	press(KEY_ESCAPE)
	if g.paused:g._toggle_pause()
	sail(217.)
	check(supply(false),"Both stacks stay clear during the dolphin crossing")
	var dialogue:=preload("res://scripts/job_lines.gd").TAKES
	for tag:String in ["bottle","bottle2"]:
		var clip:=load("res://assets/odd_jobs/"+tag+".ogg") as AudioStream
		check(dialogue[tag][0]=="DOT" and clip and clip.get_length()>1. and clip.get_length()<4.42,"Dot's radio take fits the dolphin pause "+tag)
	check(m.pod.age>4.4 and m.pod.answered,"The dolphin punchline follows the setup")
	sail(309.)
	check(m.count>=5 and m.ready,"Reached the ladder by swimming")
	press(JOY_BUTTON_Y,true)
	tick(126)
	check(j.stage==3 and g.city.night and j.grid.active and not j.ascending,"The player made it up to the generator")
	check(g.city.window_spill.supply==j.grid.energy and g.city.window_spill.supply.w==0.,"The same outage cuts power to shop windows and their pools of light")
	var motor:float=g.city.boulevard.motor_angle
	g.city.update_storm(.031)
	check(is_equal_approx(g.city.boulevard.motor_angle,motor) and is_equal_approx(g.city.boulevard.districts.finish.get_shader_parameter("motor"),motor),"Both wall fans and rooftop impellers stop on loss of power")
	check(posters(true),"Printed type goes dark with the lamps")
	wait_for_note(false)
	press(KEY_F)
	check(j.panel.faults==1 and j.panel.hit==0 and j.outage<.0,"Off beat note does not give free power")
	for sector in 3:
		for note in sector+1:
			wait_for_note()
			if note%2:press(KEY_F)
			else:press(JOY_BUTTON_B,true)
		tick(41)
		check(j.outage>.0 and j.grid.circuit==sector and j.grid.energy[sector+1]>.0,"Circuit %d restores the correct lighting"%sector)
		check(supply(false),"Partial supply on circuit %d keeps the towers off"%sector)
		if sector==0:
			var saved:=Story.new()
			saved.read()
			check(saved.step_for("watt")==4,"Next breaker checkpoint reached disk")
	tick(63)
	check(task.finished and task.won and g.wallet.balance==money+1200 and c.logbook.best.has("watt"),"First payment and full-run time")
	check(j.grid.energy==Vector4.ONE and c.logbook.messages.has("watt"),"Whole grid and phone follow-up")
	check(supply(true) and tower_steam.is_visible_in_tree(),"Full power restores steam before leaving the mission")
	check(posters(false),"All roadside type is lit when power returns")
	check(g.bumper_stickers.WATT_STICKER in g.bumper_stickers.unlocked(g),"Wind power decal earned")
	tick(24)
	press(KEY_ENTER)
	restored(gate,night,fov,env)
	g.stores.wardrobe.cast_lead(2)
	c.join("watt")
	sail(99.,false)
	check(m.grazed!=0,"Colliding costs time, not the whole crossing")
	c.hold()
	restored(gate,night,fov,env)
	c.join("watt")
	check(foam.cursor==0 and foam.live==0,"Resuming clears the old swim path")
	check(j.stage==1 and not task.full_run,"Resume by the second shipping lane")
	sail(129.,false,false,false)
	task.retry()
	check(j.stage==2 and channel.along(m.pos)>channel.crossing.y,"Retry from open water")
	check(supply(false),"Retry keeps the plant offline")
	sail(309.,false,false,false)
	press(KEY_E)
	tick(126)
	wait_for_note()
	press(KEY_F)
	tick(24)
	c.hold()
	restored(gate,night,fov,env)
	c.join("watt")
	check(j.stage==4 and j.grid.energy==Vector4(1.,1.,.0,.0),"Resume after deli with remaining circuits dark")
	check(supply(false),"No fumes when resuming a partial repair")
	c.hold()
	if issues==0:print("PASS critical_ass")
	g.sound.suspend()
	g.queue_free()
	await create_timer(.5).timeout
	quit(1 if issues else 0)
