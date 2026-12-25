extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")
const Driver:=preload("res://tests/test_driver.gd")
const Mail:=preload("res://scripts/station_mail.gd")
const Rig:=preload("res://scripts/pier_crawler.gd")
var game:Driver
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
	if ok:print("OK ",label)
	else:
		push_error(label)
		failures+=1

func ferry_gates()->void:
	const Dunes:=preload("res://scripts/dunes.gd")
	const Gate:=preload("res://assets/detail/PierOffice.res")
	var huts:=game.city.find_children("NorthPierGate*","MeshInstance3D",false,false)
	check(huts.size()==2,"Two ticket windows serve the industrial islands")
	var routes:={}
	for booth:MeshInstance3D in huts:
		var origin:=booth.position
		origin.y=0.
		var i:=Dunes.FERRY_GATES.find(origin)
		var label:Label3D=booth.get_child(0)
		check(i>=0 and booth.mesh==Gate and booth.mesh.get_surface_count()==1 and
				label.text==("NUCLEAR POWER" if i==0 else "INVOICE MILL"),
				"Boarding gate and route sign agree at "+str(origin))
		routes[booth.material_override.get_shader_parameter("route")]=true
		check(game.city.clear_at(origin+Vector3.BACK*.96,.42) and not game.city.clear_at(origin+Vector3.FORWARD,.42),
				"Board at the front and stay outside the booth")
	check(routes.size()==2 and Gate.get_aabb().position.z< -3.18 and Gate.get_aabb().end.y>3.5,
			"Both enamel colours, seaward fittings and roof vents")
	# Inspect the actual batch inputs before the dummy renderer discards them.
	var island:=preload("res://scripts/island.gd").new()
	for point:Vector3 in Dunes.FERRY_GATES:
		for key in [&"SeaOats",&"Grass"]:
			for x in [-3.,.0,3.]:
				for z in [-3.,.0,1.1]:
					island._instance(key,point+Vector3(x,0,z),Vector3.ONE,Color.WHITE)
	check(island._groups.is_empty(),"No dune grass through either platform")
	island._instance(&"Grass",Dunes.FERRY_GATES[0]+Vector3.LEFT*5.,Vector3.ONE,Color.WHITE)
	check(not island._groups.is_empty(),"Keep the surrounding verge")

func station()->void:
	var plant:=game.city.get_node_or_null("Gas City Nuclear/Cooling Towers") as MultiMeshInstance3D
	check(plant!=null and plant.is_visible_in_tree() and not game.campaign.tank.visible,"Station emits on the street before boarding")
	if not plant:return
	var station=plant.get_parent().get_node("Powerhouse")
	const Power:=preload("res://scripts/powerhouse.gd")
	const Stage:=preload("res://scripts/power_stage.gd")
	var counts:={"ControlGate":1,"GeneratingHall":8,"SteamRack":8,"AirCooler":6,"FlueRail":6,"StackCage":6,"JettyBeacon":6}
	var complete:bool=station.get_child_count()==counts.size()
	for part:MultiMeshInstance3D in station.get_children():
		var group:=part.multimesh
		complete=complete and group.use_custom_data and group.use_colors and group.mesh.get_meta("indices").size()==3
		complete=complete and counts.get(group.mesh.resource_name,0)==group.instance_count and part.material_override==station.finish
		if group.mesh in [Power.HALL,Power.COOLER]:
			complete=complete and part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		else:
			complete=complete and preload("res://tests/pier_apron.gd").casts(part)
	var gate:Vector3=Power.GATE_ORIGIN+Power.GATE.get_aabb().end
	check(complete and gate.z<Stage.CONSOLE.z-1.5 and gate.z<Stage.LIP.z-7.,
		"All seven station assemblies clear the ladder and console")
	check(station.finish.get_shader_parameter("online")==true,"Cooling fans and turbine hall use the station circuit")
	var volume:ShaderMaterial=plant.material_override
	var clouds:=plant.multimesh
	var vents:=preload("res://scripts/pier_parts.gd").VENTS
	var enclosed:=true
	for mouth:Vector3 in vents:
		# 88 m advection, 14 m lateral swirl, plus billboard half-diagonal.
		var sweep:=AABB(mouth-Vector3(148,50,148),Vector3(296,179,296))
		enclosed=enclosed and plant.custom_aabb.encloses(sweep)
	check(enclosed and clouds.use_custom_data and clouds.instance_count>=2 and volume.get_shader_parameter("continuous"),"Both plume paths stay in one bounded batch")
	var old:Vector3=game.wind
	game.wind=Vector3(-2.,0,0)
	for i in 30:plant._process(1./30.)
	var gust:Vector4=volume.get_shader_parameter("breeze")
	check(gust.x<0. and gust.z>0.,"Fresh steam catches a reversal before the high plume")
	for i in 300:plant._process(1./30.)
	gust=volume.get_shader_parameter("breeze")
	check(gust.x>=-1. and gust.z<-.8 and plant.multimesh==clouds,"Strong gust settles without rebuilding steam")
	game.wind=old
	plant._process(60.)

func running_gear(tank:Node3D)->void:
	var rig:Rig=tank.hull
	check(rig.shoes.instance_count==112 and rig.wheels.size()==4 and rig.body.mesh.resource_name=="NorthPier",
		"One chassis with batched track links and four kinds of running gear")
	var closed:=true
	for i in Rig.COUNT*3:
		var d:=Rig.PITCH*i/3.
		var m:=Rig.link(d,Rig.GAUGE)
		var n:=Rig.link(d+Rig.PITCH,Rig.GAUGE)
		var pitch:=m.origin.distance_to(n.origin)
		closed=closed and is_equal_approx(m.basis.determinant(),1.) and m.origin.y>=.0779
		closed=closed and absf(pitch-Rig.PITCH)<.0012 and m.origin.distance_to(Rig.link(d-Rig.LENGTH,Rig.GAUGE).origin)<.00001
	check(closed,"Links wrap without gaps or stretching through both half-turns")
	var start:Transform3D=tank.truck.transform
	game.keys=[KEY_D]
	for i in 12:game._process(.02)
	game.keys.clear()
	var left:=wrapf(rig.travel.x,-Rig.LENGTH*.5,Rig.LENGTH*.5)
	var right:=wrapf(rig.travel.y,-Rig.LENGTH*.5,Rig.LENGTH*.5)
	check(left>.01 and right<-.01 and absf(left+right)<.0001 and tank.truck.position==start.origin,
		"Pivot on opposite tracks with zero net travel")
	var beams:Vector4=tank.finish.get_shader_parameter("crawler")
	var forward:Vector3=-tank.truck.basis.z
	check(absf(beams.z)>.01 and Vector2(beams.z,beams.w).is_equal_approx(Vector2(forward.x,forward.z)),
		"The projected headlamps follow the hull through a pivot")
	var revs:Vector3=rig.paint.get_shader_parameter("engine")
	check(revs.x+revs.y>.35 and revs.z>0.,"Pivoting puts load on the engine without forward travel")
	tank.reset(0)
	game.keys=[KEY_S]
	for i in 14:game._process(.02)
	game.keys.clear()
	check(rig.trail.written>0 and tank.truck.position.z>.2 and absf(rig.travel.x-Rig.LENGTH+tank.truck.position.z)<.001 and
		is_equal_approx(rig.travel.x,rig.travel.y),"Reverse advances both belts by the signed displacement")
	var button:=InputEventKey.new()
	button.keycode=KEY_H
	button.pressed=true
	tank.handle(button)
	game._process(.02)
	check(rig.paint.get_shader_parameter("air_line").y>.5,"The horn works the valves")
	tank.reset(0)
	check(rig.travel==Vector2.ZERO and rig.body.transform==Transform3D.IDENTITY and rig.honk==.0,
		"Ferry restart restores the suspension and running gear")
	check(rig.crank==.0 and rig.load_factor==.0 and rig.paint.get_shader_parameter("engine")==Vector3.ZERO,
		"Ferry restart closes both rain caps and resets the cooling fans")
	var prior:=.0
	var free:=true
	for i in 120:
		var v:=14.2 if i<60 else -8.
		rig._engine(1./60.,v,0.,0.)
		var pose:Vector3=rig.paint.get_shader_parameter("engine")
		var turn:=fposmod(pose.z-prior,TAU)
		free=free and turn>.088 and turn<.25 and minf(pose.x,pose.y)>.0 and maxf(pose.x,pose.y)<1.23
		prior=pose.z
	check(free,"Fans retain rotation through reverse and the rain caps stay within their stops")
	tank.reset(0)

func exhaust_pulses(tank:Node3D)->void:
	var hot:=true
	var p=tank.exhaust
	for rate:int in [30,120]:
		p.clear(Transform3D.IDENTITY)
		for i in range(1,rate+1):
			var t:=float(i)/rate
			var travel:=Transform3D(Basis.IDENTITY,Vector3(0.,0.,-t*11.))
			p.feed(1./rate,7.38+t,travel,Vector3.RIGHT,.88,11.)
		hot=hot and p.produced>=p.CAPACITY-2 and p.produced<=p.CAPACITY and p.produced==p.multimesh.visible_instance_count
		hot=hot and absf(p.fumes.get_shader_parameter("tick")-.38)<.002
		for i in rate:
			p.feed(1./rate,8.38+float(i+1)/rate,p.previous,Vector3.RIGHT,.1,.0)
		hot=hot and p.multimesh.visible_instance_count==p.CAPACITY and p.produced>=p.CAPACITY*2-2
	check(hot,"Twin exhausts reuse one draw at both frame rates through a clock wrap")
	p.feed(.02,9.4,Transform3D.IDENTITY,Vector3.ZERO,.0,.0)
	check(p.produced==0 and p.multimesh.visible_instance_count==0,"A teleport cannot leave a vapour trail across the pier")
	tank.reset(0)

func impressions(tank:Node3D)->void:
	var rig:Rig=tank.hull
	var trail=rig.trail
	var marks:MultiMesh=trail.multimesh
	check(trail.get_parent()==tank and marks.visible_instance_count==0 and marks.instance_count==trail.CAPACITY
		and trail.ink.get_shader_parameter("imprint").get_size()==Vector2(256,256),
		"Imprints use the baked shoe contact in one reusable batch outside the suspension")
	var coarse:=0
	for ticks:int in [45,180]:
		tank.reset(0)
		var increment:=Rig.PITCH*45.37/ticks
		for i in ticks:
			tank.truck.position.z-=increment
			rig.advance(tank.truck,1./ticks,(i+1.)/ticks,9.,.0,.0,false)
		if ticks==45:coarse=trail.written
	check(coarse==90 and trail.written==90 and marks.visible_instance_count==90,
		"Each belt stamps 45 contacts in the same distance at two tick rates")
	for i in 160:
		tank.truck.position.z-=.531
		rig.advance(tank.truck,1./30.,1.+(i+1.)/30.,15.,.0,.0,false)
	check(trail.written>trail.CAPACITY and marks.visible_instance_count==trail.CAPACITY and trail.next==trail.written%trail.CAPACITY,
		"Long runs recycle a bounded batch")
	rig.advance(tank.truck,.02,12.,.0,.0,.0,false)
	check(marks.visible_instance_count==0,"No worn patches are drawn after the last tread dries")
	tank.reset(1)
	game.keys=[KEY_W]
	for i in 31:game._process(.02)
	tank.leap()
	var count:int=trail.written
	for i in 51:game._process(.02)
	check(count>0 and trail.written==count and tank.air>.0,"No trail across an airborne jump")
	for i in 14:game._process(.02)
	game.keys.clear()
	check(trail.written>count and tank.air==.0,"Tread marks resume on contact")
	tank.reset(0)
	check(marks==trail.multimesh and marks.visible_instance_count==0 and trail.written==0,
		"Retry clears both sets of marks without reallocating")

func freight(tank:Node3D)->void:
	var yard=game.city.freight_yard
	var audit:=yard.get_node_or_null("AuditFreight") as MultiMeshInstance3D
	var loadout:=tank.get_node_or_null("DockFreight") as MultiMeshInstance3D
	check(audit!=null and loadout!=null,"Both freight locations have a complete container batch")
	if not audit or not loadout:return
	const Cases:=preload("res://scripts/freight_cases.gd")
	var fitted:=true
	for batch:MultiMeshInstance3D in [audit,loadout]:
		var long:=batch==loadout
		var group:=batch.multimesh
		var model:=group.mesh as ArrayMesh
		var finish:=batch.material_override as ShaderMaterial
		fitted=fitted and group.instance_count==(10 if long else 3) and group.use_custom_data
		fitted=fitted and model==(Cases.LONG if long else Cases.SHORT)
		if long:fitted=fitted and preload("res://tests/pier_apron.gd").casts(batch)
		var tiers:PackedInt32Array=model.get_meta("indices")
		fitted=fitted and tiers.size()==3 and tiers[0]>tiers[1] and tiers[1]>tiers[2] and tiers[2]<(5700 if long else 3600)
		fitted=fitted and finish.shader==preload("res://scripts/container_steel.gdshader")
		fitted=fitted and finish.get_shader_parameter("oxide")==preload("res://assets/detail/quay_rust.res")
		var half:float=finish.get_shader_parameter("half_length")
		var height:float=finish.get_shader_parameter("half_height")
		var bounds:=model.get_aabb()
		fitted=fitted and absf(bounds.end.y-height)<.002 and absf(bounds.position.y+height)<.002
		fitted=fitted and absf(bounds.position.z+half)<.014 and bounds.end.z-half<.113
		fitted=fitted and bounds.size.x<(3.31 if long else 2.78)
	check(fitted,"Corrugated short and long containers fit the yard gates and pier apron at all three detail levels")
	var labels:={}
	for label:Label3D in yard.find_children("*","Label3D",true,false):
		labels[label.text]=true
	var readable:bool=yard.inspection_stamps.size()==2
	for lamp:SpotLight3D in yard.loading_lights:
		var label_y:=4.04 if lamp.position.x<0. else 1.74
		readable=readable and lamp.position.y>label_y+.32
	for i in 3:
		readable=readable and labels.has(yard.CONTAINER_LABELS[i]) and labels.has("CARGO "+"ABC"[i])
	check(readable,"All three manifests, cargo numbers and inspection stamps remain live")

func apron(tank:Node3D)->void:
	const Lights:=preload("res://scripts/pier_lights.gd")
	var row:=tank.get_node_or_null("Apron") as Node3D
	check(row!=null and row.get_child_count()==3,"Quay fittings share three static batches")
	if not row:return
	check(preload("res://tests/pier_apron.gd").fitted(row) and tank.finish.get_shader_parameter("apron")==Lights.apron(),
		"Floodlights face the road, share barrier anchors and leave the drive clear")
	var coat:Texture2D=tank.finish.get_shader_parameter("wharf")
	check(coat==preload("res://assets/detail/wharf.res") and coat.get_size()==Vector2(1536,1536),
		"Pier concrete uses the baked weather and aggregate layers")

func clearance(tank:Node3D)->void:
	const Cargo:=preload("res://scripts/freight_cases.gd")
	const Lights:=preload("res://scripts/pier_lights.gd")
	var radius:=.0
	# Use every vertex of the three mesh levels, including the bell.
	for item:MeshInstance3D in [tank.hull.body,tank.hull.horn]:
		for vertex:Vector3 in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			radius=maxf(radius,Vector2(vertex.x,vertex.z).length())
	var half:=Cargo.LONG.get_aabb().size.x*.5
	var toe:=Lights.EDGE+Lights.CURB.get_aabb().position.x
	var safe:bool=Cargo.BERTH-half>tank.LANE_LIMIT+radius+.032 and Cargo.BERTH+half<toe-.023
	for row:Array in tank.chunks:
		safe=safe and row[1].z+row[0].mesh.get_aabb().end.z<tank.MILL_LIMIT-radius-.15
	check(safe and tank.stripe.position.is_equal_approx(Vector3(0,.08,-84.))
		and is_equal_approx(tank.finish.get_shader_parameter("berth"),Cargo.BERTH),
		"Full turning circle clears both walls and the freight stays inside the kerb with the original jump target")

func mill(tank:Node3D)->void:
	var intact:bool=tank.chunks.size()==20
	var types:={}
	var seen:={}
	for row:Array in tank.chunks:
		var part:MeshInstance3D=row[0]
		var mesh:=part.mesh as ArrayMesh
		var at:Vector3=tank.MILL+Vector3(row[3]*4.62,row[2]*3.08,0)
		var bay:float=ObjectValues.read(part, "bay_id")
		seen[bay]=1
		intact=intact and part.transform.is_equal_approx(Transform3D(Basis.IDENTITY,at)) and part.visible
		intact=intact and part.material_override==tank.mill_finish and mesh.get_aabb().size.x<4.62
		intact=intact and mesh.get_meta("indices").size()==3
		types[mesh.resource_name]=types.get(mesh.resource_name,0)+1
	check(intact and types=={"MillAttic":5,"MillDoor":1,"MillBay":14} and seen.size()==20,
		"One pivot and room address per factory bay including payroll and the five roof lanterns")
	check(tank.signboard.mesh==preload("res://assets/missions/MillSign.res") and tank.signboard.get_child_count()==0
		and tank.signboard.material_override==tank.mill_finish and tank.signboard.rotation.is_zero_approx()
		and tank.mill_finish.get_shader_parameter("collapse")==.0 and tank.mill_finish.get_shader_parameter("damage")==.0,
		"The mill lighting circuit and mounted sign are intact")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	game=Driver.new()
	root.add_child(game)
	game.set_process(false)
	var story=game.campaign
	var tank=story.tank
	var voices=game.sound.voices
	story.play()
	story.join("buns")
	game._process(.02)
	ferry_gates()
	station()
	check(voices.dialogue.playing and voices.dialogue.stream.get_length()>2.,"First dialogue line plays")
	story.open_phone("",true)
	voices.update(game,.05)
	check(voices.dialogue.stream_paused,"Phone pauses live dialogue")
	var phone=story.phone
	phone._use(phone.buttons.size()-1)
	check(voices.mail.playing and voices.mail.stream.get_length()>6.,"Listener playback independent")
	for key in Mail.NOTES:check(ResourceLoader.exists(voices.source(Mail.NOTES[key][3])),"Speech for "+key)
	var parked:String=Mail.NOTES.copies[3]
	voices.say(parked,true)
	check(voices.mail.playing and voices.mail.stream.resource_path==voices.source(parked) and voices.mail.stream.get_length()>6.,"Len's message about parking the player's car has its own recording")
	voices.say(Mail.NOTES.pest[3],true)
	check(voices.mail.playing and voices.mail.stream.resource_path==voices.source(Mail.NOTES.pest[3]) and voices.mail.stream.get_length()>4.,"Flo's extermination voicemail plays on the phone")
	story.close_phone()
	voices.update(game,.05)
	check(not voices.mail.playing and not voices.dialogue.stream_paused,"Resume previous sentence")
	story.hold()
	story.logbook.done={"buns":1,"copies":1}
	var balance:int=game.wallet.balance
	story.join("tank")
	check(tank.active and not game.player.visible and tank.counter==0,"Board the ferry")
	running_gear(tank)
	exhaust_pulses(tank)
	impressions(tank)
	freight(tank)
	apron(tank)
	clearance(tank)
	mill(tank)
	var matched:bool=tank.cans.size()==3
	for i in tank.cans.size():
		var can:MeshInstance3D=tank.cans[i]
		matched=matched and can.mesh==preload("res://assets/missions/Beans.res") and can.position==tank.PICKUPS[i]
		matched=matched and can.get_child_count()==1 and can.get_child(0).mesh==tank.cans[0].get_child(0).mesh
	check(matched,"All three bean cans share the raised label model and preserve their pickup rings")
	var smoke:ShaderMaterial=tank.plume[0].material_override
	var flare:ShaderMaterial=tank.sparks[0].material_override
	check(not smoke.get_shader_parameter("continuous") and not flare.get_shader_parameter("continuous") and flare.get_shader_parameter("flash"),"Explosion smoke and flash remain one-shot effects")
	tank.leap()
	check(tank.air==0.,"Need all three bean cans")
	game.keys=[KEY_W]
	for i in 80:game._process(.02)
	game.keys.clear()
	check(tank.counter==1 and tank.speed>10.,"Roll over first can")
	var valves:Vector3=tank.hull.paint.get_shader_parameter("engine")
	check(minf(valves.x,valves.y)>.81,"Both exhausts open at speed")
	var pickups:PackedVector2Array=tank.finish.get_shader_parameter("supply")
	check(pickups.size()==3 and pickups[0].x>50. and pickups[1]==Vector2(-5,-38),
		"Only collected supplies lose their contact shadow and glow")
	for p in tank.PICKUPS:
		tank.truck.position=p
		game._process(.02)
	check(story.logbook.step_for("tank")==1 and tank.counter==3,"Charge saved")
	story.open_phone()
	var pos:Vector3=tank.truck.position
	var belt:Vector2=tank.hull.travel
	valves=tank.hull.paint.get_shader_parameter("engine")
	var pulse:float=tank.exhaust.fumes.get_shader_parameter("tick")
	game._process(.1)
	check(pulse==tank.exhaust.fumes.get_shader_parameter("tick"),"Exhaust clock freezes while on the phone")
	check(valves==tank.hull.paint.get_shader_parameter("engine"),"Opening the phone freezes the fans and caps")
	check(pos==tank.truck.position and belt==tank.hull.travel and tank.bed.stream_paused,"Freeze the tank")
	story.hold()
	check(not tank.active and game.player.visible and not tank.bed.playing,"Ferry back")
	story.join("tank")
	check(tank.counter==3 and tank.health==100 and tank.hull.paint.get_shader_parameter("air_line").x==1. and tank.hull.travel==Vector2.ZERO,"Reload fully charged")
	tank.truck.position.z=-76.
	tank.leap()
	for i in 61:game._process(.02)
	check(tank.health==42 and tank.hull.position.y==0.,"Glancing shock")
	check(tank.mill_finish.get_shader_parameter("damage")==1. and tank.signboard.rotation.z>.18
		and tank.mill_finish.get_shader_parameter("collapse")==.0,"A partial hit tilts the sign and interrupts a subset of rooms")
	for i in 127:game._process(.02)
	tank.truck.position.z=-84.
	var button:=InputEventJoypadButton.new()
	button.button_index=JOY_BUTTON_A
	button.pressed=true
	game._input(button)
	for i in 35:game._process(.02)
	check(is_equal_approx(ObjectValues.read(tank.hull.shadow, &"airborne"),tank.hull.position.y),"The belt shadow softens under a jump")
	var beam_state:Vector2=tank.finish.get_shader_parameter("suspension")
	check(is_equal_approx(beam_state.x,tank.hull.position.y) and is_equal_approx(beam_state.y,tank.hull.brake),
		"Deck lighting follows the jump and rear light state")
	check(tank.hull.position.y>3.5 and tank.hull.paint.get_shader_parameter("air_line").x==0.,"Controller launch drains the pressure dial")
	for i in 60:game._process(.02)
	check(tank.health==0 and tank.receipts.visible and not tank.stripe.visible,"Blast and invoice shower")
	check(tank.mill_finish.get_shader_parameter("collapse")>.4 and tank.chunks[16][0].position.distance_to(tank.chunks[16][1])>.4,
		"Mill lights trip during collapse without losing the roof pivots")
	for i in 190:game._process(.02)
	check(not tank.active and game.player.visible and game.wallet.balance==balance+720 and story.logbook.done.has("tank"),"Return with pay")
	story.join("tank")
	check(tank.chunks.size()==20 and tank.health==100 and tank.counter==0 and not tank.receipts.visible,"One resettable pier")
	mill(tank)
	story.hold()
	if failures==0:print("PASS pier")
	await preload("res://tests/audio_shutdown.gd").finish(self,game)
	quit(int(failures>0))
