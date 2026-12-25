extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,line:String)->void:
	if ok:print("OK ",line)
	else:
		failures+=1
		push_error("FAIL "+line)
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

func vendor_range(stand:Dictionary)->void:
	var old:=g.camera.transform
	var origin:=g.player.position
	var dogs:=g.carts
	var at:Vector3=stand.at
	g.player.position=at+Vector3.RIGHT*86.
	g.camera.position=at+Vector3.RIGHT*72.
	dogs.update(g,.03)
	g.art.street_cast._process(.03)
	var clerk:Node3D=stand.person
	check(clerk!=null,"The vendor is assigned before coming into view")
	if clerk:
		var view:MeshInstance3D=clerk.get_meta("street_view")
		var motion:AnimationPlayer=clerk.get_meta("animation")
		check(not motion.active and view.visibility_range_end<dogs.CLERK_ASSIGN and
			ObjectValues.read(view, "fade_advance")==101.-view.visibility_range_end,
			"The vendor fades before the six-clerk pool can retire them")
		g.player.position=at+Vector3.RIGHT*59.
		g.camera.position=at+Vector3.RIGHT*41.
		dogs.update(g,.03)
		g.art.street_cast._process(.03)
		check(stand.person==clerk and motion.active,"The same vendor animates as the camera approaches")
		g.camera.position=at+Vector3.RIGHT*79.
		dogs.update(g,.03)
		check(stand.person==null and not motion.active,"Hidden cart staff stop animating")
	g.camera.transform=old
	g.player.position=origin

func kitchens(spots:Array)->void:
	var bodies:={}
	var finishes:={}
	var plates:={}
	var fits:=true
	var budget:=true
	var marked:=true
	for place:Dictionary in spots:
		var cart:MeshInstance3D=place.cart
		var meal:MeshInstance3D=cart.get_node("Special")
		bodies[cart.mesh]=true
		finishes[cart.material_override]=true
		plates[meal.mesh]=true
		var bounds:=meal.mesh.get_aabb()
		fits=fits and is_equal_approx(bounds.position.y,1.1115) and bounds.end.y<1.54
		fits=fits and bounds.position.x>-.54 and bounds.end.x<.26 and meal.transform==Transform3D.IDENTITY
		marked=marked and meal.mesh.resource_name==place.item and cart.material_override==meal.material_override
		marked=marked and cart.get_child(0).text==place.title and cart.get_child(1).text==place.item.to_upper()
		for prop:MeshInstance3D in [cart,meal]:
			var near:int=prop.mesh.surface_get_array_index_len(0)
			var far:int=prop.mesh.get_meta("street_indices")
			budget=budget and prop.mesh.get_surface_count()==1 and far>0 and far*6<near
		budget=budget and meal.visibility_range_end<cart.visibility_range_end
	check(fits and marked and plates.size()==25,"Each specialty rests on its matching counter under the correct sign")
	check(bodies.size()==1 and finishes.size()==5 and budget,"Five finishes share a single cart body with simplified street meshes")

func workwear(dogs:RefCounted,stand:Dictionary)->void:
	# Exercise each pool slot, including those not needed on this route.
	for actor:Node3D in dogs.staff:actor.show()
	while dogs.staff.size()<6:
		var clerk:Node3D=dogs._clerk(g)
		clerk.show()
	var fitted:=true
	var reachable:=true
	var patterns:={}
	for actor:Node3D in dogs.staff:
		var service:Node=actor.get_meta("service")
		var shirt:MeshInstance3D=actor.get_meta("portrait").outfit
		var bib:MeshInstance3D=shirt.get_parent().get_node("Apron")
		var cut:Vector3i=shirt.get_meta("cut")
		fitted=fitted and bib.skin==shirt.skin and bib.skeleton==shirt.skeleton
		fitted=fitted and Vector2i(cut.x,cut.y)==bib.mesh.get_meta("fit") and cut.z==preload("res://scripts/citizen_tailor.gd").Cut.TEE
		fitted=fitted and bib.visibility_parent==shirt.visibility_parent
		patterns[bib.mesh]=true
		actor.position=stand.cart.position-stand.out*.831+stand.out.cross(Vector3.UP)*.18
		actor.position.y=.0
		actor.rotation.y=atan2(-stand.out.x,-stand.out.z)
		g.art.animate(actor,0.)
		actor.get_meta("animation").advance(.0)
		service.leave()
		service.work(stand.cart,true,.03)
		service.age=1.
		service.work(stand.cart,true,.25)
		service._process_modification_with_delta(.0)
		var prep:Vector3=service.hand_at
		service.reply("Coming right up!",1.5,true)
		service.work(stand.cart,true,.46)
		service._process_modification_with_delta(.0)
		var give:Vector3=service.hand_at
		print("Reach ",bib.mesh.resource_name," ",prep," -> ",give)
		reachable=reachable and prep.is_finite() and give.is_finite() and prep.y>1.255 and give.y>1.46 and service.package.visible
		reachable=reachable and give.z>-.52 and give.z<-.18 and give.x<.05 and give.x>-.53
		var packed:Vector3=stand.cart.to_local(service.package.global_position)
		reachable=reachable and packed.y>1.353 and packed.y<give.y and packed.z>give.z
		# Check both crossings of the steel lip, not just the held pose.
		var contact:=false
		service.reply("Coming right up!",1.5,true)
		for k in 75:
			service.work(stand.cart,true,1./60.)
			service._process_modification_with_delta(.0)
			if not service.package.visible:continue
			var center:Vector3=stand.cart.to_local(service.package.global_position)
			# Include the checked paper box half-height and turned corners.
			if center.z>-.516 and center.y<1.172:contact=true
			if center.z>-.315 and center.y<1.294:contact=true
		if contact:print("Carton crossed a counter at ",bib.mesh.resource_name)
		reachable=reachable and not contact
		service.work(stand.cart,false,.1)
		reachable=reachable and not service.active and not service.package.visible
		service.leave()
		reachable=reachable and service.counter==null and not service.face.listener.active
	check(fitted and patterns.size()==6,"Six fitted aprons share the resident skin and LOD parent")
	check(reachable,"Use a clear wrist path over the counter and release the rig and speech when off duty")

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
	g.campaign.resume_streets()
	var dogs:=g.carts
	var spots:Array=dogs.places
	kitchens(spots)
	var vendors:={}
	var meals:={}
	for cart:Dictionary in spots:
		vendors[cart.title]=true
		meals[cart.item]=true
	check(vendors.size()==spots.size() and meals.size()==spots.size(),"Every cart has its own name and specialty")
	var clear:=true
	for spot:Dictionary in spots:
		var vendor:Vector3=spot.at-spot.out*.831+spot.out.cross(Vector3.UP)*.18
		var free:bool=g.city.clear_at(spot.step,.418) and g.city.clear_at(vendor,.294) and not g.city.clear_at(spot.at,.24)
		free=free and g.city.island.Avenues.distance_to_road(Vector2(spot.at.x,spot.at.z))>=6.6
		if not free:print("Blocked corner ",spot.step,"   ",vendor)
		clear=clear and free
	check(clear and spots.size()==dogs.CORNERS.size(),"Stand and customer clearances at "+str(spots.size())+" corners")
	if not spots.size():
		quit(1)
		return
	var stand:Dictionary=spots[0]
	vendor_range(stand)
	g.player.position=stand.step
	g.player.rotation.y=stand.cart.rotation.y
	g._center_view()
	for i in 3:g._process(.031)
	check(dogs.counter==stand and stand.person and stand.person.visible and dogs.prompt(false).contains("[Q]"),"Staffed stand and refill prompt")
	g.gas=13.
	press(KEY_Q)
	check(g.gas==13. and g.wallet.balance==0,"No free meal")
	var service:Node=stand.person.get_meta("service")
	check(service.served==.0 and service.face.listener.active,"A declined purchase gets a reply without a serving gesture")
	g.wallet.award("Tip",20)
	for i in 18:g._process(.033)
	press(JOY_BUTTON_X,true)
	check(g.gas==73. and g.wallet.balance==16,"Pad buys 60 gas for $4")
	check(service.served>1. and service.face.listener.active,"A successful purchase starts the gesture and lip animation")
	press(JOY_BUTTON_X,true)
	check(g.wallet.balance==16,"No double charge on repeated input")
	for i in 18:g._process(.033)
	press(KEY_Q)
	check(g.gas==100. and g.wallet.balance==12,"Keyboard caps gas at full")
	for i in 18:g._process(.033)
	press(KEY_Q)
	check(g.wallet.balance==12,"No charge for a full tank")
	press(KEY_M)
	var atlas:Control=g.destination_map.atlas
	var count:int=atlas.pages[1].size()
	press(KEY_ESCAPE)
	var vehicle:Node3D=g.cars[0]
	var objects:RefCounted=g.city.street_objects
	var multiplier:float=objects.strike(g,vehicle,stand.body,stand.out*16.,false)
	for i in 3:g._process(.03)
	check(multiplier>.81 and stand.body.displaced and g.city.clear_at(stand.at,.24),"A fast car knocks the cart aside")
	check(dogs.counter.is_empty(),"Displaced carts stop serving")
	check(not service.active and service.counter==null,"A fleeing clerk releases the counter pose")
	var meal:MeshInstance3D=stand.cart.get_node("Special")
	check(meal.global_transform==stand.cart.global_transform and meal.global_position!=stand.at,"Worktop follows its cart through an impact")
	press(KEY_M)
	check(atlas.pages[1].size()==count-1,"Out-of-service cart leaves the map")
	press(KEY_ESCAPE)
	var grounded:=true
	for place:Dictionary in spots:
		g.player.position=place.step
		dogs.update(g,.03)
		dogs.update(g,.03)
		if place.body.displaced:continue
		grounded=grounded and place.person!=null and absf(place.person.get_meta("actor_model").global_position.y-place.cart.global_position.y)<.035
	check(grounded,"The clerk and counter share one pavement height")
	check(dogs.staff.size()<=6,"A bounded pool of clerks covers the island")
	for i in 64:objects.advance(g,.099)
	check(stand.body.displaced,"No rebuilding in sight")
	g.camera.position=stand.at+Vector3.BACK*140.
	g.camera.look_at(stand.at)
	for walker:Node3D in g.people:
		if walker.position.distance_to(stand.at)<2.:walker.position+=Vector3.RIGHT*8.
	for i in 80:objects.advance(g,.099)
	check(stand.body.displaced,"The empty cart spot is still visible after the reset delay")
	g.camera.rotate_y(PI)
	objects.advance(g,.099)
	check(not stand.body.displaced and not g.city.clear_at(stand.at,.24),"Cart returns after the street clears")
	workwear(dogs,stand)
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(.24).timeout
	if not failures:print("PASS quick_bites")
	quit(failures)
