extends RefCounted

const Avenues:=preload("res://scripts/avenues.gd")

# The historic core uses 23 m blocks. The rest of the island has four
# parcels per block and 46 m between intersections, with two through roads.
const HANDLER:=preload("res://assets/detail/airhandler.res")
# Roof extensions sit above existing parcels. Yaw points each jib out
# over a lower neighbour, clear of the occupied towers and their crowns.
const LIFTS:={
	&"TowerCrane":preload("res://assets/detail/TowerCrane.res"),
	&"LuffingCrane":preload("res://assets/detail/LuffingCrane.res")
}
const WORKS:={
	Vector2i(-5,-7):[&"TowerCrane",PI,Color(1.,.97,.88,.32)],
	Vector2i(3,-6):[&"LuffingCrane",PI,Color(1.,.42,.38,.67)],
	Vector2i(-5,8):[&"TowerCrane",-PI*.5,Color(1.,.78,.57,.89)]
}
var lift_finish:=ShaderMaterial.new()
const SOLAR:=preload("res://assets/detail/Solar.res")
const Finishes:=preload("res://scripts/tower_finishes.gd")
const Relief := preload("res://scripts/relief.gd")
const RiversidePark := preload("res://scripts/riverside_park.gd")
const River := preload("res://scripts/river.gd")
var river:=River.new()
var ocean:=preload("res://scripts/coastal_water.gd").new()
const CELL := 23.0
# Three level commercial plots with their doors facing a through road.
# Port Puff, Windward Heights and Belcher Bay each get one curb stop.
const PALACES:=[Vector2i(-30,-8),Vector2i(4,-22),Vector2i(21,16)]
# South Breeze, Palm Springs and Port Puff. Even rows face the through road.
const PIZZERIAS:=[Vector2i(-1,14),Vector2i(29,-6),Vector2i(-24,-16)]
const DINERS:=PALACES+PIZZERIAS
const PIZZA_HEIGHT:=5.6
const BLOCK := 46.0
const REACH := 21
const BEACH_ROAD := 39.0
const GRID := 96
const AVENUES := ["SOUTH BREEZE", "PORT PUFF", "THE GASWORKS", "WINDWARD HEIGHTS", "PALM SPRINGS", "BELCHER BAY"]
var lots: Dictionary[Vector2i,Rect2] = {}
var doors:Dictionary[Vector2i,Vector3]={}
var heights: Dictionary[Vector2i,float] = {}
# Keep the occupied plate dimensions alongside the exterior, in local
# metres. Roof lanterns and antenna supports aren't habitable floors.
var plates:Dictionary[Vector2i,Dictionary]={}
var palms: Dictionary[Vector2i,Vector2] = {}
var parks: Dictionary[Vector2i,bool] = {}
var coast := PackedVector2Array()
var loop := PackedVector2Array()
var coast_grid := AStarGrid2D.new()
var grid := Image.create(GRID, GRID*5, false, Image.FORMAT_RGBAF)
var atlas: ImageTexture
var traced := true
var _city: Node3D
var _groups := {}
# Discarded after batching. Marks the slab directly supporting the equipment.
var _roof_stamps:Dictionary[Vector2,Vector2]={}
var _cube := BoxMesh.new()
var suburbs:=preload("res://scripts/neighborhoods.gd").new()
var courts:=preload("res://scripts/courtyards.gd").new()
var crowns:=preload("res://scripts/sky_crowns.gd").new()
const PENTHOUSES:={
	&"BeaconRoom":preload("res://assets/detail/BeaconRoom.res"),
	&"CascadeVent":preload("res://assets/detail/CascadeVent.res"),
	&"RadioShaft":preload("res://assets/detail/RadioShaft.res")
}
var mechanical:=ShaderMaterial.new()
var frames:=preload("res://scripts/tower_frames.gd").new()
var upper_floors:=preload("res://scripts/upper_floors.gd").new()
var _trim := ShaderMaterial.new()
var _solar:=ShaderMaterial.new()
var _elements := ShaderMaterial.new()
var _rng := RandomNumberGenerator.new()

# Positive on land. Match the beach, breaker and highway in outer_terrain.
static func inland(p: Vector2) -> float:
	var r:float=700.0*(p/Vector2(834.0,667.0)).length()
	var u:Vector2=p*clampf(700.0/maxf(1.0,r),0.8,1.25)
	return 700.0-r+39.0*sin(u.y*0.0084+0.9)*cos(u.x*0.0063)+31.0*sin(u.x*0.013+u.y*0.005)+12.0*cos(u.y*0.023-u.x*0.010)

static func shore(angle: float, offset := 0.0) -> Vector2:
	var dir := Vector2.from_angle(angle)
	var radius:=1.0/(dir/Vector2(834.0,667.0)).length()
	var adjustment:=inland(dir*radius)-offset
	var point:=dir*radius*(1.0+adjustment/700.0)
	# Beyond the coast the offshore turbine line can reach the clamp.
	if absf(inland(point)-offset)>0.05:
		for i in 4: point+=dir*(inland(point)-offset)
	return point

static func district(p: Vector2) -> int:
	if p.y > 285: return 0 if p.x < 140 else 5
	if p.x < -350: return 1
	if p.y < -310: return 3
	if p.x > 330: return 4
	return 2

func routes() -> AStarGrid2D:
	if coast_grid.region.has_area():
		return coast_grid
	# One conservative, lazy grid for all out-of-town traffic. Every fifth
	# cell falls exactly on the centre of a through road or an intersection.
	coast_grid.region=Rect2i(-206,-168,413,337)
	coast_grid.cell_size=Vector2.ONE*4.6
	coast_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	coast_grid.update()
	for x in range(-206,207):
		for z in range(-168,169):
			var pos:=Vector2(x,z)*4.6
			if maxf(absf(pos.x),absf(pos.y))<120.0:
				if not _city.clear_at(Vector3(pos.x,0.0,pos.y),1.18): coast_grid.set_point_solid(Vector2i(x,z))
			else:
				if z==10 and x>=35 and x<=55 and x!=40 and _city.clear_at(Vector3(pos.x,0,pos.y),1.28):continue
				var lane:=minf(minf(absf(pos.x),absf(pos.y)),minf(absf(fposmod(pos.x,46.0)-23.0),absf(fposmod(pos.y,46.0)-23.0)))
				var depth:=inland(pos)
				if River.blocks(pos,1.28) or depth<21.0 or (lane>0.2 and absf(depth-BEACH_ROAD)>6.0 and Avenues.distance_to_road(pos)>4.5):
					coast_grid.set_point_solid(Vector2i(x,z))
	return coast_grid

func _record(tile: Vector2i, bounds: Rect2, roof: float, tone: Color) -> void:
	var k := tile + Vector2i(GRID/2,GRID/2)
	if grid.get_pixel(k.x,k.y+GRID).r >= roof:
		return
	grid.set_pixel(k.x,k.y,Color(bounds.position.x,bounds.position.y,bounds.end.x,bounds.end.y))
	grid.set_pixel(k.x,k.y+GRID,Color(roof,tone.r,tone.g,tone.b))

# The first three planes hold ground footprints, roof and tint, and palms.
# The final two carry the elevated footprint and its floor datum. Keep
# these in the same texture for renderers with limited sampler slots.
func _record_plates()->void:
	for tile:Vector2i in plates:
		var k:=tile+Vector2i(GRID/2,GRID/2)
		var plate:Dictionary=plates[tile]
		var base:Vector3=plate.base
		var center:Vector3=base+plate.setback
		var half:Vector3=plate.upper*.5
		var terrace:float=plate.podium*plate.pitch
		grid.set_pixel(k.x,k.y+3*GRID,Color(center.x-half.x,center.z-half.z,center.x+half.x,center.z+half.z))
		grid.set_pixel(k.x,k.y+4*GRID,Color(base.y,terrace,1.+plate.style,plate.floors))

func trace_core() -> void:
	for mass: AABB in _city.street_shadows.volumes:
		if minf(mass.size.x,mass.size.z) < 3.8 or mass.end.y < 2.2:
			continue
		var tile := Vector2i(floori(mass.get_center().x/CELL),floori(mass.get_center().z/CELL))
		var center := (Vector2(tile)+Vector2.ONE*0.5)*CELL
		var half := Vector2(maxf(4.55,mass.size.x/2.0),maxf(4.55,mass.size.z/2.0))
		var tone := Color("bc8768").lerp(Color("62809b"),float(posmod(tile.x*7+tile.y*13,9))*0.125)
		_record(tile,Rect2(center-half,half*2.0),mass.end.y,tone)
	var beacon:Node3D=_city.get_node_or_null("CoastalLandmarks/EastPointLight")
	if beacon:
		var at:=Vector2(beacon.position.x,beacon.position.z)
		var bounds:=Rect2(at-Vector2.ONE*3.8,Vector2.ONE*7.6)
		for x in range(floori(bounds.position.x/CELL),floori(bounds.end.x/CELL)+1):
			for y in range(floori(bounds.position.y/CELL),floori(bounds.end.y/CELL)+1):
				_record(Vector2i(x,y),bounds,25.0,Color("eadbc5"))
	_record_plates()
	preload("res://scripts/reflected_shops.gd").place(grid,GRID)
	atlas=ImageTexture.create_from_image(grid)
	RenderingServer.global_shader_parameter_set("gas_grid",atlas)
	set_tracing(traced)

# The directory is built after the district batches. One byte per parcel
# identifies a home or an office without separating these shared surfaces.
func floor_map(book:RefCounted)->Image:
	var usage:=Image.create(GRID,GRID,false,Image.FORMAT_R8)
	usage.fill(Color.BLACK)
	for entry:Dictionary in book.fronts:
		var tile:Vector2i=book.grid(entry.step)
		if not plates.has(tile):continue
		var variant:=posmod(entry.id,4)
		if entry.zone=="office":variant+=4
		elif entry.zone!="house":continue
		var pixel:=tile+Vector2i(GRID/2,GRID/2)
		usage.set_pixelv(pixel,Color((variant+1)/255.,0.,0.))
	return usage

func ground_floors(book:RefCounted)->void:
	_elements.set_shader_parameter("occupancy",ImageTexture.create_from_image(floor_map(book)))
	_elements.set_shader_parameter("drapery",preload("res://assets/detail/drapery.res"))

func set_tracing(enabled: bool) -> void:
	traced = enabled
	RenderingServer.global_shader_parameter_set("gas_rt",enabled)

var sky_strength := 1.0

func sunlight(light: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("gas_sun", Vector4(light.x,light.y,light.z,sky_strength))

func sky(light: Vector3, high: Color, low: Color, day: float) -> void:
	sky_strength = day
	sunlight(light)
	if suburbs.paint.shader:
		suburbs.paint.set_shader_parameter("wet",_city.wet)
		suburbs.joinery.set_shader_parameter("wet",_city.wet)
	if _trim.shader!=null:_trim.set_shader_parameter("wet",_city.wet)
	RenderingServer.global_shader_parameter_set("gas_sky",Vector3(high.r,high.g,high.b))
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(low.r,low.g,low.b))

func open_at(p: Vector2, radius: float, tile: Vector2i, entering_water:=false) -> bool:
	if River.blocks(p,radius,entering_water):return false
	if not entering_water and inland(p)<2.2+radius:return false
	if lots.has(tile) and lots[tile].grow(radius).has_point(p): return false
	if palms.has(tile) and palms[tile].distance_squared_to(p)<(0.23+radius)*(0.23+radius): return false
	return true

# Batch each sector independently for frustum and distance culling. Repeated
# geometry is GPU instanced. No per-frame scene rebuilding when driving.
func _instance(kind: StringName, at: Vector3, size: Vector3, data: Color, yaw := 0.0, first_floor := 0, frame_form := -1) -> void:
	if kind in [&"SeaOats",&"Grass",&"OatShade"]:
		if absf(at.x-River.AXIS)<17.0:return
		if preload("res://scripts/dunes.gd").boarding(Vector2(at.x,at.z)):return
		at.y+=Relief.ground(at)
	# Smaller vegetation batches prevent an entire block of dense grass or
	# palm fronds switching detail as one. Architecture keeps broad sectors.
	var span:=57.5 if kind in courts.LOADS or kind in [&"Grass",&"SeaOats",&"Fronds",&"Towels",&"GardenFern",&"GardenLaurel",&"HouseCoolers"] or kind in suburbs.FITTINGS else 115.
	var sector:=Vector2i(floori(at.x/span),floori(at.z/span))
	if kind in upper_floors.CROWNS or kind in crowns.TYPES or kind in frames.KINDS or kind in PENTHOUSES:
		sector=Vector2i(floori(at.x/345.)+150,floori(at.z/345.))
	if span<100.:sector.x+=100
	if not _groups.has(sector): _groups[sector] = {}
	var batch: Dictionary = _groups[sector]
	if not batch.has(kind): batch[kind] = []
	var entry:=[Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),at),data]
	if kind==&"Towers":
		# Leave the four skin channels for palette and glazing IDs. The
		# red channel names the installed steelwork and alpha identifies
		# the floors supporting balconies. A plain tower stays white.
		entry.append(Color(1.-(frame_form+1)/8.,1.,1.,1.-first_floor/64.))
	batch[kind].append(entry)

func stamp_roof(at:Vector3,kind:int,size:float)->void:
	var stamp:=kind*32+clampi(roundi(size*16.),1,31)
	_roof_stamps[Vector2(at.x,at.z)]=Vector2(at.y,stamp/128.)

func _batch(parent: Node3D, kind: StringName, entries: Array, finish: Material, source: Mesh, distance: float, start := 0.0, bounds := AABB()) -> void:
	if source==_cube and kind in [&"Towers",&"Shops"] and not doors.is_empty():
		# A few addresses have an actual entrance. Isolate these before
		# forming the much larger batches of closed buildings.
		for j in range(entries.size()-1,-1,-1):
			var t:Transform3D=entries[j][0]
			if t.origin.y-t.basis.y.length()*.5>.04:continue
			var cell:=Vector2i(floori(t.origin.x/23.),floori(t.origin.z/23.))
			if not doors.has(cell):continue
			var mesh:=preload("res://scripts/doorway_mesh.gd").new().open_wall(t,doors[cell])
			var branch:=Node3D.new()
			branch.name="Entrance_"+str(j)+"_"+String(kind)
			parent.add_child(branch)
			_batch(branch,kind,[entries.pop_at(j)],finish,mesh,distance,start)
		if entries.is_empty():return
	var draw := MultiMesh.new()
	draw.mesh = source
	draw.transform_format = MultiMesh.TRANSFORM_3D
	draw.use_custom_data = true
	draw.use_colors = true
	draw.instance_count = entries.size()
	var elevation:=crowns.TYPES.find(kind)
	for i in entries.size():
		draw.set_instance_transform(i,entries[i][0])
		var vertex:Color=entries[i][2] if kind==&"Towers" else Color.WHITE
		if elevation>=0:vertex.a=1.-(elevation+1)/16.
		if kind==&"Trim":
			var point:Vector3=entries[i][0].origin
			var stamp:Vector2=_roof_stamps.get(Vector2(point.x,point.z),Vector2.INF)
			if absf(stamp.x-point.y)<.29:vertex.a=stamp.y
		draw.set_instance_color(i,vertex)
		draw.set_instance_custom_data(i,entries[i][1])
		if kind == &"Sunshades":
			_city.street_objects.bind_shade(entries[i][0].origin,draw,i)
	var part := MultiMeshInstance3D.new()
	part.name = kind
	part.multimesh = draw
	part.material_override = finish
	if bounds.has_volume():
		part.custom_aabb = bounds
	part.visibility_range_end = distance
	part.visibility_range_begin = start
	if distance > 0.0 and start == 0.0 and kind != &"Fronds":
		part.visibility_range_end_margin = 15.0
	if start > 0.0 or PENTHOUSES.has(kind) or crowns.shapes.has(kind) or frames.shapes.has(kind) or upper_floors.meshes.has(kind) or kind in [&"Trim",&"AirHandlers",&"SolarRacks",&"SeaOats",&"OatShade",&"Grass",&"HouseCoolers"]: part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A parcel at the near edge of a sector can be several houses closer
	# than its centre. Cover that edge before fading the small fittings.
	if distance>0. and start==0. and kind not in [&"Fronds",&"Trim"]:
		var half_span:Vector3=draw.get_aabb().size*.5
		part.visibility_range_end+=minf(52.,Vector2(half_span.x,half_span.z).length())
		preload("res://scripts/street_detail.gd").soften(part,clampf(distance*.14,16.,48.))
	if crowns.shapes.has(kind) or frames.shapes.has(kind) or PENTHOUSES.has(kind) or upper_floors.meshes.has(kind):
		part.lod_bias=1.45
	parent.add_child(part)
	if kind in suburbs.FITTINGS or kind==&"Fronds":
		# Keep each caster on the coarse silhouette even at the front step.
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var proxy:=MultiMeshInstance3D.new()
		proxy.name=String(kind)+"Shadow"
		var copies:=MultiMesh.new()
		if kind==&"Fronds":
			copies.mesh=source.get_meta("grove")
			proxy.material_override=finish
			proxy.custom_aabb=bounds
		else:
			copies.mesh=source.get_meta("caster")
		copies.transform_format=MultiMesh.TRANSFORM_3D
		copies.instance_count=entries.size()
		for i in entries.size():copies.set_instance_transform(i,entries[i][0])
		proxy.multimesh=copies
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		proxy.visibility_range_end=distance
		proxy.visibility_range_end_margin=15.
		parent.add_child(proxy)

func _palm(tile: Vector2i, at: Vector2, high: float) -> void:
	if palms.has(tile): return
	if Avenues.distance_to_road(at)<6.4:
		_rng.randf()
		return
	palms[tile]=at
	grid.set_pixel(tile.x+48,tile.y+240,Color(at.x,at.y,high,1.0))
	var stem := Vector3(at.x,Relief.altitude(at),at.y)
	_instance(&"Fronds",stem,Vector3.ONE*high,Color.WHITE,_rng.randf()*TAU)
	_city.register_camera_prop(_city,stem+Vector3.UP*2.2*high,Vector3(0.35,4.4*high,0.35))

func _parcel(tile: Vector2i, center: Vector2, zone: int, beach: float) -> void:
	var style := _rng.randi_range(0,2)
	var highrise := zone == 3 or zone == 2
	if zone == 1: style = 0
	if zone == 3: style = 2
	if zone == 0 or zone == 4: style = 1
	var height := 3.08 * _rng.randi_range(2,6)
	if highrise: height += 3.08*_rng.randi_range(1,15)
	if zone == 1: height = 3.08*_rng.randi_range(2,4)
	if beach<157.0: height=minf(height,9.24)
	if style==2 and beach>190.0 and _rng.randf()<0.13: height+=30.8
	var half := Vector2(_rng.randf_range(4.7,6.45),_rng.randf_range(4.8,6.4))
	if Avenues.distance_to_road(center)<14.6:
		# Skip the same tint and trim draws so the rest of the skyline stays put.
		for i in 3: _rng.randf()
		_rng.randi_range(0,4)
		return
	var bounds := Rect2(center-half,half*2)
	if tile in DINERS:
		# Use the same 9 m footprint as the downtown walk-in shop. Keep
		# the parcel in the collision, road and atlas indexes while the
		# full city lot supplies its own glass, pavement, door and signs.
		var midpoint:=(Vector2(tile)+Vector2.ONE*.5)*CELL
		bounds=Rect2(midpoint-Vector2.ONE*4.5,Vector2.ONE*9.)
		lots[tile]=bounds
		var pizza:=tile in PIZZERIAS
		heights[tile]=PIZZA_HEIGHT if pizza else 3.97
		_record(tile,bounds,heights[tile],Color("ba3827" if pizza else "eddfc5"))
		for i in 3:_rng.randf()
		_rng.randi_range(0,4)
		return
	lots[tile]=bounds
	var base := Vector3(center.x,Relief.altitude(center),center.y)
	if suburbs.develop(self,tile,center,base):
		# Keep the positions of all subsequent plots and their palm trees.
		for i in 3:_rng.randf()
		_rng.randi_range(0,4)
		return
	heights[tile]=height+base.y
	# Step solid stone foundations into the slope. Every floor above
	# remains level, even across opposite sides of a large footprint.
	if base.y>0.001:
		_instance(&"Trim",base+Vector3.DOWN*1.21,Vector3(half.x*2+.13,2.56,half.y*2+.13),Color("8d8279"))
	var tint := Color(upper_floors.classify(tile,style),_rng.randf(),_rng.randf(),1.0)
	var finish_id:=Finishes.pick(tile,style,tint.b)
	tint.a=finish_id/15.
	var swatch:Array=Finishes.FINISHES[finish_id]
	var paint:Color=swatch[0]
	var coat:Color=swatch[1]
	var inlay:Color=swatch[2]
	_record(tile,bounds,height+base.y,paint.lerp(coat,.34 if style==2 else .15).darkened(_rng.randf()*.14))
	_city.register_camera_prop(_city,base+Vector3.UP*height*0.5,Vector3(half.x*2+0.22,height+1,half.y*2+0.22))
	# Vary silhouettes without consuming extra random draws. The lot's
	# collision envelope, road clearance and neighbouring parcels stay put.
	var accent: Color = [Color("cd5b37"),Color("e6d4b6"),Color("267883"),Color("dba04b"),Color("48749c")][_rng.randi_range(0,4)]
	var form := clampi(int(tint.g*7.0),0,6)
	var crown := clampi(int(tint.b*5.0),0,4)
	var flip := -1.0 if posmod(tile.x+tile.y,2)==0 else 1.0
	var pale:=inlay.lerp(Color("f5e6cf"),.42 if style==1 else .18)
	var frame:=paint.lerp(Color("111c30"),.63 if style==2 else .52)
	var footprint := Vector3(half.x*2,0.0,half.y*2)
	var upper := footprint
	var offset := Vector3.ZERO
	var podium := 0.0
	var tall := height>24.0
	var framing:int=form if frames.eligible(style,roundi(height/3.08)) else -1
	if tall and form in [0,2,3,5]:
		# Set back only on boundaries between whole floors. Balcony
		# apartments retain a full plate underneath their lower terraces.
		var floor_count := roundi(height/3.08)
		var first := maxi(7 if style==1 else 3,roundi(floor_count*(0.31+0.43*tint.b)))
		podium=3.08*mini(first,floor_count-2)
		_instance(&"Towers",base+Vector3.UP*(podium*0.5-0.05),footprint+Vector3.UP*(podium+0.10),tint,0.,0,framing)
		if framing<0:
			_instance(&"Trim",base+Vector3.UP*podium,footprint+Vector3(0.76,0.48,0.76),pale)
			_instance(&"Trim",base+Vector3.UP*(podium-0.32),footprint+Vector3(0.35,0.19,0.35),frame)
		if form==0:
			upper*=Vector3(0.76,1.0,0.8)
		elif form==2:
			upper*=Vector3(0.61,1.0,0.92)
			offset.x=(footprint.x-upper.x)*0.46*flip
		elif form==3:
			upper*=Vector3(0.93,1.0,0.67)
			offset.z=(footprint.z-upper.z)*0.46*flip
		else:
			upper*=Vector3(0.73,1.0,0.73)
			offset=Vector3(half.x*0.20*flip,0.0,-half.y*0.19*flip)
		upper_floors.build(self,tile,style,base,footprint,tint,inlay,0,roundi(podium/3.08))
	plates[tile]={
		"floors":roundi(height/3.08),"podium":roundi(podium/3.08),
		"base":base,"size":footprint,"upper":upper,"setback":offset,
		"finish":finish_id,"style":style,"pitch":3.08,"tower":tall,"framing":framing
	}
	var shaft := height-podium
	upper_floors.build(self,tile,style,base+offset+Vector3.UP*podium,upper,tint,inlay,roundi(podium/3.08),roundi(shaft/3.08))
	_instance(&"Towers",base+offset+Vector3.UP*(podium+shaft*0.5-0.05),upper+Vector3.UP*(shaft+0.10),tint,0.,roundi(podium/3.08),framing)
	var roof := base+offset+Vector3.UP*height
	# The trim is centred on the datum. Locate the bearing surface of
	# each setback separately, including screened and illuminated caps.
	var landing:=minf(upper.x,upper.z)
	var deck:=.18
	var ornamental:=false
	if framing>=0:
		frames.fit(self,tile,plates[tile],form,tint.b)
	elif height>10.0 and form in [1,4,6]:
		# Pier towers and horizontal slab towers form distinct silhouettes
		# even after the near-field glazing and interior detail fade.
		if form==4:
			for slab in range(2,roundi(height/3.08),3):
				_instance(&"Trim",base+Vector3.UP*slab*3.08,upper+Vector3(1.11,0.34,1.11),pale)
		elif form==1:
			for dx: float in [-1.0,1.0]:
				for dz: float in [-1.0,1.0]:
					_instance(&"Trim",base+Vector3(dx*half.x,(height+3.35)*0.5,dz*half.y),Vector3(0.64,height-2.91,0.64),pale)
		else:
			# Opaque service tower and a narrow metal reveal on one side.
			var core := base+Vector3((half.x-0.8)*flip,(height+3.72)*0.5,half.y-0.68)
			_instance(&"Trim",core,Vector3(2.23,height-2.88,2.06),frame)
			_instance(&"Trim",core+Vector3(-flip*0.94,0,1.07),Vector3(0.19,height-2.9,0.18),pale)
	_instance(&"Trim",roof,upper+Vector3(0.58,0.36,0.58),frame if form in [2,4,6] else pale)
	if WORKS.has(tile):
		var site:Array=WORKS[tile]
		_instance(site[0],roof+Vector3.UP*deck,Vector3.ONE,site[2],site[1])
		ornamental=true
	elif tall:ornamental=crowns.mount(self,tile,style,roof,upper,height,tint)
	if tall and not ornamental:
		if crown==0:
			# A broad projecting roof over a dark, recessed mechanical floor.
			_instance(&"Trim",roof+Vector3.UP*0.98,upper*0.87+Vector3.UP*1.87,Color("39474d"))
			roof.y+=2.05
			deck=.14
			_instance(&"Trim",roof,upper+Vector3(1.03,0.28,1.03),pale)
		elif crown==1:
			# Two stepped, opaque bands on older masonry towers.
			_instance(&"Trim",roof+Vector3.UP*0.81,upper*0.89+Vector3.UP*1.6,pale)
			_instance(&"Trim",roof+Vector3.UP*2.27,upper*0.68+Vector3.UP*1.43,frame)
			roof.y+=3.01
			landing*=.68
			deck=-.025
		elif crown==2 or crown==3:
			var cap_height := 3.08 if crown==2 else 6.16
			var cap := upper*Vector3(0.72,1.0,0.81)
			roof.x+=upper.x*flip*0.087
			_instance(&"Towers",roof+Vector3.UP*(cap_height*0.5-0.05),cap+Vector3.UP*(cap_height+0.1),tint,0.,64)
			roof.y+=cap_height
			landing=minf(cap.x,cap.z)
			deck=.155
			_instance(&"Trim",roof,cap+Vector3(0.48,0.31,0.48),Color(accent,0.25))
		else:
			# Pair of offset service cores with horizontal screening.
			for s: float in [-1.0,1.0]:
				var h := 3.43+1.57*s*flip
				var top := roof+Vector3(upper.x*s*0.208,h*0.5,0)
				_instance(&"Trim",top,Vector3(upper.x*0.395,h,upper.z*0.68),frame if s<0 else pale)
				_instance(&"Trim",top+Vector3.UP*h*0.5,Vector3(upper.x*0.41,0.26,upper.z*0.72),pale)
			roof.x+=upper.x*flip*0.208
			roof.y+=5.0
		if crown in [0,1]:
			ornamental=upper_floors.crown(self,tile,style,roof,upper,height,tint,inlay)
		if height>37.0 and not ornamental:
			var signature:=posmod(tile.x*5+tile.y*7+finish_id,6)
			var light_strip:=Color(inlay,.24)
			var edge:=Vector3(upper.x,0,upper.z)
			# Keep the same equipment pads and mast clearances. The luminous
			# channels now sit on continuous folded metal, including at a distance.
			if signature==0 or signature==3:
				var size:=edge*(.52 if crown!=4 else .34)
				_instance(&"BeaconRoom",roof,Vector3(size.x/5.,1.,size.z/5.),Color(inlay,.125))
				_instance(&"Trim",roof+Vector3.UP*4.34,size+Vector3(.74,.29,.74),inlay)
				roof.y+=4.5
				landing=minf(size.x,size.z)+.74
				deck=-.015
			elif signature==1 and crown!=4:
				_instance(&"CascadeVent",roof,Vector3(edge.x/10.,1.,edge.z/10.),Color(inlay,.5))
				var ledge:=edge*.34
				_instance(&"Trim",roof+Vector3.UP*4.64,ledge+Vector3(.21,.19,.21),inlay)
				roof.y+=4.65
				landing=minf(ledge.x,ledge.z)+.21
				deck=.085
			elif signature==2 and crown!=4:
				landing=minf(landing,upper.x*.56-1.45)
				for s:float in [-1.,1.]:
					var pier:=roof+Vector3(upper.x*.28*s,0,0)
					_instance(&"RadioShaft",pier,Vector3(1.,1.,edge.z*.1),Color(inlay,.875))
			elif crown==0 or crown==1:
				deck=.29
				_instance(&"Trim",roof+Vector3.UP*.21,edge*(.69 if crown==1 else 1.0)+Vector3(.44,.16,.44),light_strip)
		if height>53 and crown!=0 and not ornamental:
			var mast := 4.3+7.1*tint.g
			_instance(&"Trim",roof+Vector3.UP*mast*0.5,Vector3(0.22,mast,0.22),Color("8b969e"))
			_instance(&"Trim",roof+Vector3.UP*mast,Vector3.ONE*0.47,Color(1,0.11,0.11,0.12))
	if not tall:
		ornamental=upper_floors.crown(self,tile,style,roof,upper,height,tint,inlay)
	if not ornamental and (not tall or crown!=4):
		# The furthest foot is 2.414 m from centre in the Blender model.
		# Keep a service gap on every side, even between the paired masts.
		var scale_xz:=minf(minf(upper.x,upper.z)/8.,landing/5.34)
		var rise:=minf((1.939-deck)/1.862,clampf(scale_xz,.69,1.))
		stamp_roof(roof,0,scale_xz)
		_instance(&"AirHandlers",roof+Vector3.UP*deck,Vector3(scale_xz,rise,scale_xz),pale)
		# Keep roof furniture off narrow setbacks, masts and shaped caps.
		# Use the address instead of consuming another city RNG sample.
		var setback:=upper.z*.5-1.074
		if not tall and upper.x>7. and setback>2.45*scale_xz+1. and posmod(tile.x*31+tile.y*13,7)<3:
			var side:=1. if posmod(tile.y,2)==0 else -1.
			_instance(&"SolarRacks",roof+Vector3(0.,deck,side*setback),Vector3.ONE,pale)
	_instance(&"Shops",base+Vector3.UP*1.61,Vector3(half.x*2+0.11,3.22,half.y*2+0.11),accent)
	_instance(&"Trim",base+Vector3.UP*3.25,Vector3(half.x*2+1.32,0.22,half.y*2+1.32),accent)
	for dx: float in [-1.0,1.0]:
		for dz: float in [-1.0,1.0]:
			_instance(&"Detail",base+Vector3(dx*half.x,1.54,dz*half.y),Vector3(0.44,3.2,0.44),Color("b4b2a3"))

func build(city: Node3D) -> void:
	_city=city
	_rng.seed=660801
	lift_finish.shader=preload("res://scripts/tower_crane.gdshader")
	suburbs.prepare()
	_city.skyline_buildings.shader = preload("res://scripts/distant_buildings.gdshader")
	_city._frontage.skin_skyline(_city.skyline_buildings)
	var surface: ShaderMaterial = _city.outer_terrain
	surface.shader = preload("res://scripts/outer_terrain.gdshader")
	preload("res://scripts/surface_library.gd").asphalt(surface)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("impacts",load("res://assets/detail/capillary_wave.res"))
	preload("res://scripts/surface_library.gd").pavers(surface)
	# One linear sampler holds AO, roughness and height for all three
	# scanned ground materials. Compiled offline in docs/pack-terrain.gd.
	surface.set_shader_parameter("connectors", PackedVector4Array(Avenues.ROUTES))
	surface.set_shader_parameter("terrain_relief", preload("res://assets/materials/terrain_relief.res"))
	surface.set_shader_parameter("road",preload("res://assets/materials/asphalt_03_diff.jpg"))
	surface.set_shader_parameter("road_norm",preload("res://assets/materials/asphalt_03_nor_gl.jpg"))
	surface.set_shader_parameter("sand",preload("res://assets/materials/sand_01_diff.jpg"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("seashells",load("res://assets/detail/scallops.res"))
	surface.set_shader_parameter("sand_norm",preload("res://assets/materials/sand_01_nor_gl.jpg"))
	surface.set_shader_parameter("grass",preload("res://assets/materials/leafy_grass_diff.jpg"))
	surface.set_shader_parameter("grass_norm",preload("res://assets/materials/leafy_grass_nor_gl.jpg"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		surface.set_shader_parameter("blade_normals",load("res://assets/detail/cutgrass.res"))
	surface.set_shader_parameter("soil",preload("res://assets/materials/brown_mud_leaves_01_diff.jpg"))
	surface.set_shader_parameter("paving",preload("res://assets/materials/gravel_concrete_03_diff.jpg"))
	surface.set_shader_parameter("paving_norm",preload("res://assets/materials/gravel_concrete_03_nor_gl.jpg"))
	mechanical.shader=preload("res://scripts/mechanical_room.gdshader")
	mechanical.set_shader_parameter("brightwork",preload("res://assets/detail/brightwork.res"))
	_trim.shader=preload("res://scripts/island_trim.gdshader")
	_solar.shader=preload("res://scripts/solar_roof.gdshader")
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		_solar.set_shader_parameter("finish_solar_cells",load("res://assets/detail/solar_cells.res"))
		preload("res://scripts/surface_library.gd").membrane(_trim)
		_trim.set_shader_parameter("edge_strips",preload("res://assets/detail/skyline_edges.res"))
	preload("res://scripts/surface_library.gd").rooms(_trim)
	preload("res://scripts/surface_library.gd").glass(_trim)
	_trim.set_shader_parameter("stone",preload("res://assets/materials/white_stucco_02_diff.jpg"))
	_elements=_trim.duplicate()
	_elements.set_shader_parameter("stores",true)
	_elements.set_shader_parameter("stock_sheet",preload("res://assets/market_stock.res"))
	_elements.set_shader_parameter("card_sheet",preload("res://assets/market_cards.res"))
	var root := Node3D.new()
	root.name="GulfOfGas"
	city.add_child(root)
	Relief.mount(root,surface)
	ocean.build(root,self)
	for k in 384:
		coast.append(shore(TAU*k/384.0))
		loop.append(shore(TAU*k/384.0,BEACH_ROAD))
	for x in range(-REACH,REACH):
		for z in range(-REACH,REACH):
			if absi(x)<=2 and absi(z)<=2: continue
			if x==3:continue
			if RiversidePark.owns(Vector2i(x,z)):continue
			var mid := Vector2(x,z)*BLOCK
			var land := inland(mid)
			if land < -19: continue
			var zone := district(mid)
			var green := (_rng.randf() < (0.30 if zone == 0 else 0.11))
			if green: parks[Vector2i(x,z)] = true
			for n in 4:
				var corner := Vector2(1 if n%2 else -1,1 if n>=2 else -1)
				var at := mid+corner*11.22
				var tile := Vector2i((at/CELL).floor())
				var beach := inland(at)
				if absf(beach-BEACH_ROAD)<22.0 or beach<5: continue
				if city.NORTH_TERRACE_BOUNDS.grow(7.0).has_point(at): continue
				if beach<76 or green:
					var grove := at + Vector2(_rng.randf_range(-3.2,3.2),_rng.randf_range(-3.2,3.2))
					if absf(inland(grove)-BEACH_ROAD)>11 and inland(grove)>5:
						_palm(tile,grove,_rng.randf_range(0.83,1.87))
					continue
				_parcel(tile,at,zone,beach)
				if _rng.randf()<0.43:
					_palm(tile,mid+corner*17.52,_rng.randf_range(0.85,1.41))
	# Fill the triangular islands between the old grid and new curves.
	for id in Avenues.ROUTES.size():
		for j in range(1,29):
			var pt:=Avenues.at(id,j/29.)
			var normal:=(Avenues.at(id,(j+1)/29.)-Avenues.at(id,(j-1)/29.)).normalized().orthogonal()
			for side:float in [-1.,1.]:
				var p:=pt+normal*8.21*side
				var key:=Vector2i((p/CELL).floor())
				if lots.has(key) or palms.has(key) or Avenues.distance_to_grid(p)<7.8:continue
				_palm(key,p,_rng.randf_range(.96,1.53))
	var dunes:=preload("res://scripts/dunes.gd").new()
	dunes.populate(city)
	RiversidePark.new().build(city)
	river.build(city)
	courts.build(self)
	var labels := preload("res://scripts/island_streets.gd").new().build(city)
	for sector in _groups:
		var block := Node3D.new()
		block.name="Quarter_%d_%d"%[sector.x,sector.y]
		root.add_child(block)
		var group: Dictionary = _groups[sector]
		for key in group:
			if key in courts.LOADS:
				_batch(block,key,group[key],city.boulevard.districts.finish,courts.LOADS[key],150.)
				continue
			if key==&"Trunks":
				_batch(block,key,group[key],city.bark,city.leaves.trunks[3],239.)
				continue
			if key in suburbs.BORDERS:
				var species:int=2 if key==&"GardenFern" else 1 if key==&"GardenTree" else 0
				var model:int=5 if key==&"GardenFern" else 3 if key==&"GardenTree" else 4
				_batch(block,key,group[key],city.leaves.finishes[species],city.leaves.crowns[model],239. if key==&"GardenTree" else 116.)
				continue
			if key==&"HouseCoolers":
				_batch(block,key,group[key],city.boulevard.cooling,city.boulevard.CONDENSER,124.)
				continue
			if key in suburbs.FITTINGS:
				_batch(block,key,group[key],suburbs.joinery,suburbs.models[key],177.)
				continue
			if suburbs.models.has(key):
				_batch(block,key,group[key],suburbs.paint,suburbs.models[key],.0 if key in suburbs.BASES else 177.)
				continue
			if LIFTS.has(key):
				_batch(block,key,group[key],lift_finish,LIFTS[key],.0)
				continue
			if frames.shapes.has(key):
				_batch(block,key,group[key],frames.finish,frames.shapes[key],0.)
				continue
			if PENTHOUSES.has(key):
				_batch(block,key,group[key],mechanical,PENTHOUSES[key],0.)
				continue
			if crowns.shapes.has(key):
				_batch(block,key,group[key],crowns.finish,crowns.shapes[key],0.)
				continue
			if upper_floors.meshes.has(key):
				var finish:=upper_floors.clock if key==&"ClockTowers" else upper_floors.material
				_batch(block,key,group[key],finish,upper_floors.meshes[key],upper_floors.REACH[key])
				continue
			match key:
				&"SeaOats":
					_batch(block,key,group[key],dunes.meadow,dunes.blade,108)
					_batch(block,&"OatShade",group[key],city.prop_shadow_material,dunes.shade,108)
				&"Grass": _batch(block,key,group[key],dunes.meadow,dunes.low_grass,108)
				&"Sunshades": _batch(block,key,group[key],dunes.finish,dunes.PARASOL,298)
				&"Towels": _batch(block,key,group[key],dunes.finish,dunes.TOWEL,110)
				&"Towers": _batch(block,key,group[key],_city.skyline_buildings,_cube,0.0)
				&"Trim": _batch(block,key,group[key],_trim,_cube,1160)
				&"AirHandlers": _batch(block,key,group[key],_city.office_shell.surface,HANDLER,622.)
				&"SolarRacks": _batch(block,key,group[key],_solar,SOLAR,622.)
				&"Detail": _batch(block,key,group[key],_trim,_cube,362)
				&"Shops":
					for property: Array in group[key]:
						var p: Vector3 = property[0].origin
						var tile := Vector2i((Vector2(p.x,p.z)/CELL).floor())
						property[1].a = float(labels[tile])/383.
					_batch(block,key,group[key],_elements,_cube,538)
				&"Fronds":
					# Plant a grove of the same species per sector. Preserve
					# the pair of draws and one shared shadow batch.
					var species:int=city.boulevard.palm_species(group[key][0][0].origin)
					var tree_mesh:ArrayMesh=city.boulevard._make_palm(false,species)
					var crown: AABB = city.boulevard.palm_bounds(species)
					var bounds: AABB = group[key][0][0] * crown
					for tree: Array in group[key]:
						bounds = bounds.merge(tree[0] * crown)
					var changeover: float = city.boulevard.PALM_SWITCH + minf(32.0, bounds.size.length() * 0.5)
					_batch(block,key,group[key],city.boulevard._palm_finish,tree_mesh,changeover,0.,bounds)
					_batch(block,&"Groves",group[key],city.boulevard._palm_finish,tree_mesh.get_meta("grove"),688,changeover,bounds)
					preload("res://scripts/street_detail.gd").grove(block.get_node("Fronds"),block.get_node("Groves"))
	_groups.clear()
	_roof_stamps.clear()
	preload("res://scripts/coastal_landmarks.gd").new().build(city)
