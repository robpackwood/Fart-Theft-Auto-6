extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")
const River:=preload("res://scripts/river.gd")
const Walk:=preload("res://scripts/river_walk.gd")
const Shadow:=preload("res://tests/railway.gd")

static func verify(city:Node3D)->bool:
	var river:River=city.island.river
	var walk:Walk=river.walk
	var water:=city.get_node("River")
	var real:=DisplayServer.get_name()!="headless"
	var colours:={}
	var count:={}
	var sites:=walk.sites
	if sites.size()!=14:return false
	for i in sites.size():
		var pair:=water.get_node_or_null("Berth%d"%(i+1)) as Node3D
		if not pair or pair.get_child_count()!=2:return false
		var dock:=pair.get_node_or_null("Landing") as MeshInstance3D
		var boat:=pair.get_node_or_null("Tender") as MeshInstance3D
		if not boat or not dock:return false
		for model:MeshInstance3D in [dock,boat]:
			if model.material_override!=walk.finish or model.mesh!=Walk.KIT.get_meta(model.name):return false
			if model.visibility_range_end!=188.:return false
		var wall:=sites[i]
		var side:=signf(wall.x-River.AXIS)
		if wall.distance_to(river._bank(side,wall.z))>.001:return false
		if River.crossing(Vector2(wall.x,wall.z))<3.5:return false
		var center:=boat.global_position
		if River.water_depth(Vector2(center.x,center.z))<2.71:return false
		if absf(center.y-River.level(center.z))>.001:return false
		if absf(center.distance_to(Vector3(wall.x,center.y,wall.z))-2.91)>.001:return false
		for end in [-2.64,2.64]:
			var knot:=boat.to_global(Vector3(-1.121,.684,end))
			var horn:=dock.to_global(Vector3(.829,.303,end))
			if knot.distance_to(horn)>.0012:return false
		if not real:continue
		if not ObjectValues.read(boat, "afloat") or ObjectValues.read(dock, "afloat"):return false
		colours[ObjectValues.read(boat, "hull_color")]=true
	var covered:={}
	for section in water.get_children():
		if not section.name.begins_with("Quay_"):continue
		for model:MultiMeshInstance3D in section.get_children():
			var key:=String(model.name)
			var mesh:ArrayMesh=Walk.KIT.get_meta(key)
			var batch:=model.multimesh
			if model.material_override!=walk.finish or batch.mesh!=mesh:return false
			count[key]=count.get(key,0)+batch.instance_count
			if key in ["Beacon","Walk"]:
				if not Shadow.casts(model,mesh,real):return false
				var shadow:=model.get_node("Shadow") as MultiMeshInstance3D
				if shadow.material_override!=walk.finish:return false
				if real and (not ObjectValues.read(model, "breakaway") or not ObjectValues.read(shadow, "breakaway")):return false
			if not real:continue
			for j in batch.instance_count:
				var t:=batch.get_instance_transform(j)
				var side:=signf(t.origin.x-River.AXIS)
				if t.basis.determinant()<.999:return false
				if key=="Walk":
					var index:=Vector2i(int(side),roundi(t.origin.z))
					if covered.has(index) or River.crossing(Vector2(t.origin.x,t.origin.z))<.94:return false
					covered[index]=true
					for end in [-1.,1.]:
						var point:=t*Vector3(.0,.0,end)
						if point.distance_to(river._bank(side,point.z))>.001:return false
				else:
					if t.basis.x.x*side>-.95:return false
					if t.origin.distance_to(river._bank(side,t.origin.z))>.001:return false
					for site in sites:
						if t.origin.distance_to(site)<(.77 if key=="Beacon" else 3.45):return false
	print("DATA quay ",count," berths ",sites.size()," paint colours ",colours.size())
	if real and (colours.size()!=3 or covered.size()!=count.Walk):return false
	return count=={"Walk":992,"Beacon":165,"Fender":158,"Steps":16}
