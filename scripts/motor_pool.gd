extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Four headquarters and ten district posts. Public parking outside the
# headquarters is separate from the indoor garages used by dispatch.
const Effects:=preload("res://scripts/patrol_effects.gd")
const Front:=preload("res://scripts/precinct.gd")
const LOTS:=[Vector3(-57.5,0,34.5),Vector3(-57.5,0,-80.5),Vector3(103.5,0,11.5),Vector3(34.5,0,80.5)]
const TITLES:=["Holding cells","North desk","City precinct","South desk"]
# Front wall, street facing, sign, roof style. Set the outposts between
# trees on vacant parcels, clear of shops and the ring road.
const OUTPOSTS:=[
	[Vector3(-412,0,-15),Vector3.FORWARD,"Port Puff",0],
	[Vector3(-705,0,-46),Vector3.LEFT,"West Point",1],
	[Vector3(-460,0,-353),Vector3.BACK,"Northwest",2],
	[Vector3(-15,0,-552),Vector3.LEFT,"Windward",3],
	[Vector3(412,0,-353),Vector3.BACK,"East Ridge",0],
	[Vector3(690,0,31),Vector3.FORWARD,"Palm Springs",1],
	[Vector3(460,0,399),Vector3.FORWARD,"Belcher Bay",2],
	[Vector3(230,0,399),Vector3.FORWARD,"Riverside",3],
	[Vector3(-136,0,537),Vector3.FORWARD,"South Breeze",1],
	[Vector3(-460,0,399),Vector3.FORWARD,"Cypress Hill",0]
]
const UNITS:=[0,1,2,0]
const SERIES:=[0,7,1]
const HEIGHTS:=[1.437,1.786,1.243]
class Station:
	var id:int
	var title:String
	var door:Vector3
	var out:Vector3
	var gate:MeshInstance3D
	var threshold:Vector3
	var street:Vector3
	var entrance:Vector2i
	var busy:=false
	var opening:=.0

	func shutter(value:float)->void:
		opening=clampf(value,.0,1.)
		gate.scale.y=1.-.979*smoothstep(.0,1.,opening)

class Response:
	var station:Station
	var path:PackedVector2Array
	var length:=INF

var g:Node3D
var posts:Array[Station]=[]
var downtown:=AStarGrid2D.new()
var bays:Array[Dictionary]=[]
var lights:Dictionary[Node3D,Node3D]={}
var siren:Node3D
var cursor:=0

func stations(game:Node3D)->void:
	g=game
	var panel:=Front.new().shutter()
	var faces:Array[ArrayMesh]=[]
	var buildings:Array[ArrayMesh]=[]
	for style in 4:
		var kit:=Front.new()
		kit.shell(style)
		faces.append(kit.bake())
		buildings.append(Front.new().outpost(style))
	for i in LOTS.size()+OUTPOSTS.size():
		var hq:=i<LOTS.size()
		var row:Array=[LOTS[i]+Vector3.FORWARD*4.593,Vector3.FORWARD,TITLES[i],i] if hq else OUTPOSTS[i-LOTS.size()]
		var at:Vector3=row[0]
		var style:int=row[3]
		var post:=Station.new()
		post.id=i
		post.title=row[2]
		post.out=row[1]
		post.door=at+post.out*.387
		post.threshold=post.door+Vector3.UP.cross(post.out)*Front.GARAGE_X
		post.street=post.threshold+post.out*(6.52 if hq else 7.613)
		post.gate=Front.new().station(g,at,post.out,i,post.title,faces[style],null if hq else buildings[style],panel)
		posts.append(post)

func setup()->void:
	var grid:AStarGrid2D=g.city.island.routes()
	# Downtown has a street every five cells. The shared navigation grid
	# also allows paths through plazas, which are useful to a pedestrian
	# but shouldn't be shortcuts for an arriving car.
	downtown.region=Rect2i(-26,-26,53,53)
	downtown.cell_size=grid.cell_size
	downtown.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	downtown.update()
	for x in range(-26,27):
		for z in range(-26,27):
			var cell:=Vector2i(x,z)
			if (x%5 and z%5) or grid.is_point_solid(cell):downtown.set_point_solid(cell)
	for post in posts:post.entrance=g._patrol_cell(post.street,grid)
	for u in g.pursuit.team:lights[u.car]=u.flash
	for i in LOTS.size():
		var id:int=UNITS[i]
		var park:Vector3=LOTS[i]+Vector3.FORWARD*7.54+Vector3.RIGHT*1.25
		# Keep the vehicle pickup outside the walk-in office trigger.
		var door:=park+Vector3(.84,0,1.623)
		var car:Node3D=g.make_car(g.POLICE_START,Color("edf0f4"),false,SERIES[id],"PATROL")
		g.cars.pop_back()
		g.vehicle_obstacles.append(car)
		car.name="AirPatrol"+str(i+1)
		car.set_meta("patrol",true)
		car.set_meta("precinct",i)
		g.far_vehicles.decorate(car,3)
		for body:MeshInstance3D in [car.get_meta("cabin_glass"),car.get_node("StreetBody")]:
			ObjectValues.write(body, "sedan_livery",3)
		var flash:=Effects.new()
		car.add_child(flash)
		flash.setup_car(HEIGHTS[id],id,g.city)
		lights[car]=flash
		car.get_node("LicensePlate").set_meta("unit",i+3)
		car.rotation.y=PI*.5
		car.position=park
		car.set_meta("road_speed",.0)
		var cabin:Node3D=car.get_node("Cockpit")
		cabin.set_process(false)
		cabin.passenger.hide()
		bays.append({"at":park,"step":door,"car":car,"flash":flash,"name":TITLES[i]})

# Only the external half of a departure is in public space. Check the
# entire driveway before lifting the shutter, including foot traffic.
func open_drive(post:Station,car:Node3D)->bool:
	var at:=post.threshold+post.out*2.81
	var yaw:=atan2(-post.out.x,-post.out.z)
	if not g.current_car and at.distance_squared_to(g.player.position)<4.6*4.6:
		var closest:=Geometry3D.get_closest_point_to_segment(g.player.position,post.threshold,at+post.out*2.5)
		if closest.distance_squared_to(g.player.position)<1.63*1.63:return false
	var traffic:Array[Node3D]=g.city._nearby(at,g.vehicle_obstacles,7.1)
	var people:Array[Node3D]=g.city._nearby(at,g.people,3.5)
	return g.city.car_fits(at,yaw,traffic,car,at-post.out*.05,people)

func available(post:Station)->bool:
	if post.busy:return false
	if post.id>=bays.size():return true
	# A headquarters with its own cruiser missing or wrecked calls for
	# cover. In particular, stealing the holding-cells car strands the
	# officer guarding it, giving the driver time to clear the curb.
	var bay:=bays[post.id]
	var local:Node3D=bay.car
	if not local.visible or local.position.distance_squared_to(bay.at)>=9.:return false
	return not local.has_meta("stolen") and not local.has_meta("burning") and not g.rollovers.is_active(local)

func return_street(at:Vector3,home:Station)->Vector3:
	# Units already in their home block keep patrolling towards the next
	# district. Never leave three retired cruisers stopped at one garage.
	if home and at.distance_squared_to(home.street)>98.*98.:return home.street
	var goal:=Vector3.INF
	var best:=INF
	for post in posts:
		var d:=post.street.distance_squared_to(at)
		if d<158.*158. or d>=best:continue
		best=d
		goal=post.street
	return goal

func _curb(cell:Vector2i)->Vector2i:
	if not downtown.is_point_solid(cell):return cell
	var p:=Vector2(cell)*downtown.cell_size
	return g._patrol_cell(Vector3(p.x,.0,p.y),downtown)

func road_path(start:Vector2i,end:Vector2i)->PackedVector2Array:
	var grid:AStarGrid2D=g.city.island.routes()
	if downtown.region.has_point(start) and downtown.region.has_point(end):
		return downtown.get_point_path(_curb(start),_curb(end))
	# Preserve the island's actual bridge crossings, curves and coastal
	# approaches. On entering the old town, route along its street grid.
	var cells:=grid.get_id_path(start,end)
	var path:=PackedVector2Array()
	var i:=0
	while i<cells.size():
		if downtown.region.has_point(cells[i]):
			var first:=i
			while i+1<cells.size() and downtown.region.has_point(cells[i+1]):i+=1
			var road:=downtown.get_point_path(_curb(cells[first]),_curb(cells[i]))
			if road.is_empty():return PackedVector2Array()
			path.append_array(road)
		else:path.append(Vector2(cells[i])*grid.cell_size)
		i+=1
	return path

# A nearby garage on the wrong side of the river can be much farther by
# road. Only route a candidate if its straight-line lower bound can beat
# the best known trip. Disconnected cells and blocked exits are skipped.
func closest(where:Vector3,car:Node3D)->Response:
	var grid:AStarGrid2D=g.city.island.routes()
	var end:Vector2i=g._patrol_cell(where,grid)
	if downtown.region.has_point(end):end=_curb(end)
	if grid.is_point_solid(end):return Response.new()
	var goal:=Vector2(end)*grid.cell_size
	var candidates:=posts.duplicate()
	candidates.sort_custom(func(a:Station,b:Station)->bool:
		return a.entrance.distance_squared_to(end)<b.entrance.distance_squared_to(end))
	var best:=Response.new()
	for post:Station in candidates:
		var start:=Vector2(post.entrance)*grid.cell_size
		if start.distance_squared_to(goal)>=best.length*best.length:break
		if not available(post) or not open_drive(post,car):continue
		var path:=road_path(post.entrance,end)
		if path.is_empty():continue
		var length:=post.threshold.distance_to(post.street)
		for i in range(1,path.size()):
			length+=path[i-1].distance_to(path[i])
		# Keep the physically nearer post when the two driving distances
		# tie to the centimetre (common on the rectangular street grid).
		if length>=best.length-.01:continue
		best.station=post
		best.path=path
		best.length=length
	return best

# Roll doors are shared across shifts. Close them after the rear wheels
# are clear, even if the search ends or a cruiser is commandeered.
func shutters(dt:float)->void:
	for post in posts:
		if post.busy and post.opening<1.:post.shutter(post.opening+dt*2.79)
		elif not post.busy and post.opening>.0:post.shutter(post.opening-dt*1.58)

func toggle()->bool:
	var car:Node3D=g.current_car
	if not car or not lights.has(car) or car.has_meta("burning"):return false
	if siren:
		stop()
		g.message("Siren off",1.19)
	else:
		siren=car
		lights[car].update(true,g.game_time,false)
		g.message("Siren on    •    "+("[L3]" if g.using_pad else "[H]")+"  Switch off",1.73)
	return true

func stop()->void:
	if siren:lights[siren].update(false,.0,false)
	siren=null

func pause()->void:
	if siren:lights[siren].update(true,g.game_time,true)

func release(car:Node3D)->void:
	if car==siren:stop()

func restore(bay:Dictionary)->void:
	var car:Node3D=bay.car
	release(car)
	g.wrecks.release(car)
	g.rollovers.reset(car)
	g.pushes.reset(car)
	g.bodywork.restore(car)
	g._hide_headlights(car)
	g.street_keys.restore_ai(g,car)
	car.set_meta("wake_velocity",Vector3.ZERO)
	car.remove_meta("tire_sample")
	car.remove_meta("wreck_contact")
	car.transform=Transform3D(Basis(Vector3.UP,PI*.5),bay.at)
	car.show()
	var cabin:Node3D=car.get_node("Cockpit")
	cabin.passenger.hide()
	cabin.driver.hide()
	if cabin.head:cabin.head.hide()
	cabin.set_process(false)

func step()->void:
	if siren:
		if g.current_car!=siren or siren.has_meta("burning"):stop()
		else:lights[siren].update(true,g.game_time,false)
	cursor=(cursor+1)%(bays.size()*21)
	if cursor%21:return
	var bay:Dictionary=bays[cursor/21]
	var car:Node3D=bay.car
	if g.current_car==car or car==g.air_miles.fare_car or car==g.fragile_air.delivery_car or car.has_meta("burning") or car.has_meta("reserved"):return
	if not car.has_meta("stolen") and car.visible and car.position.distance_squared_to(bay.at)<.26:return
	if g.player.position.distance_squared_to(car.position)<254.*254. or g.player.position.distance_squared_to(bay.at)<153.*153.:return
	if g.island_traffic._on_screen(car.position) or g.island_traffic._on_screen(bay.at):return
	if not g.city.car_fits(bay.at,PI*.5,g.vehicle_obstacles,car,bay.at,g.people):return
	restore(bay)
