extends SceneTree

const Exhaust:=preload("res://scripts/manifold.gd")
const Tips:=preload("res://assets/detail/outlets.res")
var failed:=false

# The headless renderer discards instance transforms. Record the real
# submissions before passing them to the normal ring and GPU upload.
class Record extends "res://scripts/effect_window.gd":
	var submitted:Dictionary[int,Transform3D]={}
	func emit(pose:Transform3D,data:=Vector3.ZERO,age:=.0)->void:
		submitted[cursor]=pose
		super.emit(pose,data,age)

class Road extends Node3D:
	var current_car:Node3D
	var vehicle_obstacles:Array[Node3D]=[]
	var city:={"night":false,"weather":{"air":Vector4(.0,.0,.872,.0)}}
	var camera:=Camera3D.new()
	var immersion:={"active":false}
	var wind:=Vector3(.52,.0,.0)

var game:=Road.new()

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)

func _initialize()->void:call_deferred("run")

func vehicle(id:int)->Node3D:
	var car:=Node3D.new()
	car.set_meta("coach_index",id)
	game.add_child(car)
	return car

func cadence(hz:int)->int:
	var fx:=Exhaust.new()
	var capture:=Record.new(game,"Trace",BoxMesh.new(),fx.CAPACITY,fx.material,fx.LIFETIME)
	fx.clouds=capture
	var car:=vehicle(11)
	game.current_car=car
	for i in hz*9:
		car.position.z-=.924/hz
		car.set_meta("speed",.924)
		fx.advance(game,1./hz)
	var count:=fx.generated
	var bank:=fx.clouds
	check(count>220 and count%4==0,"Cold engine pulse count")
	check(bank.time<4. and bank.size()<=fx.CAPACITY,"Smoke clock and allocation bounds")
	for slot in bank.size():
		if bank.time-bank.slots[slot].r>fx.LIFETIME:continue
		var pulse:Transform3D=capture.submitted[slot]
		check(absf(car.position.z+2.342-pulse.origin.z)<.94,"Particles stay in world space across a time wrap")
	var before:=bank.time
	fx.advance(game,.0)
	check(fx.generated==count and bank.time==before,"Pause")
	car.position.x=50.
	for i in ceili(hz*.3):fx.advance(game,1./hz)
	var newest:=(bank.cursor-1+fx.CAPACITY)%fx.CAPACITY
	check(capture.submitted[newest].origin.x>49.,"No trail across a teleport")
	game.current_car=null
	for i in hz:fx.advance(game,1./hz)
	check(bank.size()==0,"Parking releases the draw")
	car.queue_free()
	return count

func run()->void:
	root.add_child(game)
	game.add_child(game.camera)
	var fx:=Exhaust.new()
	fx.mount(game)
	var total:=0
	for id in 15:
		var car:=vehicle(id)
		var pipes:Array=Exhaust.OUTLETS[id]
		var key:="Bank%d"%id
		check(Tips.has_meta(key)==(not pipes.is_empty()),"Exhaust mesh selection %d"%id)
		if not pipes.is_empty():
			var mesh:ArrayMesh=Tips.get_meta(key)
			var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for p:Vector3 in pipes:
				var rim:=0
				for v in points:
					var r:=Vector2(p.x-v.x,p.y-v.y).length()
					if absf(v.z-p.z)<.002 and r>.031 and r<.076:rim+=1
				check(rim>28,"Pulse has a real rolled lip on "+str(id))
				total+=1
		game.current_car=car
		var issued:=fx.generated
		for i in 41:fx.advance(game,1./60.)
		if id in [7,8]:check(issued==fx.generated,"Electric car emitted vapour")
		else:check(fx.generated-issued>=3*pipes.size(),"Inoperative combustion bank on "+str(id))
		car.queue_free()
	game.current_car=null
	for i in 13:
		var car:=vehicle(i%5)
		car.set_meta("road_speed",.0)
		car.position.z=2.*i
		game.vehicle_obstacles.append(car)
	game.vehicle_obstacles[1].set_meta("stolen",true)
	game.vehicle_obstacles[2].set_meta("rolling",true)
	game.vehicle_obstacles[3].set_meta("burning",true)
	game.vehicle_obstacles[4].hide()
	fx.advance(game,.04)
	check(fx.active.size()==fx.LIMIT and fx.active[1]==game.vehicle_obstacles[5],"Filter out collisions, park and hidden cars")
	game.immersion.active=true
	fx.advance(game,.04)
	check(fx.clouds.size()==0,"No steam during water recovery")
	game.immersion.active=false
	game.vehicle_obstacles.clear()
	var slow:=cadence(20)
	var medium:=cadence(60)
	var fast:=cadence(120)
	check(absi(fast-slow)<=4 and absi(medium-fast)<=4,"Frame-rate dependent exhaust")
	print("RIMS ",total," pulses ",slow," ",medium," ",fast)
	var warm:=Exhaust.new()
	warm.mount(game)
	game.city.weather.air=Vector4.ZERO
	game.current_car=vehicle(0)
	for i in 2000:warm.advance(game,.05)
	check(warm.generated>0 and warm.clouds.size()==0,"Warm tailpipe stops steaming in dry air")
	var previous:=warm.generated
	game.current_car.set_meta("speed",24.)
	game.city.weather.air=Vector4(1.,.85,.44,.0)
	for i in 30:warm.advance(game,.05)
	check(previous==warm.generated,"Do not leave smoke trails at speed")
	game.queue_free()
	await process_frame
	if not failed:print("PASS manifold")
	quit(int(failed))
