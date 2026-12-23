extends "res://docs/overnight/streetscape.gd"
var racks:Array[Transform3D]=[]
var roof_example:=Vector3.INF

# The live renderer keeps per-instance transforms that headless does not.
# Check the feet against the actual top faces across all quarters.
func check_all()->Array[Transform3D]:
	var parts:Array[Transform3D]=[]
	var slabs:={}
	var bars:={}
	var districts:=g.city.get_node("GulfOfGas") as Node3D
	for group in districts.get_children():
		for block in group.get_children():
			if not block is MultiMeshInstance3D:continue
			var mesh:=block.multimesh as MultiMesh
			if block.name==&"SolarRacks":
				for j in mesh.instance_count:racks.append(mesh.get_instance_transform(j))
			if block.name==&"AirHandlers":
				if mesh.mesh!=g.city.island.HANDLER or block.material_override!=g.city.office_shell.surface:
					push_error("Mismatched rooftop geometry or material")
					failed=true
				for j in mesh.instance_count:
					parts.append(mesh.get_instance_transform(j))
			if block.name!=&"Trim":continue
			for i in mesh.instance_count:
				var t:=mesh.get_instance_transform(i)
				var dims:=t.basis.get_scale()
				var pos:=t.origin
				var key:=Vector2(pos.x,pos.z)
				if dims.y>3.4 and dims.x<=.25 and dims.z<=.25:
					bars[key]=pos
				if dims.y>1.8 or minf(dims.x,dims.z)<1.26:continue
				if not slabs.has(key):slabs[key]=[]
				slabs[key].append(AABB(pos-dims*.5,dims))
	var seats:=0
	var masts:=0
	var smallest:=1.e5
	var plate:=g.city.island.HANDLER.get_aabb() as AABB
	for t in parts:
		var key:=Vector2(t.origin.x,t.origin.z)
		var cover:=t*plate
		var ok:=false
		for candidate:AABB in slabs.get(key,[]):
			if absf(candidate.end.y-t.origin.y)>.003:continue
			if cover.position.x<candidate.position.x or cover.position.z<candidate.position.z:continue
			if cover.end.x>candidate.end.x or cover.end.z>candidate.end.z:continue
			ok=true
			smallest=minf(smallest,minf(minf(cover.position.x-candidate.position.x,cover.position.z-candidate.position.z),
				minf(candidate.end.x-cover.end.x,candidate.end.z-cover.end.z)))
		if bars.has(key):
			masts+=1
			for pivot:Vector2 in g.city.island.HANDLER.get_meta("motors"):
				if (pivot.length()-.39)*t.basis.x.length()<.158:ok=false
		if ok:seats+=1
		else:print("DATA No support ",t," ",slabs.get(key,[]))
	print("DATA ",parts.size()," handlers, ",seats," seated, ",masts," masts, minimum clearance ",smallest)
	if parts.size()<1200 or seats!=parts.size() or masts<1 or smallest<=0.:
		push_error("Roof equipment check failed")
		failed=true
	var supported:=0
	for t in racks:
		var rack:AABB=t*g.city.island.SOLAR.get_aabb()
		for unit in parts:
			if absf(unit.origin.x-t.origin.x)>.001 or absf(unit.origin.y-t.origin.y)>.002:continue
			if absf(t.origin.z-unit.origin.z)>12.:continue
			if (unit*plate).grow(.12).intersects(rack):continue
			var center:=Vector2(unit.origin.x,unit.origin.z)
			var aligned:=false
			for slab:AABB in slabs.get(center,[]):
				if absf(slab.end.y-t.origin.y)>.002:continue
				aligned=slab.grow(1.).encloses(rack) and slab.position.x<rack.position.x and slab.end.x>rack.end.x and slab.position.z<rack.position.z and slab.end.z>rack.end.z
				if aligned:break
			if aligned:
				if t.origin.z>unit.origin.z and t.origin.length_squared()<roof_example.length_squared():
					roof_example=t.origin
				supported+=1
				break
	print("DATA ",supported," of ",racks.size()," solar racks seated and free of machinery")
	if supported!=racks.size() or supported==0:failed=true
	return parts

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	var parts:Array[Transform3D]=[]
	if "reference" not in requests:parts=check_all()
	var nearest:=INF
	var hero:=Transform3D(Basis.from_scale(Vector3(1.295704,.966165,1.295704)),Vector3(-149.22,36.07,57.22))
	for building in parts:
		var pos:=building.origin
		var delta:=pos.distance_to(Vector3(-174.,16.,54.))+absf(building.basis.x.length()-1.2)*47.
		if delta<nearest:
			nearest=delta
			hero=building
	print("DATA close view ",hero)
	if roof_example.is_finite():
		var at:=roof_example
		await view("solar",at+Vector3(2.93,2.64,4.42),at+Vector3.UP*.43,37.)
		await view("roofdeck",at+Vector3(-6.02,7.73,7.42),at,56.)
	for light in ["","rain","night"]:
		if light=="rain":g.city.toggle_rain(g.camera)
		if light=="night":g.city.change_time()
		var target:=hero*Vector3(.22,.73,-.38)
		await view(light+"plant",hero*Vector3(5.849,4.565,5.528),target,53.)
		await view(light+"fan",hero*Vector3(2.6,3.349,2.178),hero*Vector3(.788,1.6,-.271),55.)
		await view(light+"fascia",hero*Vector3(5.291,.367,4.563),hero*Vector3(3.89,-.068,1.103),34.)
		await view(light+"stack",hero*Vector3(-4.,1.65,3.696),hero*Vector3(-1.481,.814,1.02),41.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS roof supports")
	quit(int(failed))
