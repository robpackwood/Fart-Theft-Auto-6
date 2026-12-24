extends SceneTree

const Support:=preload("res://scripts/wheel_support.gd")
const Load:=preload("res://scripts/chassis_response.gd")
const CONTACTS:Array[Vector3]=[Vector3(-.84,.332,-1.32),Vector3(.84,.332,-1.32),
	Vector3(-.84,.332,1.32),Vector3(.84,.332,1.32)]
const ZERO:=Vector4.ZERO
const DT:=1./120.
var failed:=false

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func profile(id:int)->void:
	var chassis:=Load.new()
	chassis.tune(id)
	var springs:=Support.new()
	springs.fit(id,CONTACTS)
	springs.advance(ZERO,chassis,DT)
	var steady:=Vector4(.0,.129,.0,.129)
	var peak:=.0
	for i in 360:
		springs.advance(steady,chassis,DT)
		peak=maxf(peak,springs.pose.z)
	check(absf(springs.pose.z-.129/1.68)<.0001 and absf(springs.pose.x-.0645)<.0001 and
		absf(springs.pose.y)<.0001,"One side up the curb %d"%id)
	check(peak<.113,"Roll response remains bounded %d"%id)
	springs.advance(Vector4(.117,.117,.0,.0),chassis,DT,true)
	check(absf(springs.pose.y-.117/2.64)<.0001 and absf(springs.pose.x-.0585)<.0001 and
		absf(springs.pose.z)<.0001,"Front wheels higher than rear %d"%id)
	var max_roll:=.0
	var min_pitch:=.0
	var max_travel:=.0
	var max_heave:=.0
	for i in 1200:
		var corner:=sin(i*.074)*37. if i<723 else .0
		var engine:=cos(i*.056)*31. if i<723 else .0
		chassis.transfer(DT,engine,corner)
		if i%33==0 and i<723:
			chassis.lift_rate+=.39
			chassis.bank_rate-=.61
		var at:=Vector4(.131,.0,.039,.108) if i<723 and i%65<29 else ZERO
		springs.advance(at,chassis,DT)
		max_roll=maxf(max_roll,absf(springs.pose.z))
		min_pitch=minf(min_pitch,springs.pose.y)
		max_heave=maxf(max_heave,springs.pose.x)
		max_travel=maxf(max_travel,springs.compression[springs.compression.max_axis_index()])
	print("Setup %02d roll %.3f pitch %.3f heave %.3f stroke %.3f"%[id,max_roll,min_pitch,max_heave,max_travel])
	check(max_travel<=springs.travel+.00001 and max_roll<=.11501 and min_pitch>=-.09101
		and max_heave<.215,"Tire clearance under combined load %d"%id)
	check(springs.pose.length()<.00008 and springs.velocity.length()<.0008,
		"Settled after alternate corners and consecutive impacts %d"%id)

func load_case(id:int,hz:int)->Vector3:
	var car:=Load.new()
	car.tune(id)
	var springs:=Support.new()
	springs.fit(id,CONTACTS)
	var dt:=1./hz
	var step:=dt/ceili(180.*dt)
	var result:=Vector3.ZERO
	for i in hz:
		for j in ceili(180.*dt):
			car.transfer(step,-8.,9.)
		springs.advance(ZERO,car,dt)
		result=result.lerp(springs.pose,1.-exp(-dt*4.))
	return result

func ramp(hz:int)->Vector3:
	var car:=Load.new()
	car.tune(0)
	var springs:=Support.new()
	springs.fit(0,CONTACTS)
	var dt:=1./hz
	var result:=Vector3.ZERO
	for i in 2*hz:
		var now:=i*dt
		var at:=Vector4(.0,.1*smoothstep(.2,.32,now),.0,.1*smoothstep(.63,.75,now))
		springs.advance(at,car,dt)
		result.x=maxf(result.x,springs.pose.x)
		result.y=maxf(result.y,springs.pose.y)
		result.z=maxf(result.z,springs.pose.z)
	return result

func _initialize()->void:
	for id in 15:profile(id)
	var utility:=load_case(7,60)
	var sports:=load_case(2,60)
	print("Combined braking and turning at 60 Hz, SUV ",utility," V12 ",sports)
	check(utility.z<sports.z*1.43 and utility.y<sports.y*1.41 and sports.z<-.01 and sports.y<-.005,
		"Heavier utility leans and dives more than sports suspension")
	var reference:=ramp(180)
	for rate in [20,30,60,120,144]:
		var result:=ramp(rate)
		print("Ramp %d Hz "%rate,result)
		check(result.distance_to(reference)<.005 and load_case(7,rate).distance_to(utility)<.0008,
			"Comparable weight transfer and curb response at %d Hz"%rate)
	if not failed:print("PASS suspension")
	quit(int(failed))
