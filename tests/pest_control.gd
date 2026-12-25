extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Story:=preload("res://scripts/story_log.gd")
const Bugs:=preload("res://scripts/pest_swarm.gd")
var g:Driver
var task:Node
var job:Node3D
var failures:=0
var capture:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,msg:String)->void:
	if ok:print("OK ",msg)
	else:
		failures+=1
		push_error("FAIL "+msg)

func press(code:int,pad:=false)->void:
	for state in [true,false]:
		var event:InputEvent
		if pad:
			event=InputEventJoypadButton.new()
			event.button_index=code
		else:
			event=InputEventKey.new()
			event.keycode=code
		event.pressed=state
		root.push_input(event,true)

func tick(n:int)->void:
	for i in n:g._process(.05)

func snap(label:String)->void:
	if not capture:return
	for i in 5:await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("user://"+label+".png")==OK,"Captured "+label)

func from_disk()->Story:
	var book:=Story.new()
	book.read()
	return book

# Complete the route with the same movement, cooldown, doorways, camera
# and F / shoulder button events used during play.
func walk(axis:int,target:float)->void:
	var sign_:float=signf(target-job.pos[axis])
	if absf(target-job.pos[axis])<.085:return
	g.keys=[KEY_D if sign_>0 else KEY_A] if axis==0 else [KEY_S if sign_>0 else KEY_W]
	for frame in 90:
		if (target-job.pos[axis])*sign_<.14:break
		tick(1)
	g.keys=[]
	tick(3)
	check(absf(job.pos[axis]-target)<.245,"Walk to "+str(target)+" at "+str(job.pos))

func full()->void:
	for i in 70:
		if job.gas>=.999 and job.swarm.queen.next==job.swarm.queen.path.size():break
		tick(1)

func blast(stage:int,pad:=false)->void:
	full()
	press(JOY_BUTTON_RIGHT_SHOULDER,true) if pad else press(KEY_F)
	tick(25)
	check(job.stage==stage and from_disk().step_for("pest")==stage,"Checkpoint "+str(stage)+" reached and saved")

func lanes()->void:
	for j in 3:
		var bugs:=Bugs.new()
		bugs.reset(7^(1<<j),2)
		bugs.fumigate(Bugs.FOOD[j],2.49,j+1)
		var total:=0
		var close:=0
		var worst:=0
		var last:=.0
		var on_path:=true
		for step in 480:
			bugs.tick(1./60.)
			var count:=0
			for i in bugs.brood.size():
				var a=bugs.brood[i]
				if a.gone:continue
				if a.pos.y>=5.19 and a.pos.y<=10.57 and absf(a.pos.x)>.85:on_path=false
				last=step/60.
				if a.pos.distance_to(Bugs.FOOD[j])<1.56:continue
				total+=1
				for k in i:
					if not bugs.brood[k].gone and a.pos.distance_squared_to(bugs.brood[k].pos)<.263*.263:
						count+=1
						break
			close+=count
			worst=maxi(count,worst)
		print("Evacuation ",j,"  close ",close," / ",total,"  worst ",worst,"  last ",last)
		check(on_path and last<7.99 and total>0 and close<total*.181 and worst<11,
				"Run through the gate without piling up in room "+str(j))
	const House:=preload("res://scripts/pest_house.gd")
	check(absf(House.deck_height(8.7)-.0085)<.001 and absf(House.deck_height(11.)+.3105)<.001,
			"Porch exit drops to the sidewalk")
	var last_height:=House.deck_height(8.91)
	var smooth:=true
	for k in 200:
		var y:=House.deck_height(8.91+.01*k)
		smooth=smooth and y<=last_height+.0001 and last_height-y<.011
		last_height=y
	check(smooth and House.contact(Vector2(0.,5.64))>.041,"Smooth descent over the saddle and treads")

func simulate()->void:
	for rate:int in [30,60,120]:
		var bugs:=Bugs.new()
		bugs.reset(0,0)
		var ok:=true
		var dt:=1./rate
		for i in rate*2:
			bugs.tick(dt)
			for bug in bugs.brood:
				if not bugs.map.free_point(bug.pos):ok=false
		check(not bugs.exposed(Vector2(-2.,.1),Vector2(-3.25,.1),2.5) and not bugs.exposed(Vector2(5.,.1),Vector2(5.,2.3),2.5),"Partitions and sofa block the gas")
		for i in [2,0,1]:
			check(bugs.fumigate(Bugs.FOOD[i],2.49,i+1)==Bugs.PER_ROOM,"Clear room "+str(i)+" in alternate order")
		for bug in bugs.brood:
			if bug.path.size()<4:ok=false
		for i in 8*rate:
			bugs.tick(dt)
			for bug in bugs.brood:
				if bug.pos.y<5.19 and not bugs.map.free_point(bug.pos):ok=false
		check(ok and bugs.brood.all(func(b):return b.gone),"All 63 roaches routed through open doors at %d Hz"%rate)

func run()->void:
	capture="--capture-pest" in OS.get_cmdline_user_args()
	var base:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if not ProjectSettings.globalize_path("user://").simplify_path().begins_with(base+"/") or (not capture and not Driver.isolated_profile()):
		quit(2)
		return
	simulate()
	lanes()
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var story:=g.campaign
	story.live=true
	story.logbook.start()
	task=story.odd_jobs
	var cash:=g.wallet.balance
	var tickets:=g.wallet.packets
	var mask:=g.camera.cull_mask
	var env:=g.camera.environment
	var original_iris:Variant=g.view_lens.get_shader_parameter("aperture")
	var place:Vector3=task.address("pest")
	var doors:Array=g.stores.registry.doors.filter(func(d):return d.title=="2875 Breezy Pines" and d.get("zone","")=="house")
	check(doors.size()==1 and place==doors[0].step,"GPS points at the real cottage")
	press(KEY_TAB)
	story.phone._select_tab(0,"pest")
	await snap("job")
	press(KEY_ENTER)
	press(KEY_ENTER)
	job=task.job
	check(task.active and task.id=="pest" and g.mission==19 and not story.phone.visible,"Phone launches the extermination job")
	if not task.active:
		quit(1)
		return
	tick(4)
	check(job.house.colony.visible_instance_count==63 and job.house.royal.visible_instance_count==0 and job.house.footprints.visible_instance_count==63 and task.hero.guided,"House starts infested with the live lead")
	check(job.house.colony.mesh.resource_name=="Roach" and job.house.royal.mesh.resource_name=="Queen","Instanced insects use the new meshes")
	check(job.house.colony.use_colors and job.house.royal.use_colors,"Both insect batches preserve their Blender vertex paint on OpenGL")
	var leg_pose:Color=job.house.colony.get_instance_custom_data(0)
	await snap("house")
	var old:float=job.time
	press(KEY_TAB)
	tick(7)
	check(task.stopped and job.time==old and story.phone.visible,"Phone pauses all bugs")
	check(leg_pose.is_equal_approx(job.house.colony.get_instance_custom_data(0)),"Phone holds tripod steps and antennae")
	story.close_phone()
	press(KEY_ESCAPE)
	tick(7)
	check(g.paused and job.time==old,"Pause holds swarm and pressure")
	g._toggle_pause()
	press(KEY_F)
	press(KEY_F)
	tick(27)
	check(job.stage==0 and job.bursts==1 and job.hits==0 and job.swarm.left[0]==21,"One missed fart, no repeat during recharge")
	walk(1,2.57)
	walk(0,-5.14)
	full()
	await snap("laundry")
	press(KEY_F)
	tick(8)
	var overhead:=true
	for puff:MeshInstance3D in job.house.motion:
		overhead=overhead and puff.visible and puff.mesh is BoxMesh and puff.layers==job.house.LAYER
		overhead=overhead and puff.material_override.shader==preload("res://scripts/pulse.gdshader")
	check(overhead and job.house.motion.size()==7,"The expanding front carries seven bounded density fields")
	await snap("gas")
	tick(18)
	check(job.stage==1 and from_disk().pest_rooms==1,"Laundry cleared by the expanding gas")
	check(not job.house.treats[0].get_node("Bait").is_visible_in_tree() and job.house.treats[1].get_node("Bait").is_visible_in_tree(),"Only cleared bait disappears")
	walk(0,-3.34)
	walk(1,-2.8)
	walk(0,-4.94)
	blast(2,true)
	walk(0,.06)
	walk(1,3.2)
	walk(0,4.94)
	blast(3)
	check(job.house.royal.visible_instance_count==1 and from_disk().pest_rooms==7,"All three rooms expose the queen")
	walk(0,3.25)
	walk(1,-2.16)
	walk(0,5.41)
	tick(28)
	var crown:Mesh=job.house.royal.mesh
	var codes:PackedVector2Array=crown.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var gems:=0
	var rims:=0
	for code in codes:
		if code.x==7.:gems+=1
		if code.x==6.:rims+=1
	check(gems>100 and rims>600 and crown.get_surface_count()==1,"Faceted stones and rolled brass stay in the same instanced royal mesh")
	await snap("queen")
	blast(4)
	walk(0,.16)
	walk(1,-4.16)
	blast(5,true)
	walk(1,2.56)
	full()
	press(KEY_F)
	tick(8)
	check(job.swarm.queen.fleeing and not task.finished and g.wallet.balance==cash,"Payout waits for the actual escape")
	var porch:=false
	var pavement:=false
	var fits:=true
	for i in 72:
		tick(1)
		var bug=job.swarm.queen
		if job.exit_shot==&"porch" and not porch:
			porch=true
			check(job.house.street_front.visible and job.house.street_front.mesh.resource_name=="BreezyPorch"
					and job.house.door_lamps[0].visible,"Porch reveal carries the front wall and porch sconces")
			await snap("escape")
			var pose:=g.camera.global_transform
			var at:Vector2=bug.pos
			press(KEY_ESCAPE)
			tick(5)
			check(g.paused and g.camera.global_transform==pose and at==bug.pos,"Pause holds the outdoor camera and queen")
			g._toggle_pause()
			g.keys=[KEY_SPACE]
			tick(1)
			check(job.exit_shot==&"" and not job.house.street_front.visible and is_equal_approx(g.camera.fov,39.),
					"Survey returns immediately to the playable cutaway")
			g.keys=[]
			continue
		if job.exit_shot==&"pavement":pavement=true
		if job.exit_shot!=&"":
			var subject:Vector3=job.to_global(Vector3(bug.pos.x,job.house.contact(bug.pos)+.291,bug.pos.y))
			var sight:=g.camera.global_position.direction_to(subject)
			fits=fits and sight.dot(-g.camera.global_basis.z)>.995 and job.house.street_front.visible
	check(porch and pavement and fits,"Cameras follow the live queen across the landing, gate and pavement")
	check(not job.house.street_front.visible and not job.house.door_lamps[1].visible
			and g.view_lens.get_shader_parameter("aperture")==original_iris,"The front wall, lamps and lens release after the getaway")
	check(task.finished and task.won and job.swarm.queen.gone and job.house.colony.visible_instance_count==0 and job.house.footprints.visible_instance_count==0,"Every pest left via the front door")
	check(g.wallet.balance==cash+650 and g.wallet.packets==mini(tickets+1,g.wallet.POCKET_LIMIT) and g.bumper_stickers.PEST_STICKER in g.bumper_stickers.unlocked(g),"Cash, a packet if there is room, and a new sticker earned")
	var saved:=from_disk()
	check(saved.best.has("pest") and saved.messages.has("pest") and saved.pest_rooms==0 and saved.active=="","Clean save with record and follow-up")
	await snap("clear")
	press(KEY_ENTER)
	check(not task.active and not task.hero.guided and g.camera.cull_mask==mask and g.camera.environment==env and g.player.position.distance_to(place)<.55,"Return to the correct door and restore street camera")
	g.stores.wardrobe.cast_lead(2)
	var shops:=g.stores
	tick(4)
	check(shops.enter() and shops.inside and shops.active.title=="2875 Breezy Pines","Walk into the matching house from the street")
	tick(42)
	g.keys=[KEY_W]
	tick(15)
	g.keys=[]
	press(KEY_E)
	check(shops.counter.visible and shops.catalog[0][1]=="pest","The host offers pest control at home")
	press(KEY_ENTER)
	check(task.active and not shops.inside and task.id=="pest","House host launches replay with the other lead")
	if not task.active:
		quit(1)
		return
	walk(1,3.2)
	walk(0,4.94)
	blast(1)
	story.hold()
	check(not task.active and from_disk().pest_rooms==4,"Lounge first survives putting the job on hold")
	story.join("pest")
	task.retry()
	check(not task.full_run and job.stage==1 and job.swarm.left==PackedInt32Array([21,21,0]) and job.house.colony.visible_instance_count==42 and g.wallet.balance==cash+650,"Resume and retry restore exactly the right swarms")
	story.hold()
	if failures==0:print("PASS pest_control")
	g.sound.suspend()
	g.queue_free()
	await create_timer(.5).timeout
	quit(1 if failures else 0)
