extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Fleet:=preload("res://scripts/fleet.gd")
const Door:=preload("res://scripts/coach_door.gd")
var failed:=false
var corners:=0

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)

func _initialize()->void:call_deferred("run")

func inspect(car:Node3D,id:int)->void:
	var src:=Door.sources(car)[0]
	var faces:=Door.rest(car,src)*src.mesh.get_faces()
	var clearance:=1.
	var depth:=.0
	var placement:=.0
	for hub:Node3D in car.get_meta("axles"):
		corners+=1
		var wheel:MeshInstance3D=hub.get_child(0)
		var box:=wheel.transform*wheel.mesh.get_aabb()
		var radius:=float(wheel.get_meta("roll_radius",.38))
		var at:=hub.position+wheel.position
		var contact:=hub.position.y+box.position.y
		depth=maxf(depth,absf(box.size.y*.5-radius))
		placement=maxf(placement,absf(contact))
		var points:=PackedVector3Array()
		for k in range(0,faces.size(),3):
			var a:=faces[k]
			var b:=faces[k+1]
			var c:=faces[k+2]
			if minf(a.x,minf(b.x,c.x))>at.x+.089 or maxf(a.x,maxf(b.x,c.x))<at.x-.089:continue
			if minf(a.z,minf(b.z,c.z))>at.z+radius or maxf(a.z,maxf(b.z,c.z))<at.z-radius:continue
			points.append(a)
			points.append(b)
			points.append(c)
		# Search upward from inside the tire to catch hidden faces in
		# the lowered floor, including the estate's inset wheel offset.
		for x:float in [-.06,.0,.06]:
			for f:float in [-.88,-.68,-.47,-.26,.0,.26,.47,.68,.88]:
				var base:=at+Vector3(x,.0,f*radius)
				var end:=base+Vector3.UP*(radius+.23)
				var top:=at.y+radius*sqrt(1.-f*f)
				for j in range(0,points.size(),3):
					var hit:Variant=Geometry3D.segment_intersects_triangle(base,end,points[j],points[j+1],points[j+2])
					if hit!=null:clearance=minf(clearance,hit.y-top)
	print("Travel %02d, minimum %.1f mm, radius error %.2f mm, road gap %.2f mm"%[id,clearance*1000.,depth*1000.,placement*1000.])
	check(clearance>.034 and clearance<.084,"Wheel travel inside the actual fenders on %02d"%id)
	check(depth<.0025 and placement<=.011,"Rolling radius and street contact on %02d"%id)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var list:={}
	for car in g.vehicle_obstacles:
		var i:=Fleet.design(car)
		if list.has(i):continue
		list[i]=true
		inspect(car,i)
	check(corners==60,"Swept all four wheel wells on all 15 designs")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS wheel_travel")
	quit(int(failed))
