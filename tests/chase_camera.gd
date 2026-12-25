extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
var g:Driver
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,label:String)->void:
	if ok:
		print("OK ",label)
	else:
		failures+=1
		push_error("FAIL "+label)


# Distance approaching a right-hand turn. Two seconds of acceleration,
# one second of cruise and a 1.5 second braking zone ending at 8 m/s.
func drive_sample(car:Node3D,t:float)->void:
	var speed:=.0
	var length_m:=.0
	var heading:=.0
	var rate:=.0
	var pitch:=.0
	var corner:=1.3
	var lane:=1.53
	var radius:=8.*corner/(PI*.5)
	var base:=Vector3(lane,0,lane+radius)
	if t<2.:
		speed=t*13.
		length_m=t*t*6.5
		pitch=.031*smoothstep(.0,.19,t)*(1.-smoothstep(1.85,2.,t))
	elif t<3.:
		speed=26.
		length_m=26.+(t-2.)*26.
	elif t<4.5:
		var u:=t-3.
		speed=26.-u*12.
		length_m=52.+26.*u-6.*u*u
		pitch=-.042*smoothstep(.0,.16,u)*(1.-smoothstep(1.275,1.5,u))
	else:
		speed=8.
		heading=-PI*.5*clampf((t-4.5)/corner,.0,1.)
		rate=-8./radius*smoothstep(4.5,4.62,t)*(1.-smoothstep(5.68,5.8,t))
		base+=Vector3(radius*(1.-cos(heading)),0,radius*sin(heading))
		length_m=77.5
		if t>5.8:
			var u:=t-5.8
			base.x+=8.*u+4.*u*u
			speed+=8.*u
	car.position=base+Vector3.BACK*(77.5-length_m)
	car.rotation=Vector3(0,heading,0)
	car.set_meta("yaw_rate",rate)
	car.set_meta("body_pitch",pitch)
	car.set_meta("body_roll",-rate*.033)
	car.set_meta("side_speed",rate*.58)
	car.set_meta("speed",speed)

func sample(car:Node3D,hz:int)->Array[Vector4]:
	var views:Array[Vector4]=[]
	var max_distance:=.0
	var biggest_yaw_step:=.0
	var last:=Vector3.ZERO
	var dt:=1./hz
	for i in 7*hz+1:
		var t:=i*dt
		drive_sample(car,t)
		g.update_camera(dt if i>0 else 1.)
		var camera:=g.camera
		var here:=car.to_local(camera.position)
		max_distance=maxf(max_distance,here.z)
		var direction:Vector3=-camera.basis.z
		if i>0:biggest_yaw_step=maxf(biggest_yaw_step,last.angle_to(direction)*hz)
		last=direction
		if (i*30)%hz==0:
			views.append(Vector4(here.x,here.y,here.z,camera.fov))
	print("Rate ",hz," Hz   max tail ",max_distance," m   fastest pan ",rad_to_deg(biggest_yaw_step)," deg/s   cruise and apex ",views[75]," ",views[155])
	check(max_distance<8. and rad_to_deg(biggest_yaw_step)<84.,"Limit cruise distance and peak pan speed at %d Hz"%hz)
	return views

func consistency(car:Node3D)->void:
	var reference:=sample(car,120)
	for hz in [30,60]:
		var run_views:=sample(car,hz)
		var offset:=.0
		var zoom:=.0
		for i in reference.size():
			var diff:=reference[i]-run_views[i]
			offset=maxf(offset,Vector3(diff.x,diff.y,diff.z).length())
			zoom=maxf(zoom,absf(diff.w))
		print("Rate ",hz," Hz   maximum camera disagreement ",offset," m   FOV ",zoom," deg")

		check(offset<.01 and zoom<.002,"Chase framing matches 120 Hz to within a centimetre at %d Hz"%hz)

func tick(frames:int)->void:
	for i in frames:g.update_camera(1./60.)

func steering(car:Node3D)->void:
	drive_sample(car,.0)
	car.position=Vector3.ZERO
	g.update_camera(1.)
	var rest:=g.camera.position
	car.set_meta("speed",20.)
	car.set_meta("body_pitch",.038)
	tick(21)
	var load:=g.chase.boom
	car.set_meta("body_pitch",-.041)
	tick(21)
	check(load.z>g.chase.boom.z+.32 and load.y<g.chase.boom.y-.15,"Acceleration pulls back and braking lifts the view over the hood")
	car.set_meta("body_pitch",.0)
	car.set_meta("yaw_rate",-.6)
	car.set_meta("body_roll",.045)
	car.set_meta("side_speed",-.85)
	tick(33)
	check(g.chase.aim.x>.7 and g.chase.aim.z< -1.5 and g.chase_roll>0. and g.chase_roll<.033,"Preview the exit of a right turn with a restrained horizon bank")
	car.set_meta("yaw_rate",.6)
	car.set_meta("body_roll",-.045)
	car.set_meta("side_speed",.85)
	tick(33)
	check(g.chase.aim.x<-.7 and g.chase_roll<0.,"Read the other side of an S-bend")
	car.set_meta("yaw_rate",.0)
	car.set_meta("body_roll",.0)
	car.set_meta("side_speed",.0)
	car.rotation.y=PI-.001
	g.update_camera(1.)
	car.rotation.y=-PI+.001
	var before:=g.camera.position
	tick(20)
	check(g.camera.position.distance_to(before)<.025 and g.camera.position.z< -6.,"Heading crosses the angle seam without a long orbit")
	car.rotation.y=.0
	car.set_meta("speed",-9.)
	g.update_camera(1.)
	check(g.camera.position.z>rest.z and g.camera.position.y>rest.y+.38 and g.chase.aim.z>.55,"Reverse raises the view without switching sides")
	g.keys=[KEY_T]
	g._orbit_input(.025)
	tick(1)
	check(g.rear_view and g.camera.position.z< -7. and is_zero_approx(g.chase_roll),"Rear view cuts cleanly to the front bumper")
	g.keys=[]
	g._orbit_input(.025)
	tick(1)
	check(not g.rear_view and g.camera.position.z>6.,"Release cuts directly back without crossing the cabin")
	# In normal play every camera step follows input. Consume the one-frame cut.
	g._orbit_input(1./60.)
	g.view_yaw=PI*.5
	g.view_tilt=.21
	car.set_meta("speed",17.)
	tick(31)
	check(g.camera.position.x>6. and g.camera.position.y>4. and g.chase.aim.length()<.032,"Manual side look takes over from road prediction")
	g._center_view()
	tick(24)
	check(absf(g.camera.position.x)<.02 and g.camera.position.z>6.,"Center restores chase framing")
	g.close_camera=false
	tick(44)
	check(g.camera.position.z>11.9 and g.camera.position.y>6.9 and g.camera.fov>65.,"Wide camera remains available")
	g.close_camera=true
	g.camera_zoom=.72
	car.set_meta("speed",.0)
	tick(48)
	check(g.camera.position.z<5.1 and g.camera.position.z>4.8,"Scroll zoom scales the settled arm")
	g.camera_zoom=1.
	g.update_camera(1.)
	var lens:=g.camera.fov
	for i in range(1,18):
		g.nitrous.power=.66+.34*smoothstep(.0,.1,i/60.)
		tick(1)
	print("Boost FOV gain ",g.camera.fov-lens," pull ",g.camera.position.z-rest.z)
	check(g.camera.fov>lens+5. and g.camera.position.z>rest.z+.4,"Boost opens the lens and extends the arm")
	g.nitrous.power=.0
	g.wrecks.framing=1.
	g.wrecks.bend=1.
	tick(35)
	check(g.camera.fov>lens+6. and g.camera.position.x>2.,"Wreck framing retains its side swing")
	g.wrecks.framing=.0
	g.wrecks.bend=.0
	car.position=Vector3(0,0,-46.)
	tick(1)
	check(g.chase.cut and car.to_local(g.camera.position).distance_to(rest)<.02,"Teleport reseeds the springs without a fly-through")
	g.current_car=null
	tick(1)
	check(g.chase.subject==null,"On foot releases the previous car")
	g.current_car=car
	tick(1)
	check(g.chase.cut,"Reboarding a parked car starts a fresh track")

func obstructions(car:Node3D)->void:
	car.position=Vector3.ZERO
	g.update_camera(1.)
	var rest:=g.camera.position
	var wall:=Node3D.new()
	g.add_child(wall)
	wall.position=Vector3(0.,2.,4.8)
	var body:RefCounted=g.city.street_objects.register(wall,&"test",&"metal",10.,1.,Vector3.ONE)
	g.city.register_camera_prop(wall,Vector3.ZERO,Vector3(4.,5.,.4),body)
	tick(1)
	var compressed:=g.camera.position.z
	check(compressed<4.6 and compressed>4.2,"An obstruction retracts the camera on the first frame")
	body.attach(false)
	var last:=compressed
	var smooth:=true
	for i in 54:
		tick(1)
		var z:=g.camera.position.z
		smooth=smooth and z>=last-.0001 and z-last<.34 and z<=rest.z+.001
		last=z
	print("Recovery ",compressed," -> ",last," m   target ",rest.z)
	check(smooth and absf(last-rest.z)<.01,"Clearance returns progressively without overshoot")
	# The old fallback could cut through to the front of the car as it
	# backed against a building. Keep the rear view on the same side.
	wall.position.z=2.83
	var tight:RefCounted=g.city.street_objects.register(wall,&"test",&"metal",10.,1.,Vector3.ONE)
	g.city.register_camera_prop(wall,Vector3.ZERO,Vector3(12.,9.,.4),tight)
	tick(3)
	var eye:=g.camera.position
	check(eye.z>1.7 and eye.z<2.62 and eye.y>4.4,"Lift behind the trunk in a tight parking space without flipping sides")
	tight.attach(false)
	var visible:=true
	for i in 72:
		tick(1)
		visible=visible and g.camera.position.z>1.7 and g.camera.position.y>=rest.y-.001
	check(visible and g.camera.position.distance_to(rest)<.01,"Return behind the car without sweeping through the cabin")
	wall.queue_free()

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	var car:Node3D=g.player_car
	g.current_car=car
	car.show()
	g.player.hide()
	for other:Node3D in g.vehicle_obstacles:
		if other!=car:other.hide()
	g.close_camera=true
	consistency(car)
	steering(car)
	obstructions(car)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.31).timeout
	if not failures:print("PASS chase_camera")
	quit(failures)
