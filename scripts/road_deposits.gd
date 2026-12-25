extends RefCounted

# Per-registration surface history. Keep the window stops and the two
# deposit channels together in one instance slot on glass and paint.
const ObjectValues:=preload("res://scripts/object_values.gd")
const PERIOD:=.1
var elapsed:=.0

class Finish:
	var pieces:Array[MeshInstance3D]=[]
	var rolling:Array[MeshInstance3D]=[]
	var tread:=Vector2.ZERO
	var pending:=false
	var limits:=Vector2.ZERO
	var last:=Vector3.INF
	var dust:=.0
	var water:=.0
	var uploaded:=Vector2.ZERO

	func apply()->void:
		pending=false
		var next:=Vector2(dust,water).snapped(Vector2.ONE/128.)
		if next==uploaded:return
		uploaded=next
		var data:=Vector4(limits.x,limits.y,next.x,next.y)
		for panel in pieces:
			ObjectValues.write(panel,&"panel_state",data)
		var wheels:=next.snapped(Vector2.ONE/24.)
		if tread==wheels:return
		tread=wheels
		for part in rolling:ObjectValues.write(part,&"tread_state",tread)

	func wash()->void:
		last=Vector3.INF
		dust=.0
		water=.0
		apply()

	func sample(city:Node3D,at:Vector3,dt:float,near:=true)->void:
		if dt<=.0:return
		var travel:=last.distance_to(at) if last.is_finite() else .0
		last=at
		# Traffic recycling, story cuts and respawn never throw mud.
		if travel>.25+dt*67. or travel<.014:travel=.0
		var rain:float=city.weather.rain
		if travel==.0 and rain<=.0 and water==.0:
			if pending and near:apply()
			return
		var film:float=city.weather.film
		var speed:=smoothstep(1.,28.,travel/dt)
		var wet:=maxf(sqrt(rain),film*speed*.79)
		water=move_toward(water,wet,dt*(.72 if wet>water else .019+speed*.021))
		# Wind-blown salt remains until washed. Rain while parked
		# cleans the panels faster than driving through road spray.
		var load_rate:=.00057+film*.0022
		if travel>.0 and city.foot_surface(at,true)==1:
			load_rate=.0082+film*.0048
		var wash_rate:=rain*(.078-.044*speed)
		var pickup:=load_rate*travel
		var total:=wash_rate*dt+pickup
		if total>.0:
			dust=lerpf(dust,pickup/total,1.-exp(-total))
		if near:apply()
		else:pending=true

func register(car:Node3D)->void:
	var finish:=Finish.new()
	for panel in car.get_children():
		if panel is MeshInstance3D and (panel.has_meta("deformable") or panel.name==&"StreetBody"):
			finish.pieces.append(panel)
			var stops=ObjectValues.read(panel,&"panel_state")
			if stops is Vector4:finish.limits=Vector2(stops.x,stops.y)
	for hub:Node3D in car.get_meta("axles"):
		var tire:MeshInstance3D=hub.get_child(0)
		finish.rolling.append(tire)
		if car.has_meta("wagon"):finish.rolling.append(tire.get_child(0))
		finish.rolling.append(hub.get_node("StreetWheel"))
	car.set_meta(&"road_finish",finish)

static func clean(car:Node3D)->void:
	if car.has_meta(&"road_finish"):
		car.get_meta(&"road_finish").wash()

func advance(g:Node3D,dt:float)->void:
	if dt<=.0:return
	elapsed+=dt
	if elapsed<PERIOD:return
	var eye:Vector3=g.camera.global_position
	for car:Node3D in g.vehicle_obstacles:
		if not is_instance_valid(car) or not car.has_meta(&"road_finish"):continue
		if not car.visible and car!=g.current_car:continue
		var near:bool=car==g.current_car or eye.distance_squared_to(car.global_position)<76.*76.
		var finish:Finish=car.get_meta(&"road_finish")
		finish.sample(g.city,car.global_position,elapsed,near)
	elapsed=.0
