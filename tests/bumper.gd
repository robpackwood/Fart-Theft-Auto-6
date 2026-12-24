extends SceneTree

const Impact:=preload("res://scripts/impact_response.gd")
const Handling:=preload("res://scripts/driving_dynamics.gd")
const Driver:=preload("res://tests/test_driver.gd")
var failed:=false
var cases:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func response()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=89614
	const GRIP:=.21
	for i in 4096:
		var m:=rng.randf_range(1100.,2430.)
		var other:=rng.randf_range(1100.,2430.)
		var a:=Vector3(rng.randf_range(-1.,1.),0.,rng.randf_range(-2.25,2.25))
		var b:=Vector3(rng.randf_range(-1.,1.),0.,rng.randf_range(-2.25,2.25))
		var n:=Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(-PI,PI))
		var ia:=Impact.inverse_inertia(rng.randf_range(2.22,3.1))
		var ib:=Impact.inverse_inertia(rng.randf_range(2.22,3.1))
		var va:=Vector3(rng.randf_range(-29.,29.),.0,rng.randf_range(-29.,29.))
		var vb:=Vector3(rng.randf_range(-16.,16.),.0,rng.randf_range(-16.,16.))
		var wa:=rng.randf_range(-1.9,1.9)
		var wb:=rng.randf_range(-1.9,1.9)
		var relative:=Impact.point_velocity(va,wa,a)-Impact.point_velocity(vb,wb,b)
		var normal_speed:=relative.dot(n)
		var impulse:=Impact.impulse(n,relative,a,b,ia,ib,m/other,.16,GRIP)
		if normal_speed>=-.0001:
			check(impulse==Vector3.ZERO,"Separating bodies have no second impact")
			continue
		cases+=1
		var recoil:=Impact.impulse(-n,-relative,b,a,ib,ia,other/m,.16,GRIP)
		var pressure:=impulse.dot(n)
		var before:=m*(va.length_squared()+wa*wa/ia)+other*(vb.length_squared()+wb*wb/ib)
		va+=impulse
		vb+=recoil
		wa+=a.cross(impulse).y*ia
		wb+=b.cross(recoil).y*ib
		var after:=m*(va.length_squared()+wa*wa/ia)+other*(vb.length_squared()+wb*wb/ib)
		var release:=Impact.point_velocity(va,wa,a)-Impact.point_velocity(vb,wb,b)
		check(after<=before+.5,"No added kinetic energy on impact %d"%i)
		check(absf(release.dot(n)+.16*normal_speed)<.00006,"Rebound velocity at the contact point %d"%i)
		check(pressure>.0 and impulse.slide(n).length()<pressure*GRIP+.00002,"Friction within bounds")
		check((impulse*m+recoil*other).length()<.035,"Momentum transfer is reciprocal")
		if failed:break
	check(cases>1900,"Exercise enough closing contacts")
	print("Compared ",cases," approaching pairs")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	response()
	if failed:
		quit(1)
		return

	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	for pedestrian in g.people:pedestrian.position=Vector3(43,0,41)
	var a:=g.make_car(Vector3.ZERO,Color("5677bd"),false,0)
	var b:=g.make_car(Vector3.ZERO,Color("923719"),false,0)
	g.current_car=a
	g.vehicle_obstacles.assign([a,b])
	var none:Array[Node3D]=[]
	var mirror:={}
	for hz:float in [20.,60.,144.]:
		for offset:float in [.0,-.8,.8,-1.36,1.36]:
			for rolling in [false,true]:
				g.vehicle_effects.release_driver(a)
				g.vehicle_effects._finish_jolt(b)
				g.pushes.reset(b)
				var va:=20. if rolling else 10.
				var vb:=16. if rolling else .0
				a.transform=Transform3D.IDENTITY
				b.transform=Transform3D(Basis.IDENTITY,Vector3(offset,0.,-4.94))
				b.set_meta("wake_velocity",Vector3.FORWARD*vb)
				a.set_meta("speed",va)
				var drive:=g.vehicle_effects.control(a)
				var peak:=.0
				var hits:=0
				var dt:=1./hz
				for i in roundi(hz*.38):
					if i>0:
						g.pushes.step(g,dt)
						b.position.z-=vb*dt
						b.set_meta("wake_velocity",Vector3.FORWARD*vb+b.get_meta("collision_kick"))
					drive.drive(g,a,none,dt)
					if drive.hardest>1.:
						hits+=1
					peak=maxf(peak,absf(drive.yaw_rate))
				var result:=Vector4(drive.speed,peak,a.rotation.y,b.rotation.y)
				check(hits==1,"Impulse counted once across substeps")
				if rolling:
					check(drive.speed>14.5 and drive.speed<17.5,"A tap in moving traffic keeps its forward motion")
				else:
					check(drive.speed>2.2 and drive.speed<5.7,"An impact gives energy to a parked car")
				if offset==.0:
					check(peak<.001 and absf(b.rotation.y)<.0001,"Centred bumper contact")
				else:
					var key:=Vector3(hz,absf(offset),float(rolling))
					if offset<.0:mirror[key]=result
					else:
						var reflected:=result*Vector4(1.,1.,-1.,-1.)
						check(reflected.distance_to(mirror[key])<.003,"Equal response from both sides")
				print("PROFILE ",int(hz)," x ",offset," rolling ",int(rolling)," speed %.3f peak %.3f arc %.3f spin %.3f hits %d bZ %.3f"%[drive.speed,peak,a.rotation.y,b.rotation.y,hits,b.position.z])
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	if not failed:print("PASS bumper")
	quit(int(failed))
