extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Rollovers:=preload("res://scripts/rollovers.gd")
const Fleet:=preload("res://scripts/fleet.gd")
var failed:=false
var peak:=.0
var broadside:=0
var lifted:=0
var worst:=.0
var longest:=.0
var g:Driver
var castings:={}
var finish:ShaderMaterial

func inspect(car:Node3D,id:int)->void:
	var node:=car.get_node("RolloverChassis") as MeshInstance3D
	var mesh:=node.mesh as ArrayMesh
	var name:=mesh.resource_name
	var count:=mesh.surface_get_array_index_len(0)
	var far:int=mesh.get_meta("street_indices")
	var data:Dictionary=mesh.get("_surfaces")[0]
	check(not node.visible and count>40000 and count<=72000 and far<count*.33 and data.has("lods"),"Both underside distances ready on "+str(id))
	check((name=="TractionPack")== (id in [7,8]) and (name=="LadderFrame")== (id in [6,9]),
		"Correct drive layout for "+str(id))
	var h:=node.transform*mesh.get_aabb()
	var axle:Node3D=car.get_meta("axles")[0]
	check(h.position.y>.012 and h.position.y<.25*axle.position.y,"Protective plate above street and below axle on "+str(id))
	if not castings.has(name):castings[name]=mesh
	if not finish:finish=node.get_active_material(0)
	check(castings[name]==mesh and mesh.get_surface_count()==1 and node.get_active_material(0)==finish,
		"Shared chassis surface on "+str(id))
	for hub:Node3D in car.get_meta("axles"):
		check(absf(1.318*node.scale.z-absf(hub.position.z))<.003,"Axle station on "+str(id))

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func run_case(car:Node3D,from_side:bool,hz:int,grip:float,speed:float,corner:=false)->Vector3:
	var active:Rollovers=g.rollovers
	var direction:=car.basis.x if from_side else -car.basis.z
	var at:=car.position-direction+car.basis.z*(1.67 if corner else .21)
	var triggered:=active.hit(g,car,direction,at,speed,direction*speed)
	check(triggered,"Expected a severe impact on %d"%Fleet.design(car))
	if not triggered:return Vector3.ZERO
	var state:=active.active[car]
	var dt:=1./hz
	var steps:=maxi(1,ceili(dt/Rollovers.CONTACT_STEP-.00001))
	var t:=.0
	var landed:=.0
	var height:=.0
	var gap:=.0
	var max_angle:=.0
	var penetration:=.0
	var base:=state.velocity.length()
	while t<4.:
		active._integrate(state,dt/steps,grip)
		t+=dt/steps
		height=maxf(height,state.height-Rollovers.PIVOT)
		gap=maxf(gap,state.lift)
		penetration=maxf(penetration,active._floor(state)-state.height)
		max_angle=maxf(max_angle,state.angle)
		if state.landed and landed==.0:landed=t
		if state.landed and absf(state.angle-state.target)<.003 and absf(state.spin)<.05 and state.lift<.005 and absf(state.rise)<.3:break
	var full:=from_side and not corner
	var report:="%d %d Hz %.0f impact %.2f angle %.2f high %.2f clear %.2f time %.2f"%[Fleet.design(car),hz,speed,state.spin,max_angle,height,gap,t]
	if full:
		check(max_angle>=TAU-.05 and max_angle<TAU+.12 and height<1.68 and gap<1.27,"Bound a single rollover "+report)
		broadside+=1
		peak=maxf(peak,height)
		worst=maxf(worst,gap)
		longest=maxf(longest,landed)
	else:
		check(max_angle>.035 and max_angle<.55 and gap<.04 and height<.665,"Lift one side under a corner or end hit "+report)
		lifted+=1
	check(penetration<.001 and landed>.12 and t<3.8,"Clear deck and settle "+report)
	check(base>=state.velocity.length(),"Travel speed at rest "+report)
	active.reset(car)
	return Vector3(height,landed,gap)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g.current_car=null
	var models:={}
	var variance:=.0
	for car:Node3D in g.vehicle_obstacles:
		var id:=Fleet.design(car)
		if models.has(id):continue
		models[id]=true
		var shown:=car.visible
		car.show()
		inspect(car,id)
		car.set_meta("wake_velocity",Vector3.ZERO)
		for speed:float in [26.,34.,58.]:
			for grip:float in [1.,.71]:
				var reference:=run_case(car,true,60,grip,speed)
				for hz in [20,144]:
					var result:=run_case(car,true,hz,grip,speed)
					var offset:=(result-reference).abs()
					variance=maxf(variance,offset.x)
				run_case(car,false,60,grip,speed)
				run_case(car,true,60,grip,speed,true)
		car.visible=shown
		if failed:break
	print("Fleet ",models.size()," from side ",broadside," end/corner ",lifted,
		" peak ",peak," worst gap ",worst," longest to land ",longest," vertical drift ",variance)
	check(castings.size()==4 and finish.shader==preload("res://scripts/floorpan.gdshader"),"Four shared assemblies")
	check(models.size()==15 and broadside==270 and lifted==180,"All bodies represented")
	check(variance<.08,"Comparable peak height across frame rates")
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS tumbling")
	quit(int(failed))
