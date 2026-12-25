extends RefCounted
const Line:=preload("res://scripts/metro_line.gd")

# Cast from simplified geometry in the local frame of the detailed object.
# Only the real renderer retains transforms for a MultiMesh readback.
static func casts(item:GeometryInstance3D,source:ArrayMesh,rendered:bool)->bool:
	if item.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return false
	var shade:=item.get_node_or_null("Shadow") as GeometryInstance3D
	if not shade or shade.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:return false
	if not shade.transform.is_equal_approx(Transform3D.IDENTITY):return false
	var model:ArrayMesh=source.get_meta("caster")
	if model.surface_get_array_index_len(0)!=source.get_meta("indices")[2]:return false
	if item is MeshInstance3D:return shade is MeshInstance3D and shade.mesh==model
	if not shade is MultiMeshInstance3D:return false
	var batch:MultiMesh=item.multimesh
	var shadow:MultiMesh=shade.multimesh
	if shadow.mesh!=model or shadow.instance_count!=batch.instance_count:return false
	if rendered:
		for i in batch.instance_count:
			if not shadow.get_instance_transform(i).is_equal_approx(batch.get_instance_transform(i)):return false
	return true

static func exercise(metro:Node3D,check:Callable)->void:
	var totals:={}
	var pairs:=0
	var fit:=true
	var rendered:=DisplayServer.get_name()!="headless"
	stations(metro,check,rendered)
	for route:Line in metro.tracks:carriages(route,check,rendered)
	var columns:={}
	for point:Vector3 in metro.piers:columns[Vector3i((point*1000.).round())]=true
	for line:Line in metro.tracks:
		var id:=line.id
		var start:=int(Line.ROWS[id][0]/23.)-1
		var last:=int(Line.ROWS[id][-1]/23.)+1
		var occupied:={}
		var required:={}
		var sleepers:={}
		for n in range(start,last+1):
			required[n]=true
			sleepers[n]=true
		var route:Node3D=metro.get_child(id)
		for item:Node in route.get_children():
			if not (item is MultiMeshInstance3D):continue
			if item.material_override!=metro.ironwork:continue
			var batch:MultiMesh=item.multimesh
			var part:ArrayMesh=batch.mesh
			var key:=part.resource_name
			var count:=batch.instance_count
			var stages:PackedInt32Array=part.get_meta("indices")
			fit=fit and metro.VIADUCT.get_meta(key)==part and part.get_surface_count()==1
			fit=fit and stages.size()==3 and stages[2]<stages[1] and stages[1]<stages[0] and stages[2]<=1400
			totals[key]=totals.get(key,0)+count
			if key=="Ties":
				fit=fit and batch.use_colors
				if rendered:fit=fit and absf(batch.get_instance_color(0).a-.25)<.01
				fit=fit and item.visibility_range_end>=128. and item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not item.has_node("Shadow")
			else:
				fit=fit and casts(item,part,rendered)
			if not rendered:continue
			for k in count:
				var pose:=batch.get_instance_transform(k)
				var p:=pose.origin
				var z:=roundi(p.z*100.)
				if key=="Deck" or key=="Ties":
					var span:=roundi(p.z/23.)
					var expected:Dictionary=required if key=="Deck" else sleepers
					fit=fit and pose.is_equal_approx(Transform3D(Basis.IDENTITY,Vector3.BACK*23.*span)) and expected.erase(span)
				elif key=="Windward" or key=="Crosstown":
					fit=fit and key==route.name and p.x*pose.basis.x.x>4.96
					var world:Vector3=line.base*p
					fit=fit and columns.erase(Vector3i((world*1000.).round()))
					occupied[z]=occupied.get(z,0)+1
				else:
					# Sample both top plates after rotating a one-sided crosshead.
					var off:float=-1.5 if key=="Cantilever" else .0
					for side in [-1.,1.]:
						var bearing:=pose*Vector3(off+1.277*side,.012,0.)
						fit=fit and absf(absf(bearing.x)-1.277)<.001 and absf(bearing.y+2.352)<.001
					occupied[z]=occupied.get(z,0)-(1 if key=="Cantilever" else 2)
		if rendered:
			fit=fit and required.is_empty() and sleepers.is_empty() and occupied.size()==last-start
			for tally:int in occupied.values():fit=fit and tally==0
		pairs+=last-start+1
	print("DATA elevated ",totals)
	check.call(totals.get("Deck")==pairs and totals.get("Ties")==pairs,"One track bed and sleeper set per 23 m span")
	check.call(totals.get("Windward",0)+totals.get("Crosstown",0)==112 and metro.piers.size()==112 and
		totals.get("Cantilever")==2 and totals.get("Crosshead")==55,"112 piers and 57 crossheads on the two lines")
	check.call(fit and (not rendered or columns.is_empty()),"Railway geometry follows the supports and both track axes")
	check.call(metro.ironwork.get_shader_parameter("ballast")==preload("res://assets/detail/ballast.res") and
		metro.ironwork.get_shader_parameter("wet")==metro.city.wet,"Railway materials and weather")

static func stations(metro:Node3D,check:Callable,rendered:bool)->void:
	var valid:=true
	var clear:=true
	var lifts:={}
	var platforms:=0
	var places:=0
	var signs:=0
	var guarded:=0
	var frames:=0
	for line:Line in metro.tracks:
		var route:Node3D=metro.get_child(line.id)
		var paint:ShaderMaterial=metro.station_paints[line.id]
		for tower:MeshInstance3D in route.find_children("*Lift","MeshInstance3D",true,false):
			var address:=Vector3i((tower.global_position*100.).round())
			lifts[address]=tower
			valid=valid and tower.material_override==paint and tower.mesh==metro.Kit.STATIONS.get_meta(tower.name) and casts(tower,tower.mesh,rendered)
		for stop:Dictionary in line.stations:
			var platform:Node3D=route.get_node(stop.name)
			var address:=Vector3i((stop.at*100.).round())
			var gate:MeshInstance3D=lifts.get(address)
			if not gate:
				valid=false
				continue
			valid=valid and gate.global_basis.is_equal_approx(platform.global_basis)
			valid=valid and absf(gate.mesh.get_aabb().end.y-Line.HEIGHT[line.id]-3.065)<.004
			var gap:float=stop.z*stop.side
			var door:=platform.to_local(gate.global_position)
			clear=clear and door.is_equal_approx(Vector3(5.166,-stop.y,gap))
			for key in ["Platform","WeatherRoof"]:
				var shape:MeshInstance3D=platform.get_node(key)
				valid=valid and shape.material_override==paint and shape.mesh==metro.Kit.STATIONS.get_meta(key) and casts(shape,shape.mesh,rendered)
			platforms+=1
			var supports:Array[AABB]=[]
			var benches:Array[AABB]=[]
			for key in ["Seats","CanopyPost","StationBoard","Guard"]:
				var group:MultiMeshInstance3D=platform.get_node(key)
				var batch:=group.multimesh
				var model:ArrayMesh=batch.mesh
				valid=valid and group.material_override==paint and model==metro.Kit.STATIONS.get_meta(key)
				valid=valid and model.get_meta("indices").size()==3 and model.get_surface_count()==1
				match key:
					"Seats":places+=4*batch.instance_count
					"CanopyPost":frames+=batch.instance_count
					"StationBoard":signs+=batch.instance_count
					"Guard":guarded+=1
				if not rendered:continue
				for i in batch.instance_count:
					var pose:=batch.get_instance_transform(i)
					var bounds:AABB=pose*model.get_aabb()
					if key=="CanopyPost":supports.append(bounds)
					elif key=="Seats":benches.append(bounds)
					elif key=="Guard":
						var opening:=AABB(Vector3(4.1,.01,gap-1.),Vector3(.5,1.,2.))
						clear=clear and not bounds.intersects(opening)
			for post in supports:
				clear=clear and (post.position.z>gap+1.1 or post.end.z<gap-1.1)
				for bench in benches:clear=clear and not post.intersects(bench)
			var visible:=false
			for label:Label3D in platform.find_children("*","Label3D",true,false):
				if label.text=="EXIT ▼":
					var at:=gate.to_local(label.global_position)
					visible=at.x<-.927 and absf(at.z)<.008 and absf(at.y-stop.y-2.572)<.006
			clear=clear and visible
	check.call(valid and platforms==10 and lifts.size()==10 and guarded==10,"Ten station roofs, guarded platforms and matching lift towers")
	check.call(frames==80 and places==120 and signs==20,"Eighty canopy frames, 120 seats and twenty station signs")
	check.call(clear,"Station supports clear the benches, lift openings and exit signs")

static func carriages(line:Line,check:Callable,rendered:bool)->void:
	var stock:=preload("res://scripts/metro_stock.gd").STOCK
	var counts:={}
	var fit:=true
	for item:MeshInstance3D in line.car.find_children("*","MeshInstance3D",true,false):
		if not item.mesh or not stock.has_meta(item.mesh.resource_name):continue
		var key:=item.mesh.resource_name
		var source:ArrayMesh=stock.get_meta(key)
		if item.mesh!=source:continue
		counts[key]=counts.get(key,0)+1
		var levels:PackedInt32Array=source.get_meta("indices")
		fit=fit and source.get_surface_count()==1 and levels.size()==3 and levels[0]>levels[1] and levels[1]>levels[2]
		if key in ["Ceiling","Bench","Bay"]:
			fit=fit and item.visibility_range_end<=121. and item.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			fit=fit and casts(item,source,rendered)
	var expected:={"Cab":2,"Leaf":12,"Ceiling":3,"Bench":12,"Bogie":6,"Cooler":6,"Bay":12,"Gangway":2}
	check.call(fit and counts==expected,Line.TITLES[line.id]+" complete train kits, LODs and outer shadows")
	# Exercise both platform orientations without changing the timetable.
	var test:=Line.new(line.id)
	test.last=0
	test.car=line.car
	test.doors=line.doors
	test.at=line.at
	test.stations.append({"side":1.})
	for edge:float in [1.,-1.]:
		test.stations[0].side=edge
		check.call(door_cycle(test,edge),Line.TITLES[line.id]+" six plug doors clear the trim and reseal on side "+str(edge))
	line._pose()

static func door_cycle(line:Line,platform:float)->bool:
	var clear:=true
	var moved:=0
	# Sample a complete plug-door cycle, including the initial lift.
	for i in range(81):
		line.opening=1.-absf(1.-i*.025)
		line._pose()
		for leaf:MeshInstance3D in line.doors:
			var lift:=absf(leaf.position.x)-Line.LEAF_X
			var slide:=absf(leaf.position.z-leaf.get_meta("closed"))
			if leaf.position.x*platform<.0 or i==0 or i==80:
				clear=clear and absf(lift)<.0001 and slide<.0001
			elif slide>.0001:
				clear=clear and absf(leaf.position.x)-leaf.mesh.get_aabb().end.x>1.515
				if i==40 and slide>.828:moved+=1
			else:
				clear=clear and lift>.0
	return clear and moved==6
