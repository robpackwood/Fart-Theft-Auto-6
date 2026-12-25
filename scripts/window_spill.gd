extends RefCounted

# A pair of broad sources just inside each shopfront, plus the two side
# displays. The bright side faces the sidewalk. A light cannot shine through
# the rear wall of the shop or illuminate an unrelated interior across town.
class Display:
	var at: Vector3
	var normal: Vector3
	var tint: Color
	var bounce: Color
	var power_rank: float
	var deli:=false
	var intensity: float
	var pitch:float=-.39

const PITCH := 23.
const GRID_CENTRE := Vector2(103.5,126.5)
var blocks: Dictionary[Vector2i, Array] = {}
var fixtures: Array[SpotLight3D] = []
var nearby: Array[Display] = []
var supply := Vector4(0,1,1,1)
var last := Vector3.INF
var far := 0.0

# Use the same block centre and breaker timing as city_supply() in the
# street shaders. The first switch only bypasses the deli's ground floor.
static func _rank(block:Vector2)->float:
	return clampf(.029+((block-GRID_CENTRE)*Vector2(.963,1.)).length()*.00154,.048,.938)

func _feed(rank:float,deli:bool)->float:
	var front:=smoothstep(rank-.028,rank+.028,supply.w)
	return maxf(front,supply.y) if deli else front

func room_power(at:Vector3)->float:
	if supply.x<.5:return 1.
	var block:=(Vector2(at.x,at.z)/PITCH).floor()*PITCH+Vector2.ONE*(PITCH*.5)
	return _feed(_rank(block),block==GRID_CENTRE)

func register(base: Vector3, wall: Color, trim: Color, late: bool, restaurant: bool) -> void:
	var block := Vector2i(floori(base.x/PITCH),floori(base.z/PITCH))
	var sources: Array[Display] = []
	var center:=Vector2(block)*PITCH+Vector2.ONE*(PITCH*.5)
	for i in 4:
		var source := Display.new()
		var side := -1.0 if i%2==0 else 1.0
		source.normal = Vector3.BACK if i<2 else Vector3.RIGHT*side
		source.at = base + source.normal*4.70 + Vector3.UP*(2.51 if i==0 else 1.97)
		if i<2:source.at.x += side*1.99
		# Main sign, counter light and the side windows of the same room.
		var bulb := Color("ffd8a0") if late else Color("b1ceff")
		source.tint = trim.lerp(Color.WHITE,.08) if i==0 else bulb.lerp(trim,.14 if i==1 else .32)
		source.bounce = wall.lerp(Color("ffecd9"),.64)
		source.power_rank=_rank(center)
		source.deli=center==GRID_CENTRE
		source.intensity = 2.34 if i==0 else (1.75 if i==1 else 1.14)
		if not late and i>0:source.intensity *= .28
		if restaurant and i<2:source.intensity *= .74
		sources.append(source)
	blocks[block] = sources

func register_loading_bay(tile:Vector2i,at:Vector3,normal:Vector3)->void:
	var source:=Display.new()
	source.at=at
	source.normal=normal
	source.tint=Color("fff1dc")
	source.bounce=Color("a5afb9")
	source.intensity=3.12
	source.pitch=-1.21
	source.power_rank=_rank(Vector2(tile)*PITCH+Vector2.ONE*(PITCH*.5))
	if not blocks.has(tile):
		var row:Array[Display]=[]
		blocks[tile]=row
	blocks[tile].append(source)

func build(city: Node3D) -> void:
	var high: bool = city.forward_lighting.active
	far = 27.0 if high else 18.0
	# The exclusive radius covers at most five display rows. Allocate once.
	for i in (24 if high else 12):
		var light := SpotLight3D.new()
		light.name = "WindowWash%d" % i
		light.spot_range = 7.48
		light.spot_angle = 76.
		light.spot_angle_attenuation = .62
		light.spot_attenuation = 1.21
		light.light_specular = .41
		light.light_volumetric_fog_energy = .09
		light.light_indirect_energy = .0
		light.visible = false
		city.add_child(light)
		fixtures.append(light)

func _focus(eye: Vector3) -> void:
	last = eye
	nearby.clear()
	var centre := Vector2i(floori(eye.x/PITCH),floori(eye.z/PITCH))
	var radius := far+1.
	for x in range(centre.x-2,centre.x+3):
		for z in range(centre.y-2,centre.y+3):
			var key := Vector2i(x,z)
			if not blocks.has(key):continue
			for source: Display in blocks[key]:
				if source.at.distance_squared_to(eye)<radius*radius:
					nearby.append(source)
	# A camera high above the city or inside a shop can leave the entire pool idle.
	if nearby.size()>fixtures.size():
		nearby.sort_custom(func(a:Display,b:Display)->bool:
			return a.at.distance_squared_to(eye)<b.at.distance_squared_to(eye))
		nearby.resize(fixtures.size())
	for i in fixtures.size():
		var light := fixtures[i]
		if i>=nearby.size():
			light.visible=false
			continue
		var source := nearby[i]
		light.position = source.at
		light.rotation = Vector3(source.pitch,atan2(-source.normal.x,-source.normal.z),.0)

func update(city: Node3D, eye: Vector3) -> void:
	if last.distance_squared_to(eye)>.64:_focus(eye)
	var dark := 1.0 if city.night else maxf(city.twilight,city.low_sun*.28)
	var axis: Vector3 = city.sun.global_basis.z
	var direct: float = city.sun.light_energy*.265
	for i in nearby.size():
		var light := fixtures[i]
		var source := nearby[i]
		var distance := eye.distance_to(source.at)
		var fade := 1.0-smoothstep(far*.66,far,distance)
		var power := 1.0
		if supply.x>.5:
			power=_feed(source.power_rank,source.deli)
		# A pale, sunlit wall sends some of its light back into the street
		# even when the shop is closed. Only electric light uses the grid.
		var sun := direct*(.18+maxf(0.,source.normal.dot(axis)))*(1.-dark)
		var electric := source.intensity*power*dark
		var watts := (sun+electric)*fade
		light.visible = watts>.002
		if light.visible:
			light.light_color = source.bounce.lerp(source.tint,electric/(electric+sun))
			light.light_energy = watts
