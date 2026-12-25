extends RefCounted

const Mount:=preload("res://scripts/lamp_mounts.gd")
const Fleet:=preload("res://scripts/fleet.gd")
const ObjectValues := preload("res://scripts/object_values.gd")

# Store the three strongest crush zones on the vehicle itself. The shared
# chassis, LOD, trim and glass shaders consume the same points in car space.
const SLOTS := [&"crush_a", &"crush_b", &"crush_c"]
const MIN_SPEED := 4.0
const FULL_SPEED := 23.0

class Damage:
	var parts: Array[MeshInstance3D] = []
	var trauma := 0.0
	var heat := 0.0
	var side := 0.0
	var vent := 0.0
	var elapsed := 0.0
	var vibrating := false
	var headlights := Vector2.ONE
	var beams_set := false

var dynamic: Dictionary[Node3D,Damage] = {}
var radiator := preload("res://scripts/radiator_steam.gd").new()
var fragments := preload("res://scripts/lamp_chips.gd").new()

func hit(car: Node3D, contact: Vector3, closing_speed: float) -> bool:
	if closing_speed <= MIN_SPEED or not is_instance_valid(car) or not contact.is_finite() or not is_finite(closing_speed):
		return false
	var wagon := car.has_meta("wagon")
	var width := 1.01 if wagon else 0.96
	var length := 2.07 if wagon else 2.22*float(car.get_meta("length_ratio",1.))
	var local := car.to_local(contact) if car.is_inside_tree() else car.transform.affine_inverse() * contact
	# A collision may report the ground point or the overlap midpoint.
	# Project back onto the bumper or door without sliding along the panel.
	if absf(local.z) / length >= absf(local.x) / width:
		local.z = length if local.z > 0 else -length
		local.x = clampf(local.x,-width,width)
	else:
		local.x = signf(local.x) * width
		local.z = clampf(local.z,-length,length)
	local.y = clampf(local.y,0.58,0.83)
	var intensity := minf(1.0, (closing_speed - MIN_SPEED) / (FULL_SPEED - MIN_SPEED))
	var zones: Array = car.get_meta("crush_zones", [])
	var slot := zones.size()
	var weakest := 0
	for i in zones.size():
		var old: Vector4 = zones[i]
		if Vector3(old.x,old.y,old.z).distance_squared_to(local) < 0.42:
			# Successive hits deepen the existing crease.
			slot = i
			if old.w > intensity:
				local = Vector3(old.x,old.y,old.z)
			intensity = minf(1.0,maxf(old.w,intensity)+minf(old.w,intensity)*0.35)
			break
		if old.w < zones[weakest].w:
			weakest = i
	if slot == SLOTS.size():
		if intensity < zones[weakest].w:
			return false
		slot = weakest
	if slot == zones.size():
		zones.append(Vector4.ZERO)
	zones[slot] = Vector4(local.x,local.y,local.z,intensity)
	car.set_meta("crush_zones",zones)
	_apply(car,zones)
	return true

func severity(car: Node3D) -> float:
	var remaining := 1.0
	for hit_point: Vector4 in car.get_meta("crush_zones",[]):
		remaining *= 1.0-hit_point.w
	return 1.0-remaining

func restore(car: Node3D) -> void:
	if is_instance_valid(car):
		preload("res://scripts/road_deposits.gd").clean(car)
		car.remove_meta("wreck_contact")
		car.remove_meta("burning")
	if is_instance_valid(car) and car.has_meta("crush_zones"):
		dynamic.erase(car)
		radiator.clear(car)
		car.remove_meta("crush_zones")
		_apply(car,[])

func _apply(car: Node3D, zones: Array) -> void:
	var springs: Dictionary = car.get_meta("spring_rest",{})
	var state := Damage.new()
	var length := 2.06 if car.has_meta("wagon") else 2.22*float(car.get_meta("length_ratio",1.))
	var previous:Vector4=car.get_meta("lamp_power",Vector4.ONE)
	var headlights:=_lamp_output(zones,-length)
	var taillights:=_lamp_output(zones,length)
	var output:=Vector4(headlights.x,headlights.y,taillights.x,taillights.y)
	if zones.is_empty():
		car.remove_meta("lamp_power")
		car.remove_meta("headlight_health")
		car.remove_meta("tail_health")
		car.remove_meta("broken_lenses")
	else:
		# The fourth hit can evict a dent. It must never relight a broken
		# bulb. Glass only scatters when that circuit fails the first time.
		var broken:int=car.get_meta("broken_lenses",0)
		for i in 4:
			output[i]=minf(output[i],previous[i])
			if output[i]>=.42:continue
			output[i]=.0
			if (broken & (1<<i))==0 and car.is_inside_tree():
				var design:=Fleet.design(car)
				var lens:Vector3=Mount.FRONT[design] if i<2 else Mount.REAR[design]
				if i%2==0:lens.x=-lens.x
				fragments.scatter(car,lens)
			broken|=1<<i
		car.set_meta("lamp_power",output)
		car.set_meta("headlight_health",(output.x+output.y)*.5)
		car.set_meta("tail_health",(output.z+output.w)*.5)
		car.set_meta("broken_lenses",broken)
	state.headlights=Vector2(output.x,output.y)
	if output!=previous:
		for key:StringName in [&"front_lens",&"rear_lens"]:
			if not car.has_meta(key) or car.has_meta("wagon"):continue
			var lens:ShaderMaterial=car.get_meta(key)
			lens.set_shader_parameter("lamp_power",output)
		var far:=car.get_node_or_null("Horizon") as MeshInstance3D
		if far:ObjectValues.write(far,"lamp_power",output)
		var reverse:=car.get_node_or_null("ReverseBeam") as SpotLight3D
		if reverse:Mount.reversing(car,reverse,Fleet.design(car),output)
		var traffic:=car.get_node_or_null("RunningLights")
		if traffic and traffic.get_child_count():
			traffic.get_child(0).light_energy=.31*(output.x+output.y)
	state.beams_set = _headlights(car,state.headlights)
	for zone: Vector4 in zones:
		if absf(zone.z) < 1.95*float(car.get_meta("length_ratio",1.)):
			continue
		state.trauma = maxf(state.trauma,smoothstep(0.26,0.90,zone.w))
		if zone.z < 0.0:
			var heat := smoothstep(0.32,0.96,zone.w)
			if heat > state.heat:
				state.heat = heat
				state.side = zone.x
	if state.trauma > 0.0 or state.headlights != Vector2.ONE:
		dynamic[car] = state
	else:
		dynamic.erase(car)
	for part in car.get_children():
		if part is MeshInstance3D and (part.has_meta("deformable") or part.name in [&"StreetBody",&"BodyKit",&"EstateBodyTrim"]):
			state.parts.append(part)
			ObjectValues.write(part, "crash_flex",0.0)
			for index in SLOTS.size():
				ObjectValues.write(part, SLOTS[index], zones[index] if index < zones.size() else Vector4.ZERO)
		elif part.name == &"LicensePlate":
			_move_mount(part,zones,springs)
		elif car.has_meta("wagon"):
			if part.name in [&"WagonDoorTrim",&"WagonLampHousings",&"WagonRearHatch"]:
				for fitting in part.get_children():
					if fitting is MeshInstance3D or fitting is Label3D:
						_move_mount(fitting,zones,{},output)
			elif part is MeshInstance3D and (part.has_meta("mount_rest") or absf(part.position.z)>2.0):
				_move_mount(part,zones,springs,output)

func _lens_damage(zones: Array, at: Vector3) -> float:
	var loss := 0.0
	for zone: Vector4 in zones:
		var distance := at.distance_to(Vector3(zone.x,zone.y,zone.z))
		loss = maxf(loss,smoothstep(0.22,0.72,zone.w)*(1.0-smoothstep(0.55,0.95,distance)))
	return loss

func _lamp_output(zones: Array, z: float) -> Vector2:
	return Vector2(1.0-_lens_damage(zones,Vector3(-0.68,0.72,z)),
		1.0-_lens_damage(zones,Vector3(0.68,0.72,z)))

# Player lamps are created lazily the first time this car is driven at night.
func _headlights(car: Node3D, output: Vector2) -> bool:
	var lights := car.get_node_or_null("Headlights")
	if not lights:
		return false
	for beam in lights.get_children():
		if beam is SpotLight3D:
			beam.light_energy = 1.55*(output.x if beam.position.x<0.0 else output.y)
	return true

# On the live simulation clock, flex the loose front edge independently of
# the suspension. Aerodynamic flutter builds as a damaged car accelerates.
func advance(game: Node3D, delta: float) -> void:
	if delta <= 0.0:
		return
	radiator.advance(game,delta)
	fragments.advance(game,delta)
	if dynamic.is_empty():
		return
	for entry: Variant in dynamic.keys():
		if not is_instance_valid(entry):
			dynamic.erase(entry)
			continue
		var car: Node3D = entry
		var state := dynamic[car]
		state.elapsed += delta
		if not car.visible or car.position.distance_squared_to(game.camera.position) > 50.0*50.0:
			continue
		if not state.beams_set and car == game.current_car and game.city.night:
			state.beams_set = _headlights(car,state.headlights)
		var velocity: float = car.get_meta("speed",0.0) if car==game.current_car else car.get_meta("road_speed",0.0)
		var t := state.elapsed
		var moving := smoothstep(1.0,22.0,absf(velocity))
		var vibrating := state.trauma > 0.0 and (t < 2.0 or moving > 0.0)
		if vibrating or state.vibrating:
			var ring := exp(-t*4.1)*sin(t*25.0)
			var flap := (0.34*sin(t*32.9)+0.40*sin(t*19.2)+0.23*cos(t*10.7))*moving
			for part in state.parts:
				if is_instance_valid(part):
					ObjectValues.write(part, "crash_flex",state.trauma*(flap+ring) if vibrating else 0.0)
			state.vibrating = vibrating
		if state.heat <= 0.0 or car.has_meta("rolling"):
			continue
		var cooling := 1.0-smoothstep(3.0,14.0,t)
		if car == game.current_car or moving > 0.0:
			cooling = maxf(cooling,0.53+moving*0.27)
		if cooling > 0.0:
			state.vent -= delta
			if state.vent <= 0.0:
				var pressure := cooling*state.heat*(1.0+0.16*sin(5.0*t))
				radiator.vent(game,car,state.side,pressure,velocity)
				state.vent = 1.0/(5.0+pressure*14.0)

# Three supports across the number plate bend with the mounting panel.
# Solve one rigid pose on impact. Do not shear registration characters
# or let the corners sink into a dent after another hit.
static func _plate_inset(at:Vector3,zones:Array,ratio:float)->float:
	var inset:=.0
	for zone:Vector4 in zones:
		if zone.z<1.95*ratio:continue
		var offset:=at-Vector3(zone.x,zone.y,zone.z)
		offset.y*=1.41
		var weight:=zone.w*(1.-smoothstep(.043,.486+.703*zone.w,offset.length()))
		var depth:=weight*.288
		inset=maxf(inset,depth)+minf(inset,depth)*.185
	return minf(.366,inset)

static func _plate_mount(rest:Transform3D,zones:Array,ratio:float)->Transform3D:
	var at:=rest.origin-Vector3.BACK*.036
	var left:=_plate_inset(at-Vector3.RIGHT*.232,zones,ratio)
	var right:=_plate_inset(at+Vector3.RIGHT*.232,zones,ratio)
	var centre:=_plate_inset(at,zones,ratio)
	var force:=maxf(centre,maxf(left,right))
	if force<.001:return rest
	var yaw:=clampf(atan2(right-left,.464),-.412,.412)
	var roll:=clampf((right-left)*.732,-.178,.178)
	var tilt:=clampf(atan2(_plate_inset(at+Vector3.UP*.072,zones,ratio)-
		_plate_inset(at-Vector3.UP*.072,zones,ratio),.144),-.21,.21)
	var pose:=rest
	pose.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)*Basis(Vector3.BACK,roll)*rest.basis
	pose.origin.y-=.113*force
	var recess:=centre
	for x:float in [-.239,.0,.239]:
		for y:float in [-.079,.079]:
			var support:=pose.basis*Vector3(x,y,0.)
			recess=minf(recess,support.z+_plate_inset(at+Vector3(support.x,support.y,.0),zones,ratio))
	pose.origin.z-=maxf(.0,recess-.074*force)
	return pose

# Keep rigid fittings (including legible registration text) against the
# crushed metal. Start from rest each time, even on a repeated impact.
func _move_mount(part:Node3D,zones:Array,springs:Dictionary={},power:=Vector4.ONE)->void:
	var id := part.get_instance_id()
	var previous: Transform3D = springs.get(id,part.transform)
	var rest: Transform3D = part.get_meta("mount_rest",previous)
	var pose := rest
	if part is MeshInstance3D and part.material_override is ShaderMaterial:
		if part.material_override.shader in [preload("res://scripts/signal_lens.gdshader"),preload("res://scripts/vehicle_wagon_lamp.gdshader")]:
			var damage:=_lens_damage(zones,rest.origin)
			if absf(rest.origin.x)>.17 and absf(rest.origin.z)>1.51:
				var side:=0 if rest.origin.x<.0 else 1
				var circuit:=side+(2 if rest.origin.z>.0 else 0)
				damage=maxf(damage,1.-power[circuit])
			ObjectValues.write(part,"lens_damage",damage)
	var registration:=part.name==&"LicensePlate"
	if registration:pose=_plate_mount(rest,zones,part.get_parent().get_meta("length_ratio",1.))
	var bumper := absf(rest.origin.z)>2.03 and absf(rest.origin.y-0.49)<0.018 and absf(rest.origin.x)<0.04
	for zone: Vector4 in zones:
		if registration:break
		var offset := rest.origin - Vector3(zone.x,zone.y,zone.z)
		offset.y *= 1.62
		var force := zone.w*(1.0-smoothstep(0.04,0.55+0.60*zone.w,offset.length()))
		if bumper and zone.z*rest.origin.z>0.0:
			var hanging := smoothstep(0.21,0.93,zone.w)
			pose.origin.y -= hanging*0.105
			pose.origin.z += hanging*signf(zone.z)*0.061
			pose.basis = Basis(Vector3.BACK,-signf(zone.x+0.001)*hanging*0.184)*pose.basis
			pose.basis = Basis(Vector3.UP,-zone.x*hanging*0.14)*pose.basis
			continue
		if force <= 0.0:
			continue
		if absf(zone.z) >= 1.95*float(part.get_parent().get_meta("length_ratio",1.)):
			pose.origin.z -= force*0.282*signf(zone.z)
			pose.basis = Basis(Vector3.UP,-0.40*force*signf(zone.z)*offset.x)*pose.basis
		else:
			pose.origin.x -= force*0.123*signf(zone.x)
		pose.origin.y -= force*0.058
		pose.basis = Basis(Vector3.BACK,force*zone.x*0.41)*pose.basis
	if pose==rest:
		if part.has_meta("mount_rest"):
			part.remove_meta("mount_rest")
	else:
		part.set_meta("mount_rest",rest)
	if springs.has(id):
		var bounce := part.transform * previous.affine_inverse()
		springs[id] = pose
		part.transform = bounce * pose
	else:
		part.transform = pose
