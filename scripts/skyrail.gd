extends Node3D

const Line:=preload("res://scripts/metro_line.gd")
const Kit:=preload("res://scripts/rail_civil.gd")
const T:=preload("res://scripts/air_type.gd")
const ORIGINS:=[-23.,-69.]
var g:Node3D
var city:Node3D
var tracks:Array[Line]=[]
var stops:Array[Dictionary]=[]
var finish:=ShaderMaterial.new()
var tail:ShaderMaterial
var cabin:ShaderMaterial
var glazing:=ShaderMaterial.new()
var beams:={}
var piers:Array[Vector3]=[]
const Mix:=preload("res://scripts/metro_audio.gd")
var audio:Array[Mix]=[]
var seated:Array[Node3D]=[]
var ride:=preload("res://scripts/metro_ride.gd").new()

func setup()->void:
	add_child(ride)
	ride.setup(self)
	for line in tracks:
		var train:=Mix.new()
		add_child(train)
		train.setup(g,line)
		audio.append(train)
		for i in 3:
			for j in 3:
				var rider:=Node3D.new()
				line.car.add_child(rider)
				var n:=seated.size()
				seated.append(rider)
				var side:=1. if (j+i+line.id)%2==0 else -1.
				var z:float=[-2.13,2.654,3.845][j]+(i-1)*Line.LENGTH
				rider.position=Vector3(.977*side,.018,z)
				rider.rotation.y=PI*.5*side
				var variant:=535+n*5
				g.art.person(rider,[Color("2c97bf"),Color("ec6944"),Color("906ace"),Color("2c5953"),Color("f8ba40")][n%5],variant,"Downtown")
				g.art.residents.posture.sit(rider,variant)
				rider.set_meta("flee",.0)
				rider.get_meta("animation").active=false
				rider.hide()

func react(line:int,coach:int)->void:
	for j in 3:
		var person:=seated[line*9+coach*3+j]
		person.set_meta("flee",3.)
		g.art.react(person,[0,4,1][j])

func pause(freeze:bool)->void:
	for a in audio:a.pause(freeze)

func advance(dt:float)->void:
	for line in tracks:line.advance(dt)
	for a in audio:a.mix(ride,dt)
	for person in seated:
		var d:=person.global_position.distance_squared_to(g.camera.position)
		var see:=d<45.*45.
		if see!=person.visible:
			person.visible=see
			person.get_meta("animation").active=see
		if person.has_meta("reaction"):
			person.set_meta("flee",float(person.get_meta("flee"))-dt)
			g.art.animate(person,.0)

func build(host:Node3D)->void:
	g=host
	city=g.city
	name="Elevated"
	finish.shader=preload("res://scripts/rail_finish.gdshader")
	finish.set_shader_parameter("concrete",preload("res://assets/materials/precast_concrete_wall_diff.jpg"))
	finish.set_shader_parameter("texture_fleck",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	finish.set_shader_parameter("fabric",preload("res://assets/materials/denim_fabric_diff.jpg"))
	tail=finish.duplicate() as ShaderMaterial
	tail.set_shader_parameter("tail",true)
	cabin=finish.duplicate() as ShaderMaterial
	cabin.set_shader_parameter("interior",true)
	glazing.shader=preload("res://scripts/metro_window.gdshader")
	_weather()
	city.rain_changed.connect(_weather)
	var part:=Kit.new()
	part.deck()
	beams.bridge=part.bake()
	part=Kit.new()
	part.sleepers()
	beams.ties=part.bake()
	for i in 2:
		var line:=Line.new(i)
		tracks.append(line)
		var route:=Node3D.new()
		route.name="Windward" if i==0 else "Crosstown"
		add_child(route)
		route.transform=line.base
		for j in Line.ROWS[i].size():_station(route,line,j)
	for i in 2:_route(get_child(i),tracks[i])
	for line in tracks:preload("res://scripts/metro_stock.gd").new().install(self,line)

func _weather()->void:
	finish.set_shader_parameter("wet",city.wet)
	glazing.set_shader_parameter("wet",city.wet)
	tail.set_shader_parameter("wet",city.wet)

func _pillar_clear(p:Vector3,r:float)->bool:
	if absf(p.x-138.)<14.75:return false
	if not city.clear_at(p,r):return false
	for car:Vector3 in g.RAIL_PARKING:
		if absf(p.x-car.x)<1.72+r and absf(p.z-car.z)<3.18+r:return false
	# Carts reserve a place on each side of the physical counter.
	for cart:Dictionary in g.carts.places:
		if p.distance_squared_to(cart.step)<3.61 or p.distance_squared_to(cart.at-cart.out*.83)<3.24:return false
	for door:Dictionary in city.shops_open:
		if p.distance_squared_to(door.step)<5.4:return false
	return true

# Draw five consecutive spans at a time. This keeps a short culling
# interval along each route and leaves the physical piers independent.
const SECTION_SPANS := 5

func _place(groups:Dictionary,id:String,at:Vector3)->void:
	if not groups.has(id):groups[id]=[]
	groups[id].append(at)

func _mount_section(route:Node3D,groups:Dictionary)->void:
	for id:String in groups:
		var positions:Array=groups[id]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=beams[id]
		batch.instance_count=positions.size()
		for i in positions.size():
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
		var item:=MultiMeshInstance3D.new()
		item.multimesh=batch
		item.material_override=finish
		if id=="ties":
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.visibility_range_end=128.+(positions.size()-1)*11.5
		route.add_child(item)
	groups.clear()

func _route(route:Node3D,line:Line)->void:
	var groups:Dictionary={}
	var start:=int(Line.ROWS[line.id][0]/23.)-1
	var end:=int(Line.ROWS[line.id][-1]/23.)+1
	var top:float=Line.HEIGHT[line.id]-2.35
	for n in range(start,end+1):
		if n>start and (n-start)%SECTION_SPANS==0:_mount_section(route,groups)
		_place(groups,"bridge",Vector3.BACK*n*23.)
		_place(groups,"ties",Vector3.BACK*n*23.)
		if n==end:continue
		var center:=n*23.+11.5
		var cross_at:float=ORIGINS[1-line.id]
		for offset:float in [.0,2.54,-2.54,4.69,-4.69]:
			var z:=center+offset
			if absf(z-cross_at)<6.4:continue
			var support:=[]
			for side:float in [-1.,1.]:
				var local:=Vector3(4.963*side,-Line.HEIGHT[line.id],z)
				var world:=route.transform*local
				if not _pillar_clear(world,.378):continue
				if line.stations.any(func(stop:Dictionary)->bool:return world.distance_squared_to(stop.at)<10.24 or world.distance_squared_to(stop.step)<7.29):continue
				support.append([side,local,world])
			if support.size()<2 and offset!=-4.69:continue
			if support.is_empty():continue
			for pt in support:
				var side:float=pt[0]
				var height:=top
				var id:="%d %s"%[line.id,str(side)]
				if not beams.has(id):
					var kit:=Kit.new()
					kit.post(height,side)
					beams[id]=kit.bake()
				var base:Vector3=pt[1]
				_place(groups,id,base)
				piers.append(pt[2])
				city.obstacle(route,base,Vector2(.543,.692))
				city.register_camera_prop(route,base+Vector3.UP*height*.5,Vector3(.492,height,.663))
			var width:=10.431 if support.size()==2 else 7.431
			var bar:="beam"+str(width)
			if not beams.has(bar):
				var kit:=Kit.new()
				kit.girder(width,0.)
				beams[bar]=kit.bake()
			_place(groups,bar,Vector3(0. if support.size()==2 else 1.5*support[0][0],-2.364,z))
			break
	_mount_section(route,groups)

func _lift_spot(line:Line,index:int)->Dictionary:
	var height:float=Line.HEIGHT[line.id]
	for z in [-8.29,8.29,-14.965,14.965,-6.981,6.981,-10.496,10.496,-12.197,12.197,-16.028,16.028]:
		for side:float in [1.,-1.]:
			var turn:=1. if side>0 else -1.
			var local:=Vector3(side*5.166,-height,Line.ROWS[line.id][index]+z)
			var world:=line.base*local
			if not _pillar_clear(world,.85):continue
			if not _pillar_clear(world+line.base.basis.z*.654,.65) or not _pillar_clear(world-line.base.basis.z*.654,.65):continue
			for facing:float in [1.,-1.]:
				var normal:=line.base.basis.z*facing
				var step:=world+normal*1.912
				if not _pillar_clear(step,.564) or not _pillar_clear(step+normal*.596,.445):continue
				return {"name":Line.PLACES[line.id][index],"line":line.id,"index":index,"step":step,"at":world,"out":normal,"side":turn,"z":z,"y":height,"local":local}
	return {}

func _station(route:Node3D,line:Line,index:int)->void:
	var spot:=_lift_spot(line,index)
	if spot.is_empty():
		push_error("Missing platform at "+Line.PLACES[line.id][index])
		return
	stops.append(spot)
	line.stations.append(spot)
	var paint:Color=Line.PAINT[line.id]
	var h:float=Line.HEIGHT[line.id]
	var direction:float=spot.side
	var kit:=Kit.new()
	var address:=Node3D.new()
	address.name=spot.name
	route.add_child(address)
	address.position.z=Line.ROWS[line.id][index]
	address.rotation.y=.0 if direction>0. else PI
	var portal:=Node3D.new()
	portal.name="Lift"
	portal.position=spot.local
	route.add_child(portal)
	kit.lift(h,paint)
	kit.mount(portal,finish)
	city.obstacle(portal,Vector3.ZERO,Vector2(1.508,1.946))
	city.register_camera_prop(portal,Vector3.UP*h*.5,Vector3(1.603,h,1.991))
	for k in [0,1]:
		var plate:=Node3D.new()
		portal.add_child(plate)
		plate.rotation.y=PI*k
		kit._sign(plate,"METRO   /   "+("A" if line.id==0 else "B"),Vector3(0,2.777,1.245),.39,1.581,T.PAPER)
		kit._sign(plate,spot.name.to_upper(),Vector3(0,1.92,1.134),.211,1.193,T.PAPER)
		kit._sign(plate,"▲    LIFT",Vector3(0,1.482,1.134),.157,.837,T.SUN)
		for letter:Label3D in plate.get_children():
			letter.visibility_range_end=83.
			letter.outline_size=5
	kit=Kit.new()
	kit.platform(paint)
	var gap:float=spot.z*direction
	kit.railing(-16.6,gap-1.043)
	kit.railing(gap+1.043,16.6)
	kit.mount(address,finish)
	var out:=Node3D.new()
	out.position=Vector3(4.592,2.631,gap)
	out.rotation.y=-PI*.5
	address.add_child(out)
	kit._sign(out,"EXIT ▼",Vector3.ZERO,.215,1.341,T.MINT)
	for z in [-5.45,5.45]:
		for k in 2:
			var ad:=Node3D.new()
			ad.position=Vector3(3.202,2.364,z)
			ad.rotation.y=k*PI
			address.add_child(ad)
			kit._sign(ad,spot.name.to_upper(),Vector3.BACK*.082,.237,1.735,T.PAPER)
	for sign:Label3D in address.find_children("*","Label3D",true,false):
		sign.visibility_range_end=128.
