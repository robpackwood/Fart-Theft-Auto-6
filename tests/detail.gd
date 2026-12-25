extends SceneTree
# Check actual actor changes and scene attachments, including distance limits.
const Driver := preload("res://tests/test_driver.gd")
const ART := "res://assets/detail/"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + message)

func binding(mat: ShaderMaterial, key: String, tile: String) -> void:
	check(mat.get_shader_parameter(key)==load(ART+tile+".res"), key+" uses "+tile)

func guidance(g:Node3D)->void:
	const Values:=preload("res://scripts/object_values.gd")
	var car:Node3D=g.player_car
	var nav:PanelContainer=g.destination_map
	var deck:Node3D=car.get_node("Cockpit")
	var unit:MeshInstance3D=deck.cluster
	var keep:Node3D=g.current_car
	var look:Vector3=car.rotation
	binding(unit.material_override,"chart","navigator")
	g.current_car=car
	nav._set_pin("Custom",Vector3(38.,.0,-23.))
	nav.route=PackedVector2Array([Vector2(car.position.x,car.position.z),Vector2(.0,-23.),Vector2(38.,-23.)])
	deck._gauges(13.4112,3500.,3,true)
	var packet:Vector4=Values.read(unit,&"readings")
	var start:Vector4=Values.read(unit,&"navigator")
	check(packet.is_equal_approx(Vector4(30.,.5,3.,1.)),"Touring speed in mph and engine revs")
	check(start.w==2. and Values.read(unit,&"turns_ab")==Vector4(.0,-23.,38.,-23.),"Dashboard follows the active pin")
	car.rotation.y+=.54
	nav.route[2]=Vector2(25.,-23.)
	deck._gauges(13.4112,3500.,3,true)
	var moved:Vector4=Values.read(unit,&"navigator")
	check(moved.w==-2. and is_equal_approx(moved.z,nav.map_yaw()) and Values.read(unit,&"turns_ab").z==25.,"Turn and partial route update while speed stays fixed")
	for i in 13:nav.route.append(Vector2(27.+i,-23.))
	deck._gauges(13.4112,3500.,3,true)
	check(Values.read(unit,&"navigator").w==-8. and Values.read(unit,&"turns_gh").w==-23.,"Long route keeps first eight turns")
	var patrol:Node3D=g.pursuit.team[0].car.get_node("Cockpit")
	patrol._gauges(12.,2100.,2,true)
	check(Values.read(patrol.cluster,&"navigator").w==.0 and Values.read(unit,&"readings")==packet,"Patrol and player share materials but keep independent directions")
	nav._set_pin("",Vector3.INF)
	deck._gauges(.0,860.,0,true)
	check(Values.read(unit,&"navigator").w==.0,"Clearing the route clears the screen")
	deck._gauges(.0,.0,0,false)
	patrol._gauges(.0,.0,0,false)
	check(Values.read(unit,&"readings")==Vector4.ZERO,"Parked instruments switch off")
	g.current_car=keep
	car.rotation=look

func gather_fit(a:Array)->void:
	var shell:=85*80
	var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var peak:=0.
	var largest_normal:=0.
	var correct:=true
	var opposite:=0
	for k in 3:
		var fold:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM0+k]
		correct=correct && fold.size()==points.size()*4
		for i in points.size():
			var h:=fold[4*i]
			var slope:=Vector3(fold[4*i+1],fold[4*i+2],fold[4*i+3])
			peak=maxf(peak,absf(h))
			largest_normal=maxf(largest_normal,slope.length())
			if i>=shell:
				var j:=4*(i-shell)
				correct=correct && h==fold[j] && slope==-Vector3(fold[j+1],fold[j+2],fold[j+3])
			elif points[i].y<.046 || points[i].y>.433:
				correct=correct && h==.0
			if k==2 && absf(h-a[Mesh.ARRAY_CUSTOM1][4*i])>.0012:opposite+=1
	print("Cotton peak mm, normal change, asymmetric vertices ",peak*1000.," ",largest_normal," ",opposite)
	check(correct && peak>.004 && peak<.006 && largest_normal<.64 && opposite>420,
		"Both shoulder reaches preserve collar, binding, lining and the fold envelope")

func graded_frames(key:String,near_count:int,limit:int)->void:
	var mesh:ArrayMesh=load(ART+key+".res")
	var counts:PackedInt32Array=mesh.get_meta("indices",PackedInt32Array())
	var levels:Array=mesh.get("_surfaces")[0].get("lods",[])
	var valid:=counts.size()==4 and levels.size()==6
	if valid:
		valid=counts[0]==near_count and counts[0]==mesh.surface_get_array_index_len(0)
		valid=valid and counts[3]>0 and counts[3]<=limit
		var vertices:int=mesh.surface_get_array_len(0)
		var prior:=.0
		for i in 3:
			var packed:PackedByteArray=levels[2*i+1]
			var distance:float=levels[2*i]
			valid=valid and distance>prior and counts[i+1]<counts[i] and counts[i+1]%3==0
			valid=valid and packed.size()==2*counts[i+1]
			for j in range(0,packed.size(),2):
				if packed.decode_u16(j)>=vertices:valid=false
			prior=distance
	check(valid,key+" has its original close mesh and three progressively lighter sets of valid indices")

func run() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g := Driver.new()
	root.add_child(g)
	g.set_process(false)
	var hero = g.stores.wardrobe.hero
	check(g.campaign.logbook.avatar==0 and hero.lead_id==1 and hero.face.mesh==preload("res://assets/portraits/finger.res"),
		"Benchmark and new profile show the signature lead before player selection")
	g._start_run(true)
	check(hero.lead_id==1 and hero.jersey.visible,"Free roam has the signature tee without a story save")
	for id in [1,2,1]:
		g.stores.wardrobe.cast_lead(id)
		var who := "singer" if id==2 else "finger"
		check(hero.jersey.mesh==load(ART+who+"_tee.res"),who+" cloth on lead change")
		binding(hero.jersey.material_override,"knit_tile","twill")
		binding(hero.face.finish,"follicles","follicle")
		if id==2:
			for part in [hero.face.mesh,hero.face.get_node("Groom").mesh]:
				# The shell and individual ribbons share five shoulder
				# sections. Avoid a detached strand when the LOD switches.
				var hair:Array=part.surface_get_arrays(0)
				var directions:PackedFloat32Array=hair[Mesh.ARRAY_CUSTOM0]
				var front:=0
				for index in range(3,directions.size(),4):
					if directions[index] < -1.5:front+=1
				var points_per_ring:=22 if part!=hero.face.mesh else 11
				check(front==5*51*points_per_ring,"Five complete front locks on "+part.resource_path)
		var mesh: ArrayMesh = hero.jersey.mesh
		var flat := preload("res://scripts/player_tee.gd").new().shirt(id==2,true)
		var pattern := flat.surface_get_arrays(0)
		var sewn := mesh.surface_get_arrays(0)
		gather_fit(sewn)
		check(pattern[Mesh.ARRAY_INDEX]==sewn[Mesh.ARRAY_INDEX],"Shirt topology")
		check(pattern[Mesh.ARRAY_TEX_UV]==sewn[Mesh.ARRAY_TEX_UV],"Print UVs")
		var peak := 0.
		var waist := AABB()
		var samples := 0
		for i in sewn[Mesh.ARRAY_VERTEX].size():
			var point: Vector3 = sewn[Mesh.ARRAY_VERTEX][i]
			peak = maxf(peak,point.distance_to(pattern[Mesh.ARRAY_VERTEX][i]))
			if id==1 and point.y>.08 and point.y<.17:
				waist = waist.expand(point)
				samples += 1
		# The binding can fit while the shirt balloons just above it.
		if id==1:
			check(samples>100 and waist.position.z>-.154 and waist.position.x>-.184 and waist.end.x<.184,
				"Front and side clearance above the belt "+str(waist))
		# Check the third row just above the doubled turn at the new
		# upper hip height. The side seam should rise toward the waist.
		var front: Vector3 = sewn[Mesh.ARRAY_VERTEX][2*80+40]
		var left: Vector3 = sewn[Mesh.ARRAY_VERTEX][2*80+20]
		var depth := .153 if id==1 else .126
		check(absf(front.y-.022)<.003 and absf(left.y-.042)<.004 and
			absf(front.z+depth)<.003 and left.x<.185,who+" short fitted waistband")
		var rise := INF
		for k in range(80,23*80):
			rise = minf(rise,sewn[Mesh.ARRAY_VERTEX][k].y-sewn[Mesh.ARRAY_VERTEX][k-80].y)
		check(rise>0.,who+" hem stays below the next row")
		check(peak>.001 and peak<.06,who+" drape in metres "+str(peak))
	guidance(g)
	var console: MeshInstance3D = g.cars[0].get_node("Cockpit/CenterStack")
	check(console.mesh==load(ART+"console.res") and console.visibility_range_end==11.,"Dashboard range")
	check(console.material_override.shader==preload("res://scripts/instruments.gdshader"),"Dashboard material")
	var clearance:=true
	for vertex:Vector3 in console.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(vertex.x)>.19 and vertex.y>.646 and vertex.z>-.56:
			clearance=false
			break
	var padding:ArrayMesh=g.art.cabin_parts["dash"]
	check(padding.get_aabb().end.y<1.,"No loose piping over the headrests")
	check(clearance,"The dashboard stays out of both seat backs, head restraints and shoulder space")
	graded_frames("railing",5256,72)
	graded_frames("surround",1704,24)
	var rails := g.find_children("UpperWindowGuards","MultiMeshInstance3D",true,false)
	check(not rails.is_empty(),"Upper windows have guard rails")
	for guards in rails:
		check(guards.multimesh.mesh==load(ART+"railing.res") and guards.visibility_range_end==0.,
			"Ironwork stays mounted across the skyline")
		check(guards.multimesh.custom_aabb.position.y>=2.1,"Guards clear street and entrance signs")
	var lots := g.find_children("WindowSurrounds","MultiMeshInstance3D",true,false)
	check(lots.size()>0,"Street windows are dressed")
	for frames in lots:
		check(frames.multimesh.instance_count>0 and frames.multimesh.use_colors and frames.visibility_range_end==0.,"Window surrounds stay with the wall")
		binding(frames.material_override,"limestone","limestone")
	var deposits:=preload("res://assets/detail/sill_erosion.res")
	var surfaces:=0
	for material:ShaderMaterial in g.city._facade_materials.values():
		if material.shader!=preload("res://scripts/masonry.gdshader"):continue
		if material.get_shader_parameter("spalling")==deposits:surfaces+=1
	check(surfaces>=4 and deposits is Texture2DArray,"Masonry shares layered erosion data across districts")
	var glaze:={}
	for mat:ShaderMaterial in g.city._facade_materials.values():
		if mat.shader!=preload("res://scripts/stoneware.gdshader"):continue
		binding(mat,"clay","stoneware")
		glaze[mat.get_shader_parameter("terra_cotta")]=true
	check(glaze.has(true) and glaze.has(false),"Each diner chain has a distinct glazed finish")
	var clay:Texture2D=preload("res://assets/detail/stoneware.res")
	check(clay.get_size()==Vector2(1536,1536),"Diner tile texture size")
	binding(g.city.diner_trim.finish,"clay","stoneware")
	var corners := g.find_children("StreamlineFrontage","MeshInstance3D",true,false)
	check(not corners.is_empty(),"Curved storefronts present")
	for corner in corners:
		var mesh:ArrayMesh=corner.mesh
		var far_count:int=mesh.get_meta("distant_indices",0)
		check(corner.visibility_range_end==0. and mesh.get_surface_count()==1,"Roofline stays visible in flight")
		check(far_count>0 and far_count%3==0 and far_count<mesh.surface_get_array_index_len(0),"Simplified distant frontage")
		var store:ShaderMaterial=corner.material_override
		check(store.get_shader_parameter("window_sets")==preload("res://assets/interiors/window_sets.res"),"Corner has the shared display sets")
		check(store.get_shader_parameter("glass_film")==preload("res://assets/materials/glazing.res"),"Corner glass film")
	var systems := g.find_children("UpperCasements","MultiMeshInstance3D",true,false)
	var gardens := g.find_children("WindowBoxes*","MultiMeshInstance3D",true,false)
	check(not systems.is_empty() and not gardens.is_empty(),"Upper windows and gardens present")
	var layouts:={}
	for group in systems+gardens:
		var plants:bool=group.name.begins_with("WindowBoxes")
		var batch:MultiMesh=group.multimesh
		var part:ArrayMesh=batch.mesh
		var family:Resource=load(ART+("windowboxes.res" if plants else "casements.res"))
		check(family.get_meta(part.resource_name)==part,"Shared "+part.resource_name)
		check(batch.instance_count>0 and group.visibility_range_end==0.,"Casements and flower boxes retain their far meshes")
		check(group.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Window detail shadow cost")
		if not plants:check((batch.instance_count+1)%12==0,"Reserved space for the street sign")
		var levels:PackedInt32Array=part.get_meta("indices")
		check(levels.size()==3 and levels[0]==part.surface_get_array_index_len(0) and levels[0]>levels[1] and levels[1]>levels[2] and levels[2]>0,"Descending geometry counts")
		layouts[part.resource_name]=true
	print("DATA ",systems.size()," window batches, ",gardens.size()," planters, ",layouts.keys())
	binding(g.city.boulevard._palm_finish,"pinnae","pinnae")
	var names:=["coconut","sabal","phoenix"]
	for species in names.size():
		var palm:ArrayMesh=g.city.boulevard._make_palm(false,species)
		var grove:ArrayMesh=g.city.boulevard._make_palm(true,species)
		check(palm==load(ART+names[species]+".res") and grove==palm.get_meta("grove"),
			"Palm species shares the correct grove silhouette")
		var close_levels:PackedInt32Array=palm.get_meta("indices")
		var grove_levels:PackedInt32Array=grove.get_meta("indices")
		check(close_levels.size()==4 and grove_levels.size()==2 and close_levels[3]==grove_levels[0]
			and close_levels[0]==palm.surface_get_array_index_len(0) and grove_levels[0]==grove.surface_get_array_index_len(0)
			and close_levels[0]>close_levels[1] and close_levels[1]>close_levels[2] and close_levels[2]>close_levels[3]
			and grove_levels[0]>grove_levels[1] and grove_levels[1]>0,
			"Palm visibility switch repeats the same detail level")
		for model:ArrayMesh in [palm,grove]:
			var bands:={}
			var profile:=model.surface_get_arrays(0)
			for pair:Vector2 in profile[Mesh.ARRAY_TEX_UV]:
				bands[floori(pair.x*.5)]=true
			check(bands.has(0) and bands.has(1) and (model==grove or (bands.has(2) and bands.has(3) and bands.has(4)))
				and profile[Mesh.ARRAY_TEX_UV2].size()==model.surface_get_array_len(0)
				and g.city.boulevard.palm_bounds(species).encloses(model.get_aabb()),
				"Palm material bands, wind and bounds")
	binding(g.city.asphalt,"bitumen_field","tar")
	binding(g.city.outer_terrain,"bitumen_field","tar")
	print(lots.size()," window groups")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.36).timeout
	if not failures: print("PASS detail")
	quit(1 if failures else 0)
