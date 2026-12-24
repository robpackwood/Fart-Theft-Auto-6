extends SceneTree

const Values:=preload("res://scripts/object_values.gd")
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

func exercise(g:Driver,car:Node3D,id:int)->void:
	var saved:=car.transform
	var cab:=car.get_node("Cockpit") as Node3D
	var glass:MeshInstance3D=car.get_meta("cabin_glass")
	var frame:=cab.transform
	var panels:=glass.transform
	var relative:=cab.transform.affine_inverse()*glass.transform
	var rig:=preload("res://scripts/vehicle_suspension.gd").new()
	var dynamics:=preload("res://scripts/chassis_response.gd").new()
	var dt:=1./60.
	car.transform=Transform3D(Basis.IDENTITY,Vector3(2.55,.0,11.6))
	rig.mount(car)
	var smooth:=true
	var overlap:=.0
	var supported:=true
	var previous:=.0
	var step:=.0
	for i in 139:
		var f:=clampf(i/61.,.0,1.)
		car.position.x=lerpf(2.55,3.954,f)
		dynamics.steer_angle=.33
		dynamics.transfer(dt,-10. if i<49 else .0,8.2 if i<41 else .0)
		rig.pose(car,g.city,dynamics,dt,null,null,false)
		smooth=smooth and relative.is_equal_approx(cab.transform.affine_inverse()*glass.transform)
		step=maxf(step,absf(previous-rig.support.pose.x))
		previous=rig.support.pose.x
		for k in 4:
			var tire:=rig.wheels[k]
			var at:=rig.centers[k]
			var nominal:=g.city.tire_rise(car.to_global(at),rig.radii[k])
			var travel:=tire.position.y-rig.hubs[k].y
			if absf(travel-nominal)>.0001:supported=false
			overlap=maxf(overlap,rig.support.compression[k])
	check(supported and overlap<=rig.support.travel+.00001 and rig.support.travel<.99*clearance_for[id],
		"Wheel tracks curb without using all of its physical gap on %d"%id)
	check(smooth and step<.021 and absf(previous-.065)<.001 and rig.support.pose.z>.066,
		"Passenger compartment follows the body on %d"%id)
	car.position=Vector3(-1.85,.0,11.6)
	rig.pose(car,g.city,dynamics,dt,null,null,false)
	check(rig.support.pose.length()<.0005,"Do not carry curb travel over a respawn")
	dynamics.pitch=-.010
	dynamics.bank=-.018
	rig.pose(car,g.city,dynamics,dt,null,null,false)
	for i in 4:
		var patch:Vector2=Values.read(rig.tires[i],"contact_load")
		var expected:=rig.support.compression[i]/rig.support.travel
		check(absf(patch.x-expected)<.013 and patch.y<-.4,"Individual rubber loading %d %d"%[id,i])
	var was_visible:=car.visible
	car.show()
	var shutter:=g.vehicle_effects.shutter
	var eye:=car.global_position+Vector3(-4.,.61,.0)
	dynamics.steer_angle=.0
	dynamics.lockup=1.
	dynamics.travel=24.*dt
	rig.pose(car,g.city,dynamics,dt,null,null,false)
	shutter.count=0
	shutter.record(eye,car,rig)
	check(shutter.count==1,"Rear-wheel lock keeps one visible moving rim %d"%id)
	dynamics.lockup=.0
	dynamics.travel=-24.*dt
	rig.pose(car,g.city,dynamics,dt,null,null,false)
	shutter.count=0
	shutter.record(eye,car,rig)
	check(shutter.count==2,"Both rolling wheels on near side, reversing %d"%id)
	for k in 4:check(absf(rig.angular_rate[k]*rig.radii[k]-24.)<.001,"Rate from rolling radius")
	rig.settle(car)
	shutter.count=0
	shutter.record(eye,car,rig)
	check(shutter.count==0 and rig.angular_rate==Vector4.ZERO,"Shutter off at rest")
	car.visible=was_visible
	for tire in rig.tires:
		check(Values.read(tire,"contact_load")==Vector2.ZERO,"Restore the stationary tread %d"%id)
	check(cab.transform.is_equal_approx(frame) and glass.transform.is_equal_approx(panels)
		and not car.has_meta("spring_rest"),"Unload and restore the body")
	car.transform=saved

var clearance_for:={}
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
	clearance_for[id]=clearance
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
		exercise(g,car,i)
	check(corners==60,"Swept all four wheel wells on all 15 designs")
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	if not failed:print("PASS wheel_travel")
	quit(int(failed))
