extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Pacing:=preload("res://scripts/frame_pacing.gd")
var g:Node3D
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func bursts()->void:
	var fx:Node3D=g.vehicle_effects
	var start:=fx.get_child_count()
	var speaker:Node3D=g.people[0]
	var ui:Control=g.game_interface
	var burst:Control=g.wedding.ui.comic
	g._reaction(speaker,"Oops.")
	var reaction:=speaker.get_node("ReactionCaption")
	for i in 150:
		ui.overheard("BYSTANDER","There it is! %d"%i)
		g.wedding.ui.pop("PFFT %d"%i)
		g._reaction(speaker,"Excuse me %d"%i)
		g._impact_sparks(Vector3.ZERO,Vector3.FORWARD)
	check(ui.speech_cards.size()==2 and ui.local_call.get_child(4).text.ends_with("149"),"Only two reply cards are needed even during a burst")
	ui.overheard("DISPATCH","Unit Two, the suspect is wearing brown trousers. Correction, the suspect is NOW wearing brown trousers.")
	var long_line:Label = ui.local_call.get_child(4)
	check(long_line.get_line_count()>=2 and long_line.size.x<=612. and long_line.size.y>=long_line.get_line_height()*2., "Long dialogue wraps inside a taller card")
	ui.overheard("SPECTATOR","Oh.")
	ui.overheard("UNIT TWO","Copy.")
	check(ui.local_call.get_child(4)==long_line and long_line.get_line_count()==1 and long_line.size.y==39. and long_line.size.x<300.,"Reused card shrinks for a short reply")
	check(g.wedding.ui.comic==burst and g.wedding.ui.word.text.ends_with("149"),"Pop lettering reuses the burst")
	g.clear_reaction(speaker)
	check(speaker.get_node("ReactionCaption")==reaction and not reaction.visible,"Caption retires before an actor can be reused")
	check(fx.sparks.visible_instance_count==fx.MAX_SPARKS,"A pileup has a fixed spark budget")
	fx.advance(.5)
	check(fx.sparks.visible_instance_count==0,"Expired impacts leave the draw list")
	for i in 5000:
		var point:=Vector3(float(i%245),.01,23.)
		fx._mark(point,point+Vector3.RIGHT*.47)
		fx._spray(point,Vector3.BACK,1.,1.)
		fx.advance(.003)
	check(fx.tread.visible_instance_count==100 and fx.mist.visible_instance_count==112,"Maximum spray and skid counts hold under 10,000 emissions")
	check(start==fx.get_child_count(),"Spray and tracks reuse two draw batches")
	fx.advance(.9)
	check(fx.mist.visible_instance_count==0 and fx.tread.visible_instance_count>0,"Mist clears before rubber")
	fx.advance(14.)
	check(fx.tread.visible_instance_count==0,"Expired skid batches leave the renderer")
	var primary:Node3D=g.acquire_cloud()
	for i in 100:
		var vapor:Node3D=g.acquire_cloud()
		vapor.visual_only=true
		vapor.strength=1.4
		vapor.scale=Vector3.ONE*.6
		vapor.lift=1.3
	check(g.clouds.size()==18 and g.clouds.has(primary),"Repeated vents recycle cosmetic gas first")
	g.clear_clouds()
	var clean:Node3D=g.acquire_cloud()
	check(not clean.visual_only and clean.lift==0. and clean.scale==Vector3.ONE and clean.strength==1.,"Borrowed gas clears all release state")
	g.clear_clouds()
	check(g._plume_pool.size()==18,"No smoke instances lost")

func long_rain() -> void:
	var rain := g.wet_footsteps as Node3D
	var wet: RefCounted = rain.prints
	var fx := g.vehicle_effects as Node3D
	var children := rain.get_child_count()
	var tweens := get_processed_tweens().size()
	var max_error := 0.
	var youngest := PackedByteArray()
	youngest.resize(2)
	var old := true
	var ok := true
	for i in 12000:
		var dt := .035 if i%3 else .021
		wet.emit(Transform3D(Basis.IDENTITY,Vector3(i%6,0,i%9)),Vector3(1.,0.,0.))
		fx.droplets.emit(Transform3D.IDENTITY,Vector3(.78,.42,1.))
		if i%197==0:
			fx.marks.emit(Transform3D.IDENTITY)
		fx.advance(dt)
		rain.advance(dt,true)
		var index := posmod(wet.cursor-1,wet.slots.size())
		youngest.encode_half(0,wet.slots[index].r)
		max_error = maxf(max_error,absf(wet.time-youngest.decode_half(0)-dt))
		if i>1000:
			old = old and fx.marks.time-fx.marks.slots[posmod(fx.marks.cursor-5,fx.marks.slots.size())].r >= 13.
		ok = ok and wet.time < 4. and fx.droplets.time < 4. and fx.marks.time < 4.
	check(wet.size()==rain.CAPACITY and rain.get_child_count()==children and tweens==get_processed_tweens().size(), "12,000 wet steps keep one draw batch without allocating tweens")
	print("Rain timing age ",max_error," expired ",old," bounded ",ok)
	check(old and ok and max_error<.0011, "Over six minutes of continuous effects, half-float age error <=1.1 ms and expired tracks never return")
	wet.advance(.21)
	rain.advance(.02,false)
	check(wet.size()==0 and wet.time==0.0,"Dry weather retires every print")
	fx.advance(15.0)
	check(fx.marks.size()==0 and fx.droplets.size()==0,"A long frame releases all effect slots")

func outfits()->void:
	var closet:={}
	var combinations:={}
	var prints:={}
	var colours:={}
	var matched:=true
	var caps:=0
	var silver:=0
	var count:=0
	var Visitor:=preload("res://scripts/street_outfit.gd")
	var Values:=preload("res://scripts/object_values.gd")
	for person:Node3D in g.people+g.island_crowds._resting:
		var id:int=person.get_meta("index")
		if not person.has_meta("street_outfit"):continue
		count+=1
		var style:RefCounted=person.get_meta("street_outfit")
		var other:=Visitor.new(id)
		matched=matched and style.kind==other.kind and style.trousers==other.trousers and style.swatch==other.swatch
		matched=matched and style.fabric==other.fabric and style.transfer==other.transfer
		matched=matched and ((id>=14 and id<64) or (id>=408 and id<444))
		var jacket:ShaderMaterial=person.get_meta("clothing")
		var cut:int=jacket.get_shader_parameter("pattern")
		var face:MeshInstance3D=person.get_meta("portrait")
		var label:String=face.mesh.resource_path
		var group:=int(face.mesh.get_meta("skin").ends_with("_female"))
		if cut<6:closet[Vector2i(group,cut)]=true
		colours[style.swatch]=true
		combinations[[label,cut]]=true
		prints[jacket.get_shader_parameter("transfer_id")]=true
		var capped:bool=person.get_meta("actor_model").get_meta("has_hat")
		matched=matched and capped==face.finish.get_shader_parameter("cap")
		if capped:
			caps+=1
			matched=matched and not face.flowing and face.mesh.get_meta("hair")!="afro01"
		if person.has_meta("street_view"):
			var view:MeshInstance3D=person.get_meta("street_view")
			var hair:Vector4=Values.read(view,"hair")
			matched=matched and (hair.w<-.5)==capped and (hair.w>.5)==face.flowing
			if face.finish.get_shader_parameter("silver")>.35:
				var dye:Color=face.finish.get_shader_parameter("dye")
				if Vector3(hair.x,hair.y,hair.z).distance_to(Vector3(dye.r,dye.g,dye.b))>.04:silver+=1
	print("Everyday clothes ",count," combinations ",combinations.size()," pairs ",closet.size()," colours ",colours.size()," hats ",caps," silver ",silver)
	check(count==86 and matched and caps>5 and silver>0,"Stable dress, hair and headwear across the pedestrian pool")
	check(combinations.size()>=39 and closet.size()==12 and colours.size()>=20 and prints.size()>=11,"All six everyday cuts fit both body families with varied dye and ink")

func stream()->void:
	var traffic:Node=g.island_traffic
	var crowd:Node=g.island_crowds
	var base:int=g.people.size()
	check(crowd._born==crowd.LIMIT and crowd._resting.size()==crowd.LIMIT,"All walker rigs preloaded outside AI lists")
	var borrowed:Node3D=traffic.fleet.back()
	borrowed.set_meta("stolen",true)
	g.current_car=borrowed
	g.player.hide()
	var t:Vector3=borrowed.position
	traffic._fill(Vector3(350,0,69),Vector3(390,0,69),true)
	check(t==borrowed.position,"Pool ownership never teleports player vehicle")
	g.current_car=null
	g.player.show()
	var original:Array=traffic.fleet.duplicate()
	var swaps:=0
	var pops:=0
	var held:=0
	for car:Node3D in original:
		var far:=car.get_node("Horizon") as MeshInstance3D
		check(far.mesh.get_surface_count()==1 and far.visibility_range_end<traffic.OUT_OF_SIGHT,"One-surface proxy fades before relocation "+str(car.get_meta("registration_id")))
	for lap in 6:
		for i in 330:
			var at:=Vector3(i*2.-330.,0.,69.)
			g.player.position=at
			g.camera.position=at+Vector3(-5,2,0)
			g.camera.look_at(at+Vector3(8,1,0))
			var old:=PackedVector3Array()
			for car:Node3D in original:old.append(car.position)
			traffic._process(.05)
			if i>0:
				for slot in original.size():
					var moved:Vector3=original[slot].position
					var seen:bool=traffic._on_screen(old[slot])
					if old[slot]!=moved:
						swaps+=1
						if seen or traffic._on_screen(moved):pops+=1
					elif seen and old[slot].distance_to(g.player.position)>98.:held+=1
			crowd._process(.05)
	check(swaps>30 and held>50 and pops==0,"Traffic pools only move off screen (%d swaps, %d held, %d visible swaps)"%[swaps,held,pops])
	check(traffic.velocity.x>38. and traffic.ahead.x>90.,"Fast travel stages vehicles nearly two intersections ahead")
	check(not borrowed.has_meta("stolen") and traffic.fleet==original,"Abandoned rentals return to the same finite fleet")
	check(crowd._active.size()+crowd._resting.size()==crowd.LIMIT and g.people.size()==base+crowd._active.size(),"All walkers accounted for after six cross-island runs")
	var bad:=false
	for actor in crowd._resting:
		if actor.visible or actor in g.people:bad=true
	check(not bad,"Retired pedestrians cannot be drawn or hit")

func budget()->void:
	var p:=Pacing.new()
	p.reset(false)
	p.review(30.,40.)
	p.review(30.,40.)
	p.review(30.,40.)
	check(p.level==0,"Ignore startup and momentary drops")
	p.review(30.,40.)
	check(p.level==1,"Sustained misses reduce the 3D load")
	for i in 8:p.review(16.6,16.9)
	check(p.level==1,"Hold resolution steady on partial recovery")
	for i in 4:p.review(16.6,16.9)
	check(p.level==0,"Sustained recovery restores native resolution")
	p.automatic=false
	for i in 8:p.review(99.,100.)
	check(p.level==0,"Fixed scale ignores all adaptation")
	p.avg=16.5
	for i in 124:
		p.played=i
		p._log(g)
	check(p.rows.size()==120 and p.rows[0].begins_with("4,"),"Local history file remains bounded")

func run()->void:
	if not Driver.isolated_profile():
		quit(1)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	bursts()
	long_rain()
	outfits()
	stream()
	budget()
	g.queue_free()
	await process_frame
	await create_timer(.35).timeout
	if not failures:print("PASS recycle")
	quit(failures)
