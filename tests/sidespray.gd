extends SceneTree

const Effects:=preload("res://scripts/vehicle_effects.gd")
var failed:=false
var fx:Effects
var eye:Camera3D
var trace:Trace

class Trace extends "res://scripts/effect_window.gd":
	var emissions:Array[Transform3D]=[]
	var births:=PackedFloat32Array()
	var world_time:=.0
	var loads:=PackedVector3Array()
	func emit(pose:Transform3D,data:=Vector3.ZERO,age:=.0)->void:
		emissions.append(pose)
		births.append(world_time-age)
		loads.append(data)
		super.emit(pose,data,age)
	func reset()->void:
		clear()
		emissions.clear()
		births.clear()
		loads.clear()

func check(valid:bool,label:String)->void:
	if not valid:
		failed=true
		push_error(label)

func _initialize()->void:call_deferred("run")

func car_setup()->Node3D:
	var car:=Node3D.new()
	var hubs:Array[Node3D]=[]
	for x:float in [-.82,.82]:
		for z:float in [-1.34,1.34]:
			var hub:=Node3D.new()
			hub.position=Vector3(x,.345,z)
			car.add_child(hub)
			hubs.append(hub)
	car.set_meta("axles",hubs)
	return car

func cadence(hz:int,reverse:bool)->void:
	trace.reset()
	var car:=car_setup()
	var travel:=(Vector3.BACK if reverse else Vector3.FORWARD)*19.
	for i in hz:
		var before:=travel*(float(i)/hz)
		var after:=travel*(float(i+1)/hz)
		eye.position=after+Vector3.UP
		fx.advance(1./hz)
		trace.world_time=float(i+1)/hz
		fx.update_trail(car,before,after,true,false,eye,19.,.63)
	var count:=floori(19./.537)
	check(trace.emissions.size()==4*count,"Per-wheel sampling at %d Hz"%hz)
	check(trace.size()==112,"Bounded ring covers the near wheels")
	var good:=true
	for i in trace.emissions.size():
		var station:=i%4
		var hub:Node3D=car.get_meta("axles")[station]
		var t:=(floorf(i/4.)+1.)*.537/19.
		var p:=trace.emissions[i]
		var actual:=p.origin-hub.position-travel*t
		var leading:bool=(hub.position.z<0)!=reverse
		good=good and absf(trace.births[i]-t)<.00005 and absf(actual.x)+absf(actual.z)<.0001
		good=good and p.basis.z.dot(travel)<-18.99 and p.basis.x.x*trace.loads[i].z*hub.position.x>.8
		good=good and (absf(trace.loads[i].z)>1.5)==leading and is_equal_approx(trace.loads[i].y,.63)
	check(good,"World position, age, handedness and leading axle at %d Hz"%hz)
	print("TYRE ",hz," Hz reverse ",reverse," contacts ",trace.emissions.size())
	car.free()

func run()->void:
	fx=Effects.new()
	root.add_child(fx)
	eye=Camera3D.new()
	root.add_child(eye)
	trace=Trace.new(fx,"Sample",fx.mist.mesh,fx.MAX_SPRAY,fx.water,.67)
	fx.droplets=trace
	for hz:int in [20,60,120]:
		cadence(hz,false)
		cadence(hz,true)
	trace.reset()
	var car:=car_setup()
	var end:=Vector3.FORWARD*1.36
	eye.position=Vector3.ZERO
	for speed:float in [0.,3.4]:
		fx.update_trail(car,Vector3.ZERO,end,true,false,eye,speed,.927)
	fx.update_trail(car,Vector3.ZERO,end,true,false,eye,22.,.011)
	fx.update_trail(car,Vector3.ZERO,end*12.,true,false,eye,19.)
	eye.position=Vector3.RIGHT*40.
	fx.update_trail(car,Vector3.ZERO,end,true,false,eye,22.)
	check(trace.emissions.is_empty(),"No parked, evaporated, teleport or distant trail")
	eye.position=Vector3.RIGHT*21.
	fx.update_trail(car,Vector3.ZERO,end,true,false,eye,22.)
	check(trace.emissions.size()==2,"Middle distance retains the trailing axle")
	eye.position=Vector3.UP
	trace.reset()
	fx.update_trail(car,Vector3.ZERO,Vector3.ZERO,true,false,eye,22.)
	car.rotation.y=.231
	fx.update_trail(car,Vector3.ZERO,end,true,true,eye,22.)
	check(trace.emissions.size()==8,"Slide sampling")
	if trace.emissions.size()==8:
		var f:=trace.emissions[0].basis.z
		var b:=trace.emissions[1].basis.z
		check(f.x*b.x<.0 and f.dot(b)<.98,"Opposite shear across the wheelbase")
	trace.reset()
	car.rotation=Vector3.ZERO
	car.set_meta("braking_lens",true)
	car.set_meta("lamp_power",Vector4(1.,1.,.0,1.))
	fx.update_trail(car,Vector3.ZERO,end,true,false,eye,14.)
	check(trace.loads.size()==8 and trace.loads[0].z==-2. and trace.loads[1].z==-1. and trace.loads[3].z==3.,"Only the working rear brake light can color the mist")
	fx.advance(.71)
	check(trace.size()==0,"Clear on settling")
	car.free()
	fx.free()
	eye.free()
	if not failed:print("PASS sidespray")
	quit(int(failed))
