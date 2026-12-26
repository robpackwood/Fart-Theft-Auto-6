extends SceneTree

const River:=preload("res://scripts/river.gd")
const Relief:=preload("res://scripts/relief.gd")
const Driver:=preload("res://tests/test_driver.gd")
var failures:=0

func _initialize() -> void:
	call_deferred("test")

func check(ok:bool,label:String) -> void:
	if ok:
		print("OK ",label)
	else:
		failures+=1
		push_error("FAIL "+label)

# The range is measured to a batch centre. Its near edge can be a sector
# radius closer. Only the Forward+ fade consumes the extra margin.
static func facade_range(batch:MultiMeshInstance3D,reach:float)->bool:
	if reach==.0:return batch.visibility_range_end==.0
	var size:=batch.multimesh.get_aabb().size
	var radius:=minf(52.,.5*Vector2(size.x,size.z).length())
	var allowance:=clampf(.14*reach,16.,48.)
	if not is_equal_approx(batch.visibility_range_end,reach+radius+allowance):return false
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		return (batch.visibility_range_fade_mode==GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			and is_equal_approx(batch.visibility_range_end_margin,allowance))
	return (batch.visibility_range_fade_mode==GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		and batch.visibility_range_end_margin<=allowance)

func upper_facades(city:Node3D)->void:
	var kit:RefCounted=city.island.upper_floors
	var total:=0
	var valid:=true
	var found:={}
	# The headless rendering server does not retain instance buffers.
	# Decode the source values for every address, then inspect the batches.
	for tile:Vector2i in city.island.lots:
		for style in 3:
			var code:float=kit.classify(tile,style)
			var skin:=roundi(code/.44)
			var face:=roundi((code-skin*.44)/.036)
			valid=valid and skin==style and face==kit.facing(tile)
	var tiers:=0
	for sector:Node in city.get_node("GulfOfGas").get_children():
		if not String(sector.name).begins_with("Quarter_"):continue
		for block:Node in sector.get_children():
			if not block is MultiMeshInstance3D:continue
			var mesh:MultiMesh=block.multimesh
			if block.name==&"Towers":
				valid=valid and block.visibility_range_end==0. and mesh.use_colors and mesh.use_custom_data
				tiers+=mesh.instance_count
			if not kit.REACH.has(block.name):continue
			if block.name==&"ClockTowers":
				check(block.visibility_range_end==.0 and block.material_override==kit.clock,"Civic clock stays in the skyline beyond the street-detail range")
			found[block.name]=found.get(block.name,0)+mesh.instance_count
			valid=valid and mesh.mesh==kit.meshes[block.name] and mesh.use_custom_data
			if not facade_range(block,kit.REACH[block.name]):
				push_error("Unexpected facade distance for %s at %s"%[block.name,sector.name])
				valid=false
			total+=mesh.instance_count
	for name:StringName in kit.REACH:
		if not found.has(name) or found[name]!=kit.stats[name]:valid=false
		var shape:ArrayMesh=kit.meshes[name]
		valid=valid and shape.get_surface_count()==1 and shape.get_aabb().has_volume()
	check(valid and total>8000 and tiers>city.island.lots.size(),"Facade directions, stepped floors and roof kits agree across sectors")
	check(kit.REACH[&"BriseSoleil"]>=300. and kit.REACH[&"ClockTowers"]==0.,"Landmarks remain visible beyond shop detail")

func roof_lights(city:Node3D)->void:
	var island=city.island
	var kit=island.crowns
	var expected:={}
	var found:={}
	var aligned:=true
	var count:=0
	var calls:=0
	for tile:Vector2i in island.plates:
		var slab:Dictionary=island.plates[tile]
		var id:int=kit.family(tile,slab.style,slab.floors*3.08)
		if id<0:continue
		var key:StringName=kit.TYPES[id]
		expected[key]=expected.get(key,0)+1
		var shape:ArrayMesh=kit.shapes[key]
		var bounds:=shape.get_aabb()
		aligned=aligned and bounds.position.x>=-4. and bounds.end.x<=4. and bounds.position.z>=-4. and bounds.end.z<=4.
		aligned=aligned and absf(bounds.position.y)<.01 and bounds.end.y>6.
		var counts:PackedInt32Array=shape.get_meta("indices")
		aligned=aligned and counts.size()==3 and counts[0]>counts[1] and counts[1]>counts[2]
		aligned=aligned and counts[2]<=1800 and slab.tower and slab.style>0
	for batch:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		if not kit.shapes.has(batch.name):continue
		var data:=batch.multimesh
		aligned=aligned and data.mesh==kit.shapes[batch.name] and batch.material_override==kit.finish
		aligned=aligned and data.use_custom_data and is_zero_approx(batch.visibility_range_end)
		var pages:=kit.finish.get_shader_parameter("sky_lamps") as Texture2DArray
		aligned=aligned and pages!=null and pages.get_layers()==kit.TYPES.size()*4 and pages.has_mipmaps()
		found[batch.name]=found.get(batch.name,0)+data.instance_count
		count+=data.instance_count
		calls+=1
	print("DATA crown distribution ",found," instances ",count," batches ",calls)
	check(aligned and count>40 and calls<count and expected.size()==kit.TYPES.size() and expected==found and found==kit.counts,
		"Matched, continuously visible Blender crowns fit the parapets for every design")
	var secondary:=0
	for style:StringName in [&"CopperLantern",&"SkyTable",&"RelayHouse",&"Orangery"]:
		secondary+=found.get(style,0)
	check(secondary==40 and count-secondary==121,"Forty planted, copper, dining or equipment roofs and all 121 existing silhouettes")
	check(found.get(&"TheDraft")==1 and found.get(&"SilverCrest")==1
		and kit.TYPES[kit.family(kit.STATION,2,29*3.08)]==&"TheDraft"
		and kit.TYPES[kit.family(kit.CREST,2,28*3.08)]==&"SilverCrest",
		"The Draft and Silver Crest each occupy exactly one skyline address")

class FramePositions:
	var pieces:=[]
	func _instance(kind:StringName,p:Vector3,s:Vector3,light:Color,yaw:float)->void:
		pieces.append([kind,Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(s),p),light])

func penthouses(city:Node3D)->void:
	var land:RefCounted=city.island
	var counts:={}
	var calls:=0
	var matched:=true
	for key:StringName in land.PENTHOUSES:
		var mesh:ArrayMesh=land.PENTHOUSES[key]
		var levels:PackedInt32Array=mesh.get_meta("indices")
		matched=matched and levels[0]>levels[1] and levels[1]>levels[2] and levels[2]<1800
		var bounds:=mesh.get_aabb()
		matched=matched and bounds.position.y>-.025 and bounds.position.y<.025
		var height:float={&"CascadeVent":4.65,&"BeaconRoom":4.485,&"RadioShaft":10.16}[key]
		matched=matched and absf(height-bounds.end.y)<.072
		counts[key]=0
	for part:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		if part.name not in counts:continue
		matched=matched and part.material_override==land.mechanical and part.multimesh.mesh==land.PENTHOUSES[part.name]
		matched=matched and is_zero_approx(part.visibility_range_end) and part.multimesh.use_custom_data
		calls+=1
		counts[part.name]+=part.multimesh.instance_count
	print("DATA mechanical roofs ",counts," batches ",calls)
	check(matched and calls<30 and counts=={&"BeaconRoom":66,&"CascadeVent":25,&"RadioShaft":44},
		"Screened mechanical rooms fit their original equipment and aerial heights")

func construction(city:Node3D)->void:
	var island=city.island
	var expected:={}
	var counts:={}
	var fits:=true
	for tile:Vector2i in island.WORKS:
		var key:StringName=island.WORKS[tile][0]
		expected[key]=expected.get(key,0)+1
		var slab:Dictionary=island.plates[tile]
		fits=fits and slab.tower and minf(slab.upper.x,slab.upper.z)>=9.32
		fits=fits and island.crowns.family(tile,slab.style,slab.floors*3.08)<0
	for batch:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		if not island.LIFTS.has(batch.name):continue
		var data:=batch.multimesh
		counts[batch.name]=counts.get(batch.name,0)+data.instance_count
		fits=fits and data.mesh==island.LIFTS[batch.name] and batch.material_override==island.lift_finish
		fits=fits and data.use_custom_data and batch.visibility_range_end==.0
		var sizes:PackedInt32Array=data.mesh.get_meta("indices")
		fits=fits and sizes.size()==3 and sizes[0]>sizes[1] and sizes[1]>sizes[2] and sizes[2]<9000
		var box:=data.mesh.get_aabb()
		fits=fits and box.size.x>37. and box.size.y>37. and box.size.z<9.32
	check(fits and expected==counts and expected.size()==2,"Cranes fit three roof plates and keep the mast and jib at distance")

func tower_members(city:Node3D)->void:
	var kit=city.island.frames
	var test_kit:=preload("res://scripts/tower_frames.gd").new()
	var batches:={}
	var good:=true
	var landed:=true
	var levels:=0
	var count:=0
	var calls:=0
	var far_indices:=0
	for tile:Vector2i in city.island.plates:
		var p:Dictionary=city.island.plates[tile]
		var installed:bool=p.framing>=0
		good=good and installed==(p.style==2 and p.floors>=11)
		if not installed:continue
		levels+=1
		var placements:=FramePositions.new()
		test_kit.fit(placements,tile,p,p.framing,.7)
		var low:Vector3=p.base
		var high:float=p.floors*3.08
		var seam:float=p.podium*3.08
		for member in placements.pieces:
			var key:StringName=member[0]
			var t:Transform3D=member[1]
			var bounds:AABB=t*kit.shapes[key].get_aabb()
			var y:float=t.origin.y-low.y
			var top:float=bounds.end.y-low.y
			var bottom:float=bounds.position.y-low.y
			landed=landed and bottom>3.21 and top<high+.01 and t.basis.determinant()>0.
			landed=landed and member[2].is_equal_approx(city.island.crowns.light_color(tile,.7))
			var upstairs:=y>seam+.1
			var half:Vector3=(p.upper if upstairs else p.size)*.5
			var center:Vector3=p.base+(p.setback if upstairs else Vector3.ZERO)
			var foot:Vector3=(t.origin-center).abs()
			if key==&"Spandrel":
				landed=landed and absf(y/3.08-roundf(y/3.08))<.001 and foot.x<.01 and foot.z<.01
				landed=landed and bounds.size.x>half.x*2. and bounds.size.z>half.z*2.
			else:
				landed=landed and (top<seam+.01 or bottom>seam-.01)
				if key in [&"FlutedPier",&"SteelWing"]:
					landed=landed and absf(foot.x-half.x)<.01 and absf(foot.z-half.z)<.01
				elif key==&"Diagrid":
					var dir:int=city.island.upper_floors.facing(tile)
					var front:=Vector3.BACK.rotated(Vector3.UP,dir*PI*.5)
					landed=landed and absf(front.dot(t.basis.z))<.01 and absf(bounds.size.y-12.32)<.05
				elif key==&"LiftSpine":
					landed=landed and absf(foot.z-half.z)<.01 and foot.x<half.x and top-bottom<15.41
	for batch:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		if not kit.shapes.has(batch.name):continue
		var draw:=batch.multimesh
		good=good and draw.mesh==kit.shapes[batch.name] and batch.material_override==kit.finish
		good=good and draw.use_custom_data and batch.visibility_range_end==0.
		good=good and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batches[batch.name]=batches.get(batch.name,0)+draw.instance_count
		count+=draw.instance_count
		calls+=1
	for key:StringName in kit.KINDS:
		var indices:PackedInt32Array=kit.shapes[key].get_meta("indices")
		good=good and indices.size()==3 and indices[0]>indices[1] and indices[1]>indices[2]
		far_indices+=indices[2]*kit.counts[key]
	print("DATA office structures ",batches," on ",levels," buildings, ",calls," batches, ",far_indices/3," distant triangles")
	check(landed and levels>65 and count>levels,"Steelwork fits the wings, ledges, corners and setbacks above shop ceilings")
	check(good and batches==kit.counts and batches==test_kit.counts and calls<=58 and far_indices<900000,
		"Five tiered frame assemblies keep lights and silhouettes in shared skyline batches")

func gardens(city:Node3D)->void:
	var street:={}
	var crowns:={}
	var plantings:={}
	var beds_valid:=true
	for part:MeshInstance3D in city.find_children("*","MeshInstance3D",true,false):
		if not part.mesh is ArrayMesh:continue
		if part.material_override==city.seaside._foliage and part.mesh in city.seaside._plants:
			plantings[part.mesh]=true
			var levels:PackedInt32Array=part.mesh.get_meta("indices")
			beds_valid=beds_valid and levels.size()==4 and levels[0]>levels[1] and levels[1]>levels[2] and levels[2]>levels[3]
			beds_valid=beds_valid and part.custom_aabb.encloses(part.mesh.get_aabb()) and part.visibility_range_end==58.
		var trunk:int=city.leaves.trunks.find(part.mesh)
		var crown:int=city.leaves.crowns.find(part.mesh)
		if trunk>=0 and part.material_override==city.bark:
			street[part.global_transform]=trunk
		if crown>=0 and crown<3 and part.material_override==city.leaves.finishes[crown]:
			crowns[part.global_transform]=crown
	check(plantings.size()==6 and beds_valid,"Six street borders have four detail levels and retain their wind bounds")
	check(street==crowns and street.size()>=75,"Tree trunks and crowns have matching roots, scale and rotation")
	var gardens_ok:=true
	var outside:=0
	for bark:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("Trunks","MultiMeshInstance3D",true,false):
		var leaves:=bark.get_parent().get_node_or_null("GardenTree") as MultiMeshInstance3D
		gardens_ok=gardens_ok and leaves!=null and leaves.multimesh.mesh==city.leaves.crowns[3]
		gardens_ok=gardens_ok and bark.multimesh.mesh==city.leaves.trunks[3] and bark.material_override==city.bark
		gardens_ok=gardens_ok and leaves.multimesh.instance_count==bark.multimesh.instance_count
		outside+=bark.multimesh.instance_count
	check(gardens_ok and outside>=150,"Each backyard sector has a crown for every planted trunk")
	var flowers:={}
	var stems:=0
	for bed:MultiMeshInstance3D in city.garden_flower_beds:
		var kind:int=city.seaside.wildflowers.find(bed.multimesh.mesh)
		if kind>=0 and bed.multimesh.use_custom_data and bed.multimesh.use_colors and bed.material_override==city.seaside._foliage:
			flowers[kind]=true
			stems+=bed.multimesh.instance_count
	print("DATA gardens ",street.size()," street, ",outside," backyards, ",stems," flowers")
	check(flowers.size()==3 and stems==288,"Marigolds, lavender and poppies keep all 16 beds of 18 plants")

func back_streets(city:Node3D)->void:
	var land:RefCounted=city.island
	var kinds:=PackedInt32Array([0,0,0])
	var good:=true
	var safe:=true
	var loads:=Vector3i.ZERO
	var packed:=true
	for block:Vector2i in land.courts.blocks:
		var style:int=land.courts.blocks[block]
		kinds[style]+=1
		# All four addresses share a pavement style. Palm heights and
		# coordinates occupy a separate part of the same grid cell.
		for corner in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,-Vector2i.ONE]:
			var cell:Vector2i=block*2+corner
			var tree:Color=land.grid.get_pixel(cell.x+48,cell.y+240)
			var tag:=roundi((tree.a-floorf(tree.a))*64.)
			if tag!=land.courts.deliveries.get(cell,0):packed=false
			if tag>=4:
				loads.x+=1
				if tag>=8 and tag<12:loads.y+=1
				if tag>=12:loads.z+=1
				if tag>=8:
					var basis:=Basis(Vector3.UP,PI*.5*(tag%4))
					var bounds:Rect2=land.lots[cell]
					var depth:=bounds.size[1-tag%2]*.5+.062
					var base:=Vector3(bounds.get_center().x,0.,bounds.get_center().y)+basis.z*depth
					var at:=base+basis*(Vector3(-4.485,0,.883) if tag<12 else Vector3(-1.78,0,.964))
					if city.clear_at(at,.14):packed=false
			if floori(tree.a)!=2+style or not land.lots.has(cell) or land.suburbs.houses.has(cell):good=false
			if tree.b>.0 and (not land.palms.has(cell) or not Vector2(tree.r,tree.g).is_equal_approx(land.palms[cell])):good=false
		var p:=Vector3(block.x,0,block.y)*46.
		if city.foot_surface(p)!=(2 if city.wet else 0):good=false
		for arm:Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
			for k in 6:
				if not city.clear_at(p+arm*float(k*3),1.24):safe=false
	print("Courts ",kinds," receiving ",loads)
	check(packed and loads.x>60 and loads.y>12 and loads.z>14,"Dock contacts, bins and freight use matching placements in the map and collision grid")
	check(good and kinds[0]>40 and kinds[1]>40 and kinds[2]>40,"Service lanes, brick courts and galleries match commercial blocks")
	check(safe,"Open cross streets through all four arms")

func landform(city:Node3D)->void:
	var sections:=0
	var triangles:=0
	var area:=.0
	var valid:=true
	var hill_samples:Dictionary={}
	for patch:Node3D in city.get_node("GulfOfGas").get_children():
		if not patch is MeshInstance3D or patch.material_override!=city.outer_terrain:continue
		sections+=1
		var a=patch.mesh.surface_get_arrays(0)
		var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		triangles+=index.size()/3
		for v:Vector3 in p:
			if v.y>.0:hill_samples[v]=true
			if absf(v.y-Relief.ground(v))>.0001:valid=false
		for i in range(0,index.size(),3):
			var pt:=p[index[i]]
			var projected:=-(p[index[i+1]]-pt).cross(p[index[i+2]]-pt).y*.5
			if projected<=.0:valid=false
			area+=projected
	check(sections==24 and triangles<200000,"Terrain sections simplify flat patches")
	check(valid and hill_samples.size()==71171 and absf(area-5800.*5800.)<.1,"Keep every hill sample and cover the continuous coastal plane")

func apartments(world:RefCounted,book:RefCounted)->void:
	var usage:Image=world.floor_map(book)
	var active:Texture2D=world._elements.get_shader_parameter("occupancy")
	var cloth:Texture2DArray=world._elements.get_shader_parameter("drapery")
	var ok:=active.get_size()==Vector2(96,96) and cloth==preload("res://assets/detail/drapery.res")
	var counts:=PackedInt32Array()
	counts.resize(8)
	var occupied:={}
	for item:Dictionary in book.fronts:
		if item.trade!="Apartment" and item.zone!="office":continue
		var key:Vector2i=book.grid(item.step)
		var index:=posmod(item.id,4)+(4 if item.zone=="office" else 0)
		counts[index]+=1
		occupied[key]=index+1
		ok=ok and world.plates.has(key) and book.grid(world.plates[key].base)==key
	for y in 96:
		for x in 96:
			var tile:=Vector2i(x-48,y-48)
			ok=ok and roundi(usage.get_pixel(x,y).r*255.)==occupied.get(tile,0)
	print("DATA occupancy ",counts)
	check(ok and counts==PackedInt32Array([241,251,290,288,186,189,174,153]) and occupied.size()==1772,
		"Ground-floor rooms match the directory at 1,070 apartments and 702 offices")

func reflected_shops(city:Node3D)->void:
	var album:=preload("res://scripts/reflected_shops.gd").FACES
	var places:PackedVector2Array=album.get_meta("places")
	var deli:Vector4=album.get_meta("deli")
	var ok:bool=places.size()==city.shops_open.size()+city.other_shops.size() and places.size()==95
	var unique:={}
	for shop:Dictionary in city.shops_open+city.other_shops:
		var step:Vector3=shop.lot.position
		var cell:=(Vector2(step.x,step.z)/23.).floor()
		var i:=places.find(cell)
		if i<0 or unique.has(cell):
			ok=false
			continue
		unique[cell]=true
		var levels:Color=city.island.grid.get_pixelv(Vector2i(cell)+Vector2i(48,432))
		if shop.get("kind")=="deli":
			ok=ok and i+1==places.size() and levels.g>.0 and levels.a>0.
			ok=ok and deli.is_equal_approx(Vector4(step.x,step.z,shop.normal.x,shop.normal.z))
		else:
			ok=ok and levels.g==.0 and levels.a==-1.-i
	check(ok,"Every city shop maps to its own four elevations without displacing the deli's tower")

func reflected_floors(world:RefCounted)->void:
	var ok:=true
	var offices:=0
	var setbacks:=0
	for key:Vector2i in world.plates:
		var k:=key+Vector2i(48,48)
		var box:Color=world.grid.get_pixel(k.x,k.y+288)
		var profile:Color=world.grid.get_pixel(k.x,k.y+384)
		var roof:float=world.grid.get_pixel(k.x,k.y+96).r
		var lot:Dictionary=world.plates[key]
		var center:Vector3=lot.base+lot.setback
		var half:Vector3=lot.upper*.5
		ok=ok and absf(box.r-center.x+half.x)<.001 and absf(box.b-center.x-half.x)<.001
		ok=ok and absf(box.g-center.z+half.z)<.001 and absf(box.a-center.z-half.z)<.001
		ok=ok and absf(profile.r-lot.base.y)<.001 and absf(profile.g-lot.podium*3.08)<.001
		ok=ok and absf(profile.r+profile.a*3.08-roof)<.001 and roundi(profile.b)==lot.style+1
		if profile.b>2.5:offices+=1
		if profile.g>.0:setbacks+=1
	print("Reflections ",world.plates.size()," floor plans, ",setbacks," setbacks, ",offices," offices")
	check(ok and offices>100 and setbacks>50,"All reflection volumes match the tower mesh and its floor addresses")

func test() -> void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var city:=g.city
	var world:=city.island
	var loop:PackedVector2Array=world.loop
	print("Coast ",loop.size()," points, ",world.lots.size()," buildings, ",world.palms.size()," palms")
	var lawn := city.get_node_or_null("GulfOfGas/ParkLawns/Lawn_-3_0") as MultiMeshInstance3D
	check(lawn != null and lawn.multimesh.instance_count == 200 and lawn.visibility_range_end <= 60.,
		"Gasworks grass covers both strips and skips the central road")
	apartments(world,g.stores.registry)
	upper_facades(city)
	roof_lights(city)
	construction(city)
	tower_members(city)
	penthouses(city)
	check(preload("res://tests/house_fronts.gd").verify(city,g.stores.registry),"House batches have matching shadow meshes, fans and directory numbers")
	gardens(city)
	back_streets(city)
	landform(city)
	check(world.lots.size()>2000 and world.palms.size()>1000,"New districts have buildings and trees")
	check(world.traced and world.atlas.get_size()==Vector2(96,480),"Ray tracing has a floating-point island acceleration grid")
	reflected_floors(world)
	reflected_shops(city)
	var valid:=true
	for key:Vector2i in world.lots:
		var rect:Rect2=world.lots[key]
		var c:=rect.get_center()
		var proxy:Color=world.grid.get_pixel(key.x+48,key.y+48)
		if city.clear_at(Vector3(c.x,0,c.y),0.42) or absf(proxy.r-rect.position.x)>0.005 or absf(proxy.a-rect.end.y)>0.005: valid=false
	check(valid,"Outer building collision agrees with every reflection proxy")
	var key_event:=InputEventKey.new()
	key_event.keycode=KEY_F4
	key_event.pressed=true
	g._unhandled_input(key_event)
	check(not g.running,"F4 cannot bypass the campaign")
	g._start_island()
	check(g.current_car==g.cars[0] and not g.player.visible and g.coastal_drive,"Island Drive starts behind the wheel")
	var start:Vector3=g.current_car.position
	check(start.x>680.0 and absf(world.inland(Vector2(start.x,start.z))-37.35)<0.04,"Player starts on the east coastal lane")
	var length:=0.0
	var blocked:=0
	var area:=0.0
	for i in loop.size():
		var a:=loop[i]
		var b:=loop[(i+1)%loop.size()]
		area+=world.coast[i].cross(world.coast[(i+1)%loop.size()])*0.5
		length+=a.distance_to(b)
		for n in 16:
			var p:Vector2=world.shore(TAU*(i+n/16.0)/loop.size(),39.0)
			if not city.clear_at(Vector3(p.x,0,p.y),1.25):
				blocked+=1
				if blocked<4: print("Blocked ",p)
	print("Area ",area," square metres, loop ",length," m. Blocked ",blocked)
	check(blocked==0 and length>4000.0,"All 6144 samples on the coastal road have driving clearance")
	check(area>1500000.0,"Island covers over 1.5 square kilometres")
	check(not city.clear_at(Vector3(1090,0,0),0.42),"Open ocean has a travel boundary")
	for cardinal:int in [0,96,192,288]:
		var p:=loop[cardinal]
		var target:=Vector3(p.x,0,p.y)
		var now:=Time.get_ticks_msec()
		g.destination_map._set_pin("Coast",target)
		g.destination_map.refresh_route(Vector3(0,0,-23))
		print(cardinal, " path ",g.destination_map.route.size(), " points, ",Time.get_ticks_msec()-now," ms")
		check(g.destination_map.route.size()>=2 and not g.destination_map.route_is_partial(),"Road directions from downtown to coast %d"%cardinal)
	waterfront(g)
	g.destination_map._set_pin("", Vector3.INF)
	g.current_car.set_meta("speed",12.0)
	for i in loop.size()+1:
		var p:=loop[posmod(-i,loop.size())]
		g.current_car.position=Vector3(p.x,0,p.y)
		g._coast_step(0.25)
	check(not g.coastal_drive and g.score>=6000,"Drive a complete ordered lap past every coastal gate")
	check(g.coast_clock.open(),"The complete lap presents sector results")
	var resume:=InputEventJoypadButton.new()
	resume.button_index=JOY_BUTTON_B
	resume.pressed=true
	root.push_input(resume)
	check(not g.coast_clock.open() and g.game_interface.gameplay.visible,"Circle dismisses results and returns control")
	preload("res://tests/riverside.gd").exercise(g,check)
	preload("res://tests/frontages.gd").exercise(g,check)
	hills(g)
	world.set_tracing(false)
	check(not world.traced,"Shader tracing can be switched off")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	if failures==0: print("PASS island")
	quit(failures)

func waterfront(g:Node3D) -> void:
	var world:RefCounted=g.city.island
	var good:bool=world.river.decks.size()==17
	check(preload("res://tests/shoreline.gd").verify(g.city),"River walls, railings, shadows and mooring lines at all 14 berths")
	check(preload("res://tests/river_spans.gd").verify(g.city),"Bridge assemblies, lamps, trusses and shadows on all 17 decks")
	var empty:Array[Node3D]=[]
	for z:float in world.river.decks:
		var prior:=Vector3(118,0,z)
		for i in 81:
			var x:=118+i*.5
			var road:=River.coast_z(x,z>0) if absf(z)>590.0 else z
			var sample:=Vector3(x,0,road)
			var yaw:=-PI*.5-(atan(.121 if z>0 else .20) if absf(z)>590.0 else .0)
			if i and not g.city.car_fits(sample,yaw,empty,g.current_car,prior):
				print("Bridge obstruction ",sample)
				good=false
				break
			prior=sample
	check(good,"The full swept car footprint clears all 17 river crossings")
	var blocked:=true
	for z in range(-612,610,3):
		var mid:=Vector2(River.center(z),z)
		if River.crossing(mid)>0 and g.city.clear_at(Vector3(mid.x,0,z),.42): blocked=false
	check(blocked,"The river blocks pedestrians between decks")
	check(not g.city.clear_at(Vector3(123,0,6.2),.42) and not g.city.clear_at(Vector3(127.2,0,5.35),.42),"Bridge rail and tower foot collisions")
	var routes:Control=g.destination_map
	for target in [Vector3(138,0,0),Vector3(174.8,0,46),Vector3(230,0,46),Vector3(-414,0,-69)]:
		routes._set_pin("Test",target)
		routes.refresh_route(Vector3(0,0,-23))
		check(routes.route.size()>=2 and not routes.route_is_partial(),"Complete driving directions to "+str(target))
	routes._set_pin("Over the river",Vector3(161,0,23))
	routes.refresh_route(Vector3(115,0,23))
	check(routes.route.size()>2 and not routes.route_is_partial(),"A route starting at the quay uses a bridge detour")

	routes._set_pin("Long through road",Vector3(-414,0,-69))
	var cold:int=routes.plans
	for i in 160:
		var at:=Vector3(77.-i*.5,0.,-69.+sin(i*.033))
		routes.guidance(at)
	check(routes.plans==cold+1 and routes.route.size()>2 and routes.route[1].distance_to(routes.route[0])<42.,"Long straights reuse their route while the driver changes lanes")
	routes.refresh_route(Vector3(0,0,-23))
	check(routes.plans==cold+2 and routes.route[0]==Vector2(0,-23) and not routes.route_is_partial(),"Rejoin from a parallel road after a missed turn")

# Compare every tile boundary and interior sample to the original
# all-ridge equations. Near a seam the gradients must match as well.
func exact_hills() -> bool:
	for x in range(-16,16):
		for z in range(-12,12):
			for offset:Vector2 in [Vector2.ZERO, Vector2(-.01,.01), Vector2(.01,-.01), Vector2(32.,32.)]:
				var p:=Vector2(x,z)*Relief.TILE+offset
				var height:=0.
				var slope:=Vector2.ZERO
				for i in Relief.RIDGES.size():
					var h:Vector4=Relief.RIDGES[i]
					var u:=(p.x-h.x)/h.z
					var v:=(p.y-h.y)/h.w
					var f:=1.-u*u-v*v
					if f>0.:
						height+=Relief.RISE[i]*f*f
						slope-=4.*Relief.RISE[i]*f*Vector2(u/h.z,v/h.w)
				if Relief.altitude(p)!=height or Relief.gradient(p)!=slope:
					print("Terrain mismatch at ",p)
					return false
	return true

func hills(g:Node3D) -> void:
	check(exact_hills(),"Indexed heights and slopes match full ridge sums at 3,072 locations")
	var peaks:=true
	for i in Relief.RIDGES.size():
		var h:Vector4=Relief.RIDGES[i]
		var p:=Vector2(h.x,h.y)
		if Relief.altitude(p)<Relief.RISE[i]-.001:peaks=false
	check(peaks and Relief.altitude(Vector2.ZERO)==0.,"Five hills rise above a level downtown")
	var car:Node3D=g.current_car
	var start:=Vector3(-290,0,-69)
	var speeds:=[]
	for heading in [PI*.5,-PI*.5]:
		car.position=start
		car.rotation=Vector3(0,heading,0)
		car.set_meta("speed",12.)
		var drive:=preload("res://scripts/driving_dynamics.gd").new()
		drive.drive(g,car,[],.35)
		speeds.append(drive.speed)
	check(speeds[1]>speeds[0]+.8,"The same car coasts faster downhill than uphill")
	g.keys=[KEY_W]
	car.set_meta("speed",9.)
	for i in 13:g._process(1./30.)
	var rise:=Relief.ground(car.position)
	var grad:=Relief.gradient(Vector2(car.position.x,car.position.z))
	var up:=Vector3(-grad.x,1.,-grad.y).normalized()
	check(absf(car.position.y-rise)<.06 and absf(g.player.position.y-rise)<.06 and rise>14.0,"No height drift between the driver, car and road")
	var matching:=true
	for i in 16:
		var basis:=Relief.tangent(TAU*i/16.,grad)
		if basis.y.dot(up)<.99999:matching=false
	check(matching,"Pitch and bank match the same grade in all sixteen headings")
	check(car.basis.y.dot(up)>.999 and g.camera.position.y>Relief.ground(g.camera.position)+1.,"Chassis follows the road normal and the camera clears the slope")
	car.set_meta("speed",0.)
	g.keys=[]
	g.interact()
	check(g.current_car==null and absf(g.player.position.y-Relief.ground(g.player.position))<.03,"Exiting a car on a slope lands on the sidewalk")
	g.toot()
	g._process(1./30.)
	check(not g.clouds.is_empty() and absf(g.clouds.back().position.y-Relief.ground(g.clouds.back().position))<1.5,"Gas on a hill rises from the player")
	g.interact()
	check(g.current_car==car,"The driver can return to a parked car on a slope")
	g.terrain.begin_step()
	check(absf(car.position.y)<.06 and absf(car.rotation.x)+absf(car.rotation.z)<.001,"Next driving step starts with a clean pose")

