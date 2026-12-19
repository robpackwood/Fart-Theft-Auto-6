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
	var door:Dictionary=spots.bell
	g.player.position=door.step-Vector3.BACK*.58
	s.walking=Vector2.RIGHT
	s.outside(.6)
	s.walk_in()
	expect(not s.inside,"Walking past a door does not pull you inside")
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
