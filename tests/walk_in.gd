extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var s:RefCounted
var failed:=0
func _initialize()->void:call_deferred("run")

func expect(pass_it:bool,label:String)->void:
	if pass_it:print("OK ",label)
	else:
		failed+=1
		push_error("FAIL "+label)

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
	s=g.stores
	var spots:={}
	for shop:Dictionary in g.city.shops_open:
		if not spots.has(shop.kind):spots[shop.kind]=shop
	expect(g.city.island.doors.size()==1 and spots.has_all(["deli","laundry","coffee","tower"]),"One physical deli plus a laundry, café and office lobby")
	var deli_door:MeshInstance3D=spots.deli.door
	expect(deli_door.mesh!=null and deli_door.mesh==spots.bell.door.mesh and deli_door.mesh.get_aabb().size.x>1.5,"Island door is stocked even when its block loads first")
	var sign=g.city.shopfronts.dill
	var step:Vector3=spots.deli.step
	var outward:Vector3=spots.deli.normal
	sign.call_out(step+outward*27.,false)
	expect(sign.elapsed<0.,"Dill ignores the next block")
	sign.call_out(step+outward*4.,false)
	sign.tick(.18)
	expect(sign.number.text=="42" and sign.response_pending,"Number board waits for the end of the toot")
	sign.tick(.4)
	expect(sign.counter.text=="NOW BLAMING" and sign.number.text=="YOU","Blame replaces the ticket number")
	sign.tick(1.)
	sign.call_out(step,true)
	sign.tick(.63)
	expect(sign.number.text=="HORN","Horn has its own response")
	sign.tick(5.)
	expect(sign.number.text=="42" and sign.elapsed<0.,"Deli resets even on a long frame")
	_aprons()
	await _workday(spots.laundry)
	var door:Dictionary=spots.bell
	var preview:=g.city.counter_windows
	var furniture:=g.city.shopfronts
	var street_eye:Vector3=door.step+Vector3(1.9,1.32,3.1)
	preview.update(g.city,street_eye)
	for i in 24:
		if preview.room.visible:break
		await process_frame
		preview.update(g.city,street_eye)
	var worker:Node3D=s.crew.clerk
	var posted:AnimationPlayer=worker.get_meta("animation")
	var stocked:=preview.walls.mesh
	expect(worker.is_visible_in_tree() and posted.active and worker.get_parent()==preview.room,"The window shows an active counter clerk")
	var occupied:=0
	for member:Node3D in s.team.values():
		if member.get_meta("animation").active:occupied+=1
	expect(s.team.size()==17 and occupied==1,"Only the visible clerk animates in the shared cast")
	expect(preview.room.visible and preview.address==door.step and not s.room.visible and s.operating.is_empty(),"Moving past the window shows a furnished Taco Hut without opening it")
	expect(stocked!=null and stocked.resource_path==furniture.cache_path(door.step) and stocked.get_meta("door")==door.step,"Street windows load this branch's baked layout")
	preview.update(g.city,street_eye+Vector3.UP*25.)
	expect(not preview.room.visible and preview.stocks.is_empty(),"Distant views restore the inexpensive window displays")
	expect(not posted.active,"Distant interiors stop the clerk's animation")
	preview.update(g.city,street_eye)
	var before:=worker.global_transform
	g.player.position=door.step-Vector3.BACK*.58
	s.walking=Vector2.RIGHT
	s.outside(.6)
	s.walk_in()
	preview.update(g.city,street_eye)
	expect(s.room.visible and not preview.room.visible and s.walls.mesh==stocked and s.active_window==preview.occupied,"Doorway takes over the same mesh without overlapping windows")
	expect(s.clerk==worker and worker.get_parent()==s.room and posted.active and worker.global_transform.is_equal_approx(before),
		"The counter and pavement use the same employee in the same pose at the threshold")
	expect(not s.inside,"Walking past a door does not pull you inside")
	expect(preview.insert.visible and preview.insert.get_parent()==door.door and preview.insert.global_transform==door.door.global_transform,"Clear glass follows the moving hinge during the crossing shot")
	s.walking=Vector2.UP
	g.heat=1.
	s.outside(.2)
	s.walk_in()
	expect(not s.inside,"No slipping through a door in a chase")
	g.heat=0.
	g.player.position=door.step+Vector3.BACK*.81
	g.view_yaw=.0
	g.reset_jump()
	g.keys=[KEY_W]
	for n in 90:
		g._process(1./60.)
		if s.inside:break
	expect(s.inside and s.active==door and not s.counter.visible,"Walking into a store triggers entry without an action key")
	if s.inside:
		for n in 140:
			if not s.passage.active:break
			g._process(1./60.)
		expect(not s.passage.active,"Street to shop crossing")
		for n in 80:g._process(1./60.)
		expect(s.on_floor.z<1.66,"Walk up to counter after entry")
		g.keys=[KEY_S]
		for n in 110:
			g._process(1./60.)
			if not s.inside:break
		g.keys=[]
		expect(not s.inside and g.game_interface.gameplay.visible and g.player.position.distance_to(door.step)<.3,"Walk out into the same street")
		g._process(.016)
	var visited:=[]
	for key:String in spots:
		var store:Dictionary=spots[key]
		var out:Vector3=store.get("normal",Vector3.BACK)
		g.player.position=store.step-out*.55
		s.walking=Vector2.ZERO
		s.outside(.6)
		s.walking=-Vector2(out.x,out.z)
		s.outside(.6)
		s.walk_in()
		if s.inside:
			visited.append(key)
			expect(s.clerk.has_meta("apron")==(store.style in s.crew.SHIRTS),"Uniform for "+key)
			if key=="deli":_deli_returns(store)
			s._look(Vector2(1.15,.4))
			s.tick(.12)
			var eye:Vector3=s.room.to_local(g.camera.global_position)
			expect(eye.z<4.2 and absf(eye.x)<2.9 and eye.y>.5 and eye.y<2.27,"Interior camera for "+key)
			s.leave()
			s.outside(.6)
			s.walk_in()
			expect(not s.inside,"Exit latch for "+key)
			if s.inside:s.leave()
		else:print("No entry ",key)
	expect(visited.size()==spots.size(),"On foot entry for "+str(visited))
	# Exercise the actual input path on a graded street. The indoor
	# camera must never look out through the preview portal.
	var checked:=false
	for front:Dictionary in s.registry.fronts:
		if front.zone!="office" or front.edge.y<2.:continue
		var landing:Vector3=front.step
		g.player.position=landing
		g.terrain.poses.erase(g.player)
		g.terrain.place(g.player)
		landing=g.player.position
		s.walking=Vector2.ZERO
		s.outside(1.)
		g.camera.position=landing+front.normal*4.+Vector3.UP*1.87
		g.camera.look_at(landing+Vector3.UP)
		var mask:int=g.camera.cull_mask
		var prior:Transform3D=g.camera.transform
		expect(s.enter(true) and s.inside,"Enter hillside office")
		if not s.inside:break
		s.turn=PI
		s.tick(.1)
		expect(g.camera.cull_mask==s.visit.HALL and s.visit.leaf.visible and absf(g.camera.position.y-landing.y)<3.5,"Door closed inside at street elevation")
		var button:=InputEventJoypadButton.new()
		button.button_index=JOY_BUTTON_B
		button.pressed=true
		g._input(button)
		expect(not s.inside and g.camera.cull_mask==mask and g.camera.transform.is_equal_approx(prior),"B restores the street camera immediately")
		for n in 4:g._process(.016)
		expect(not s.inside and g.player.position.distance_to(landing)<.12 and g.camera.position.distance_to(landing)<15.,"Grounded after terrain and camera updates")
		checked=true
		break
	expect(checked,"Tested a hillside return")
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.2).timeout
	if not failed:print("PASS walk_in")
	quit(failed)

func _aprons()->void:
	var dressed:=0
	var fits:=true
	for member:Node3D in s.team.values():
		if not member.has_meta("apron"):continue
		dressed+=1
		var shirt:MeshInstance3D=member.get_meta("portrait").outfit
		var apron:MeshInstance3D=member.get_meta("apron")
		var shape:Vector3i=shirt.get_meta("cut")
		var key:="Form%d"%(shape.x+2+shape.y*5)
		fits=fits and shape.z==5 and apron.mesh==s.crew.LINEN.get_meta(key)
		fits=fits and apron.skin==shirt.skin and apron.get_node(apron.skeleton)==shirt.get_node(shirt.skeleton)
		var a:=apron.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var warp:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM0]
		for i in range(0,points.size(),7):
			var p:=Vector3(warp[4*i],warp[4*i+1],warp[4*i+2])
			if p.distance_to(points[i]*22.)>.00001:fits=false
	expect(dressed==12 and fits,"Every cook has a skinned apron and stable stitching coordinates for the correct body")

func _workday(shop:Dictionary)->void:
	var preview:=g.city.counter_windows
	var street_eye:Vector3=shop.step+Vector3(1.9,1.32,3.1)
	for i in 48:
		preview.update(g.city,street_eye)
		if preview.room.visible:break
		await process_frame
	var crew=s.crew
	var day:float=g.city.clock_minutes
	var time:float=g.game_time
	var supply:Vector4=g.city.window_spill.supply
	g.city.clock_minutes=781.
	crew.phase=.0
	crew._stage(.0,true)
	var drum:MeshInstance3D=crew.tumble.get_child(0)
	var closed:=drum.basis
	var lo:=INF
	var hi:=-INF
	var prior:float=crew.clerk.position.x
	var continuous:=true
	for i in 240:
		g.game_time+=.061
		preview.update(g.city,street_eye)
		var x:float=crew.clerk.position.x
		lo=minf(lo,x)
		hi=maxf(hi,x)
		if absf(x-prior)>.091:continuous=false
		prior=x
	expect(continuous and lo< -1.21 and hi>.99,"Clerk walks to both stations without a jump at the shift loop")
	expect(crew.tumble.get_child_count()==12 and drum.is_visible_in_tree() and not drum.basis.is_equal_approx(closed),"Twelve laundry drums run behind the glass by day")
	var warm:=drum.basis
	g.city.clock_minutes=90.
	g.game_time+=.08
	preview.update(g.city,street_eye)
	g.city.clock_minutes=781.
	g.city.window_spill.supply=Vector4(1.,1.,1.,.0)
	g.game_time+=.08
	preview.update(g.city,street_eye)
	expect(warm.is_equal_approx(drum.basis),"The drums stop overnight and on loss of power")
	expect(preview.voltage==.0 and preview.lamps[0].light_energy==.0 and preview.signs.till.modulate.r<.2,
		"The deli breaker leaves the laundry lights and till dark")
	g.city.window_spill.supply=Vector4.ONE
	preview.update(g.city,street_eye)
	expect(preview.voltage==1. and preview.lamps[0].light_energy>.6 and preview.signs.till.modulate.r>.2,
		"District power restores the same room and till")
	g.city.window_spill.supply=supply
	g.city.clock_minutes=day
	g.game_time=time
	preview.update(g.city,street_eye+Vector3.UP*31.)

func _deli_returns(stand:Dictionary)->void:
	var rewards=s.rewards
	var logbook=g.campaign.logbook
	var prior:Dictionary=logbook.done.duplicate()
	logbook.done.clear()
	s._stock(stand)
	expect(not rewards.ready(),"Unfinished jobs leave the tip jar missing")
	s.passage.finish()
	s.menu()
	var jobs:=[]
	for row in s.catalog:
		if row[0]=="job":jobs.append(row[1])
	expect(jobs.has("watt") and jobs.has("heist") and jobs.has("pickle"),"Deli offers both new jobs along with its regular shift")
	s.back()
	for order in [["watt","heist"],["heist","watt"]]:
		logbook.done.clear()
		for id in order:
			logbook.done[id]=1
			s._stock(stand)
			var left:bool=rewards.power and rewards.power.visible
			var right:bool=rewards.safe and rewards.safe.visible
			expect(left==logbook.done.has("watt") and right==logbook.done.has("heist"),"Counter stock reflects "+str(logbook.done))
			var event:=InputEventKey.new()
			event.pressed=true
			event.keycode=KEY_F
			s.handle(event)
			s.tick(.99)
			expect(rewards.close_up and not g.player.visible and "Walk to counter" in s.footer.text,"Stationary F frames the earned reward and keeps approach prompt")
			expect(rewards.elapsed>.0 and (not right or rewards.bird.shuttle.position.z>.34),"Jar guard answers the fart button")
			s.tick(1.08)
			expect(not left or rewards.toast.position.y>.65,"Wind power pops the bread")
			expect(not left or rewards.second.position.x-rewards.toast.position.x>.15,"Slices separate on independent springs")
			g.keys=[KEY_W]
			s.tick(.017)
			g.keys=[]
			expect(not rewards.close_up and g.player.visible,"Walking immediately returns camera control")
			s.tick(1.56)
			expect(rewards.elapsed<.0 and (not left or rewards.toast.position.y<.229),"Counter resets")
	logbook.done=prior
	s._stock(stand)
	expect(not rewards.ready(),"No reward survives a change of campaign")
