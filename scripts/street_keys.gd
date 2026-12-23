extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# A moving vehicle keeps its registration, cosmetics, dents and traffic
# slot. Give control back only after the player has left it well behind.
var drivers:Array[Node3D]=[]
const LIMIT:=4
const DYES:=["b74134","34578c","935637","548889"]
const SHOUTS:=[
	"Fine! The check-engine light’s been on since Easter.",
	"My lunch is in there. If you smell it, it’s already too late.",
	"That smell better come out of the seats!",
	"I just put twenty bucks of gas in that! The expensive kind!"
]

func _driver(g:Node3D,at:Vector3)->Node3D:
	for person in drivers:
		if person==g.boxing.rival or person==g.boxing.challenger or person.position.distance_squared_to(at)<142.*142.:continue
		g.panic.reset(person)
		g.injuries.reset(person)
		g.clear_reaction(person)
		person.position=at
		person.rotation=Vector3.ZERO
		person.set_meta("walk_velocity",Vector3.ZERO)
		person.set_meta("deferred_move",.0)
		return person
	if drivers.size()>=LIMIT:return null
	var id:=drivers.size()
	var p:Node3D=g.make_person(at,Color(DYES[id]),630+id)
	drivers.append(p)
	for part:GeometryInstance3D in p.find_children("*","GeometryInstance3D",true,false):
		g.IslandCrowds.set_distance(part,g.city.forward_lighting.active)
	g.island_crowds.distant.install(p,g.city.forward_lighting.active)
	return p

func take(g:Node3D,car:Node3D)->void:
	var patrol:bool=car.has_meta("patrol")
	var empty:bool=car.has_meta("precinct") or car.has_meta("on_foot")
	if patrol:g.pursuit.take_car(g,car)
	var at:Vector3=g.city.car_exit_point(car,g.vehicle_obstacles,g.people)
	if at.is_finite() and not empty:
		var person:=_driver(g,at)
		if person:
			var away:=car.position.direction_to(at)
			person.rotation.y=atan2(away.x,away.z)
			person.set_meta("flee",2.86)
			person.set_meta("flee_direction",away)
			person.set_meta("flinch",.17)
			person.set_meta("walk_velocity",away*1.23)
			g._reaction(person,"Dispatch! That’s MY seat!" if patrol else SHOUTS[car.get_index()%SHOUTS.size()])
	g.vehicle_effects.turn_signal(car,0.,false)
	g.vehicle_effects.brake_lamps(car,false)
	car.set_meta("wake_velocity",Vector3.ZERO)
	car.set_meta("deferred_drive",.0)
	car.set_meta("speed",clampf(float(car.get_meta("road_speed",.0))*.67,-6.,20.))
	car.set_meta("road_speed",.0)
	car.set_meta("stolen",true)
	car.remove_meta("tire_sample")
	var cabin:Node3D=car.get_node("Cockpit")
	cabin.set_process(true)
	cabin._process(.0)
	g.pursuit.incident(g,2.65 if patrol else 1.44,car.position,"STOLEN CRUISER" if patrol else "CAR THEFT",true)

func restore_ai(g:Node3D,car:Node3D)->void:
	g.vehicle_effects.release_driver(car)
	g.pushes.reset(car)
	car.remove_meta("stolen")
	car.set_meta("occupied",false)
	car.set_meta("speed",.0)
	car.set_meta("road_speed",.0)
	var cabin:Node3D=car.get_node("Cockpit")
	cabin.set_process(true)
	cabin._process(.0)
	cabin.opened=.0
	ObjectValues.write(cabin.glass, "window_travel",.0)

func return_slot(g:Node3D,i:int,car:Node3D)->void:
	if car==g.current_car or car==g.air_miles.fare_car or car==g.fragile_air.delivery_car:return
	if (g.traffic_tick+i)%37!=0 or car.position.distance_squared_to(g.player.position)<g.island_traffic.BORROWED_KEEP*g.island_traffic.BORROWED_KEEP:return
	if g.campaign.race.active or g.island_traffic._on_screen(car.position):return
	var route:PackedVector3Array=g.traffic_routes[i]
	if route.size()<2:return
	# Choose an unoccupied segment of its real loop. Limit the cost of a
	# failed attempt even on the four-kilometre coast road.
	for step in mini(route.size(),8):
		var end:int=posmod(g.traffic_stops[i]+step,route.size())
		var next:=route[end]
		var previous:=route[posmod(end-1,route.size())]
		var at:=previous.lerp(next,.44)
		if at.distance_squared_to(g.player.position)<144.*144. or g.island_traffic._on_screen(at):continue
		var heading:=previous.direction_to(next)
		if not g.island_traffic._clear(at,heading):continue
		if not g.city.car_fits(at,atan2(-heading.x,-heading.z),g.vehicle_obstacles,car,at,g.people):continue
		g.island_traffic._reuse(car,at,heading)
		g.traffic_stops[i]=end
		return
