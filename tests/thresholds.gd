extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var s:RefCounted
var failures:=0
var frames:=0
var kinds:={}
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->void:
	if ok:return
	failures+=1
	if failures<18:push_error(label)

func staff(shop:Dictionary)->void:
	var current:Node3D
	if shop.kind=="visit":current=s.visit.visitor
	elif shop.kind!="home":current=s.clerk
	for worker:Node3D in s.team.values()+s.visit.hosts.values():
		var player:AnimationPlayer=worker.get_meta("animation")
		check(player.active==(worker==current) and worker.is_visible_in_tree()==player.active,
			"Only the current shopkeeper should animate in "+shop.title)

func preview(film:Node,open:bool)->void:
	if not film.street:
		check(not open,"Missing street view through the doorway")
		return
	var mode:=SubViewport.UPDATE_ALWAYS if open else SubViewport.UPDATE_DISABLED
	check(film.plate.visible==open and film.street.render_target_update_mode==mode,
		"Render the second street view only while the door is open")

func latch(shop:Dictionary)->void:
	var host:AnimationPlayer=s.visit.visitor.get_meta("animation")
	var windows:Node=s.windows
	s.walking=Vector2.ZERO
	s.outside(.03)
	check(not host.active and not windows.glass.visible and windows.view.render_target_update_mode==SubViewport.UPDATE_DISABLED,
		"A shut door should pause the interior preview and host at "+shop.title)
	s.walking=-Vector2(shop.normal.x,shop.normal.z)
	s.outside(.07)
	check(host.active and windows.glass.visible and windows.view.render_target_update_mode==SubViewport.UPDATE_ALWAYS,
		"Turning back into the store should restore its view at "+shop.title)
	s.walking=Vector2.ZERO

func motion(entering:bool,shop:Dictionary)->void:
	var film:Node=s.passage
	var sections:={}
	var door_max:=.0
	var distance:=.0
	var last:=Vector3.INF
	check(film.active and film.entering==entering,"Missing sequence "+shop.title)
	for i in 62:
		if not film.active:break
		g._process(.052)
		if not film.active:break
		preview(film,film.visitor and film.interior)
		if film.visitor:
			var inner:MeshInstance3D=s.visit.leaf
			var door:MeshInstance3D=shop.door
			var expected:=Basis(Vector3.UP,film.swing) if film.interior else door.basis
			check(inner.visible and inner.mesh==door.mesh and inner.basis.is_equal_approx(expected),
				"Both sides must turn on the same hinge at "+shop.title)
			if not film.interior:
				# Project the same point on each side to the preview plane. A
				# disagreement makes the handle jump at the room boundary.
				var outer_at:Vector3=s.windows.threshold.affine_inverse()*door.global_position
				var inner_at:=inner.position-Vector3(0,1.134,3.964)
				check(outer_at.distance_to(inner_at)<.001,"Preview alignment "+shop.title)
		staff(shop)
		var at:Vector3=film.actor.rig.global_position
		check(at.is_finite() and film.actor.rig.guided and g.player.visible,"Actor missing "+shop.title)
		check(g.camera.global_position.distance_to(at)<20. and g.camera.transform.is_finite(),"Camera detached "+shop.title)
		if last.is_finite():distance+=last.distance_to(at)
		last=at
		sections[film.interior]=true
		door_max=maxf(door_max,film.swing)
		frames+=1
	check(distance>.596 and door_max>1.32 and sections.size()==2,"Short crossing "+shop.title)
	preview(film,false)
	check(not film.active and not g.player.get_meta("cartoon_hero").guided and not film.dim.visible,"Pose release "+shop.title)
	check(s.inside==entering and s.overlay.visible==entering and g.game_interface.gameplay.visible!=entering,"HUD "+shop.title)

# Supply empty viewports to exercise their lifecycles without a GPU.
func screen(parent:Node)->Array:
	var view:=SubViewport.new()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	parent.add_child(view)
	var lens:=Camera3D.new()
	view.add_child(lens)
	var plate:=MeshInstance3D.new()
	plate.hide()
	g.add_child(plate)
	return [view,lens,plate]

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.stores.wardrobe.cast_lead(1)
	g.campaign.live=true
	g.campaign.logbook.start()
	s=g.stores
	if DisplayServer.get_name()=="headless":
		var outside:=screen(s.passage)
		s.passage.street=outside[0]
		s.passage.lens=outside[1]
		s.passage.plate=outside[2]
		var inside:=screen(s.windows)
		s.windows.view=inside[0]
		s.windows.lens=inside[1]
		s.windows.glass=inside[2]
	var skipped_exit:=false
	for f:Dictionary in s.registry.doors:
		var kind:String=f.kind+f.get("zone","")+str(f.normal if f.has("normal") else Vector3.BACK)
		if kinds.has(kind):continue
		kinds[kind]=true
		g.terrain.poses.erase(g.player)
		g.player.position=f.step
		g.terrain.place(g.player)
		var facing:Vector3=f.get("normal",Vector3.BACK)
		g.camera.position=g.player.position+Vector3.UP*2.+facing*4.
		g.camera.look_at(g.player.position+Vector3.UP)
		s.walking=Vector2.ZERO
		s.outside(.51)
		staff(f)
		var view:=g.camera.transform
		var mask:=g.camera.cull_mask
		if not s.enter(true):
			check(false,"Cannot enter "+f.title)
			continue
		motion(true,f)
		staff(f)
		s.leave()
		motion(false,f)
		check(g.player.visible and g.camera.transform.is_equal_approx(view) and g.camera.cull_mask==mask,"Failed return "+f.title)
		check(s.visit.layers_before.is_empty() and f.door.rotation.y<.001 and not s.passage.active,"Layers or door "+f.title)
		if f.kind=="visit":latch(f)
		if f.kind=="visit" and not skipped_exit:
			check(s.enter(true),"Repeat entry for skipped exit")
			motion(true,f)
			s.leave()
			s.passage.finish()
			preview(s.passage,false)
			skipped_exit=true
	g.player.position=Vector3.ZERO
	s.outside(.51)
	for worker:Node3D in s.team.values()+s.visit.hosts.values():
		check(not worker.get_meta("animation").active,"Shopkeeper still animating after door closed")
	print("Entries by trade and direction ",kinds.size()," frames ",frames," errors ",failures)
	check(kinds.size()>=19,"Missing addresses")
	check(skipped_exit,"Missing skipped exit")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.38).timeout
	if not failures:print("PASS thresholds")
	quit(mini(1,failures))
