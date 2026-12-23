extends "res://docs/overnight/streetscape.gd"

var fixtures:={}
const SPEEDS:={&"bench":8.5,&"bin":6.26,&"paper_rack":6.31,&"sign":7.83}

func check(ok:bool,summary:String)->void:
	if not ok:
		push_error(summary)
		failed=true

func locate()->void:
	var street:RefCounted=g.city.street_objects
	for cell:Array in street.cells.values():
		for item in cell:
			if item.kind not in SPEEDS:continue
			var p:Vector3=item.home.origin
			if not fixtures.has(item.kind) or p.length()<fixtures[item.kind].home.origin.length():
				fixtures[item.kind]=item
	check(fixtures.size()==4,"Missing furniture")

func hit()->void:
	var car:Node3D=g.cars[0]
	for kind:StringName in fixtures:
		var f=fixtures[kind]
		var origin:Vector3=f.home.origin
		var dir:=Vector3.FORWARD if kind==&"sign" else Vector3.BACK
		car.global_position=origin-dir*2.14
		g.city.street_objects.strike(g,car,f,dir*SPEEDS[kind],false)
		check(f.displaced,"No impact "+kind)
		if f.prompt_at.is_finite():check(not f.prompt.has(f.prompt_at),"Reading spot stayed active")
		if f.label:check(not f.label.visible,"Prompt stayed visible")

func photos(tag:String)->void:
	for kind:StringName in fixtures:
		var f=fixtures[kind]
		var center:Vector3=f.center
		var dist:=2.22 if kind==&"sign" else 1.71 if kind==&"bench" else 1.274
		var offset:=Vector3(.818,.641,1.054)
		if kind==&"sign":offset=Vector3(1.449,.4,.19)
		if kind==&"paper_rack":offset=Vector3(-.47,.513,1.183)
		if tag=="down":offset.y=.246
		await view(tag+String(kind),center+offset*dist,center,44.)

func settled()->void:
	for kind:StringName in fixtures:
		var f=fixtures[kind]
		var floor_y:float=g.city.street_floor(f.center) if g.city.has_method("street_floor") else maxf(.016,g.city.wet_footstep_height(f.center))
		var lowest:=INF
		var count:=0
		var body:=f.root.get_node_or_null("PaintedFrame") as MeshInstance3D
		check(f.asleep and f.displaced,"Failed to settle "+kind)
		if body:
			var data:=body.mesh.surface_get_arrays(0)
			var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var used:={}
			for i in data[Mesh.ARRAY_INDEX]:
				var p:Vector3=body.global_transform*points[i]
				var gap:float=p.y-g.city.street_floor(p)
				lowest=minf(lowest,gap)
				if absf(gap)<.002:used[points[i]]=true
			count=used.size()
			check(absf(lowest)<.0005 and count>=3,"Ground contact "+kind)
		elif "reference" not in requests:
			check(false,"No casting on "+kind)
		print("DATA rest ",kind," at ",f.center," ground ",floor_y," gap ",lowest," contacts ",count)

func run()->void:
	if not setup():return
	for i in 4:await process_frame
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	locate()
	hit()
	for i in 18:g.city.street_objects.advance(g,1./60.)
	await photos("flying")
	for i in 390:g.city.street_objects.advance(g,1./60.)
	settled()
	await photos("down")
	g.camera.position=Vector3(640.,12.,640.)
	g.cars[0].global_position=Vector3(643.,.0,640.)
	for i in 61:g.city.street_objects.advance(g,.1)
	for kind:StringName in fixtures:
		var f=fixtures[kind]
		check(not f.displaced and f.root.global_transform.is_equal_approx(f.home),"Reset "+kind)
		if f.prompt_at.is_finite():check(f.prompt.get(f.prompt_at)==f.text,"Reading spot missing")
		if f.label:check(f.label.visible,"Prompt not restored")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	if not failed:print("PASS fall, settle and reset")
	quit(int(failed))
