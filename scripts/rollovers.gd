extends Node3D

const ObjectValues := preload("res://scripts/object_values.gd")

# Movement and yaw still use the city's swept traffic footprint. Only the
# render assembly turns about the centre of mass, keeping the collision
# probes, lane steering, AI and minimap in the street plane.
const GRAVITY := 9.81
const CONTACT_STEP:=1./180.
const PIVOT := 0.63
const Suspension:=preload("res://scripts/vehicle_suspension.gd")
const Underbody := preload("res://scripts/rollover_chassis.gd")

class Roll:
	var parts: Dictionary[int,Transform3D] = {}
	var shadow: MeshInstance3D
	var shadow_y := 0.0
	var chassis: MeshInstance3D
	var wagon := false
	var length_ratio:=1.
	var envelope:=Vector4(.94,1.44,.332,.82)
	var axis := Vector3.BACK
	var angle := 0.0
	var spin := 0.0
	var target := TAU
	var direction:=Vector3.RIGHT
	var inertia:=.5
	var return_torque:=.0
	var side_hits:=0
	var strongest:=.0
	var velocity := Vector3.ZERO
	var yaw_rate := 0.0
	var height := PIVOT
	var rise := 0.0
	var lift := 0.0
	var landed := false

var active: Dictionary[Node3D,Roll] = {}
var underbody := Underbody.new()

func is_active(car: Node3D) -> bool:
	return active.has(car)

func hit(game, car: Node3D, impulse_direction: Vector3, contact: Vector3, closing_speed: float, player_velocity: Vector3, striker: Node3D=null) -> bool:
	if car == game.current_car or not car.visible or is_active(car):
		return false
	var direction := impulse_direction.slide(Vector3.UP).normalized()
	var local := car.basis.inverse()*direction
	var wagon := bool(car.get_meta("wagon",false))
	# More leverage on a door than a bumper. A passing car brushing the
	# driver's mirror or slow traffic running into a parked player can't flip.
	var source:Node3D=striker if striker else game.current_car
	var driver_mass:float=game.pushes.mass(source) if source else 1320.
	var target_mass:float=game.pushes.mass(car)
	var transfer:=clampf(2.*driver_mass/(target_mass+driver_mass),.77,1.25)
	var envelope:Vector4=car.get_meta("roll_envelope",Vector4(1.02,1.84,.38,1.1) if wagon else Vector4(.94,1.44,.332,.82))
	var leverage:=clampf(1.+(envelope.y-1.44)*.16*absf(local.x),.96,1.08)
	var threshold:=(15.05+4.5*local.z*local.z+(.74 if wagon else .0))/sqrt(transfer*leverage)
	if closing_speed < threshold or player_velocity.length() < 10.0 or direction.is_zero_approx():
		return false
	var roll := Roll.new()
	roll.wagon = wagon
	roll.envelope=envelope
	roll.length_ratio=float(car.get_meta("length_ratio",1.))
	var strength := clampf((closing_speed-threshold)/13.0,0.0,1.0)
	var drift: Vector3 = car.get_meta("wake_velocity",-car.basis.z*float(car.get_meta("road_speed",0.0)))
	roll.velocity = drift + direction*(closing_speed*transfer*(0.47 if wagon else 0.54)) + player_velocity.slide(direction)*0.12
	# At highway speed a fixed cap left the tumbling vehicle behind
	# the striker on the next frame. Keep the separating velocity in
	# proportion to the approach, with a bound for boosted impacts.
	var cap:=clampf(4.9+closing_speed*transfer*.531,15.5,39.)
	roll.velocity = roll.velocity.limit_length(cap)
	var torque := (contact-car.position).cross(direction).y
	roll.yaw_rate = clampf(torque*closing_speed*0.048,-1.55,1.55)
	# An end impact lifts one axle. A corner hit spends more of the
	# impulse in yaw. Reserve a rollover for a broadside that can trip
	# the outside tires. The body rolls about its own longitudinal axis.
	var across:=absf(local.x)
	var side_strike:=across>.78 and absf(torque)<1.21*roll.length_ratio
	if side_strike:
		roll.axis=Vector3.FORWARD*signf(local.x)
		roll.direction=car.basis.x*signf(local.x)
		roll.inertia=(envelope.x*envelope.x+.26*envelope.y*envelope.y)/3.
		roll.rise=2.89+.83*strength
		roll.spin=5.06+1.03*strength
	else:
		roll.target=.0
		roll.axis=Vector3.UP.cross(local).normalized()
		var pivot:=1.34*roll.length_ratio*absf(local.z)+envelope.x*across
		var inertia:=.33*(pow(2.25*roll.length_ratio*local.z,2.)+pow(envelope.x*local.x,2.)+.54)
		roll.return_torque=GRAVITY*pivot/(inertia+pivot*pivot)
		var lift:=lerpf(.124,.4,strength)*sqrt(transfer)
		roll.spin=sqrt(2.*roll.return_torque*lift/pivot)
	game.vehicle_effects._finish_jolt(car)
	if roll.target>.0:Suspension.airborne(car,true)
	roll.shadow = car.get_meta("actor_shadow")
	roll.shadow_y = roll.shadow.position.y
	roll.chassis = underbody.attach(car,wagon)
	active[car] = roll
	car.set_meta("rolling",true)
	car.set_meta("collision_kick",Vector3.ZERO)
	car.set_meta("road_speed",0.0)
	car.set_meta("deferred_drive",0.0)
	car.set_meta("wake_velocity",roll.velocity)
	_fragments(contact+Vector3.UP*0.52,roll.velocity)
	return true

func reset(car: Node3D) -> void:
	if not is_active(car):
		return
	var roll := active[car]
	active.erase(car)
	for part in car.get_children():
		if roll.parts.has(part.get_instance_id()):
			part.transform = roll.parts[part.get_instance_id()]
	roll.shadow.position.y = roll.shadow_y
	ObjectValues.write(roll.shadow, "airborne",0.0)
	roll.chassis.hide()
	Suspension.airborne(car,false)
	car.remove_meta("rolling")
	car.set_meta("tire_sample",car.position)
	car.set_meta("trail_heading",car.rotation.y)
	car.set_meta("wake_velocity",Vector3.ZERO)

# Distance from the centre of mass to the lowest point of the rotated
# chassis, roof/rack or tires. Evaluate the support in local coordinates,
# so a corner landing doesn't bury a bumper or the roof bag in the road.
func _support(roll: Roll, tilt: Basis) -> float:
	var down := tilt.transposed()*Vector3.DOWN
	var x := absf(down.x)
	var z := absf(down.z)
	var deck := x*roll.envelope.x+z*(2.21 if roll.wagon else 2.37*roll.length_ratio)
	deck += down.y*((0.95 if down.y > 0.0 else 0.23)-PIVOT)
	var roof := x*roll.envelope.x*.77+z*roll.envelope.w+down.y*(roll.envelope.y-PIVOT)
	var radius := roll.envelope.z
	var tires := x*(1.16 if roll.wagon else roll.envelope.x)+z*1.34*roll.length_ratio+down.y*(radius-PIVOT)
	tires += radius*Vector2(down.y,z).length()
	return maxf(deck,maxf(roof,tires))

func _pose(car: Node3D, roll: Roll, ground: float) -> void:
	var tilt := Basis(roll.axis,roll.angle)
	var frame := Transform3D(tilt,Vector3.UP*(ground+roll.height)-tilt*Vector3.UP*PIVOT)
	# Crates, stickers and lights may be added or replaced in flight.
	for part in car.get_children():
		if not part is Node3D or part == roll.shadow:
			continue
		var id := part.get_instance_id()
		if not roll.parts.has(id):
			roll.parts[id] = part.transform
		part.transform = frame*roll.parts[id]
	roll.shadow.position.y = roll.shadow_y+ground
	ObjectValues.write(roll.shadow, "airborne",maxf(0.0,roll.height-PIVOT))

func _floor(roll:Roll)->float:
	return _support(roll,Basis(roll.axis,roll.angle))

func _land(roll:Roll)->void:
	roll.landed=true
	roll.spin=clampf(roll.spin*.23,-1.6,1.6)
	roll.velocity*=.59 if roll.target>.0 else .8
	roll.rise=clampf(-roll.rise*.136,.0,.63)

# A front or rear impact rocks the body onto the opposite axle. The
# short upstroke ends under gravity and the contact pair stays down.
func _tip(roll:Roll,step:float)->void:
	roll.angle+=step*(roll.spin-.5*roll.return_torque*step)
	roll.spin-=roll.return_torque*step
	if roll.angle<=.0:
		roll.angle=.0
		_land(roll)
	roll.height=_floor(roll)
	roll.lift=.0

func _roll_contact(roll:Roll,grip:float)->void:
	var support:=_floor(roll)
	roll.lift=maxf(.0,roll.height-support)
	if roll.lift>.0:return
	roll.height=support
	if roll.angle>=roll.target-.047:
		_land(roll)
		return
	# The derivative of support height gives the lever arm of the
	# current contact. It changes sign at the roof and each corner.
	var a:=_support(roll,Basis(roll.axis,roll.angle+.003))
	var b:=_support(roll,Basis(roll.axis,roll.angle-.003))
	var arm:=(a-b)/.006
	var closing:=arm*roll.spin-roll.rise
	if closing<=.0:return
	var reaction:=closing*(1.13 if closing>1.5 else 1.)/(1.+arm*arm/roll.inertia)
	roll.rise+=reaction
	roll.spin-=reaction*arm/roll.inertia
	# Friction turns sliding into rotation as the side or roof meets
	# the street. The same impulse slows travel along the road.
	var slip:=roll.velocity.dot(roll.direction)-roll.spin*support
	var friction:=slip/(1.+support*support/roll.inertia)
	friction=clampf(friction,-.13*reaction,.59*reaction*grip)
	roll.velocity-=roll.direction*friction
	roll.spin+=friction*support/roll.inertia
	# Keep the route car recoverable after hitting a wall mid-roll.
	roll.spin=clampf(roll.spin,1.86,7.8)
	if closing>1.8 and roll.angle>.43:
		roll.side_hits+=1
		roll.strongest=maxf(roll.strongest,closing)

func _integrate(roll: Roll, step: float, grip: float) -> void:
	if roll.landed:
		roll.spin+=((roll.target-roll.angle)*196.-19.*roll.spin)*step
		roll.velocity=roll.velocity.move_toward(Vector3.ZERO,step*10.6*grip)
		roll.yaw_rate*=exp(-step*7.)
	else:
		roll.velocity*=exp(-step*(.13 if roll.target>.0 else .65))
		roll.yaw_rate*=exp(-step*.86)
		if roll.target==.0:
			_tip(roll,step)
			return
	roll.angle+=roll.spin*step
	roll.height+=step*(roll.rise-.5*GRAVITY*step)
	roll.rise-=GRAVITY*step
	if not roll.landed:
		if roll.angle>roll.target:
			roll.angle=roll.target
			roll.spin=.0
		_roll_contact(roll,grip)
		return
	var support:=_floor(roll)
	roll.lift=maxf(.0,roll.height-support)
	if roll.height<=support:
		roll.height=support
		roll.rise=-roll.rise*.14 if roll.rise< -1.3 else .0

func _travel(game, car: Node3D, roll: Roll, dt: float) -> void:
	var motion := roll.velocity*dt
	var before := car.position
	# A rolling body is stopped by walls and cars. A person should not
	# arrest a tonne of moving metal. Sweep people only while the actual
	# body is low enough to touch them, and only along the reachable path.
	var hit:={}
	var no_walkers:Array[Node3D]=[]
	car.position = game.city.slide_car(car,motion,game.vehicle_obstacles,no_walkers,hit)
	var displacement := car.position-before
	if roll.lift<1.23:
		game.pushes.secondary(game,car,hit.get("vehicle"),motion,displacement,roll.velocity)
	# Absorb normal speed on a wall strike but allow sliding along it.
	if absf(displacement.x-motion.x) > 0.001:
		roll.velocity.x *= -0.19
	if absf(displacement.z-motion.z) > 0.001:
		roll.velocity.z *= -0.19
	if roll.lift < 1.55 and displacement.length_squared() > 0.000001 and (displacement/dt).length() > 2.8:
		var people: Array[Node3D] = game.city._nearby(before,game.people,4.0+displacement.length())
		var tests := maxi(1,ceili(displacement.length()/0.30))
		var striker: Array[Node3D] = [car]
		var old := before
		for step in tests:
			var p := before+displacement*(float(step+1)/tests)
			for walker in people:
				if not walker.visible or game.injuries.is_active(walker):
					continue
				if not game.city._vehicle_clear(walker.position+car.position-old,walker.position+car.position-p,0.36,striker,null):
					game.injuries.hit(game,walker,car,displacement/dt,walker.position)
			old = p
	game.city.turn_car(car,roll.yaw_rate*dt,game.vehicle_obstacles)
	car.set_meta("wake_velocity",displacement/dt)
	game._animate_wheels(car,-displacement.dot(car.basis.z),0.0,dt)

func advance(game, dt: float) -> void:
	if dt <= 0.0:
		return
	_advance_fragments(dt)
	if active.is_empty():
		return
	var grip: float = game.city.road_grip()
	for entry: Variant in active.keys():
		if not is_instance_valid(entry):
			active.erase(entry)
			continue
		var car: Node3D = entry
		if not car.visible or car == game.current_car:
			reset(car)
			continue
		var roll := active[car]
		_travel(game,car,roll,dt)
		var landed := roll.landed
		var steps:=maxi(1,ceili(dt/CONTACT_STEP-.00001))
		for i in steps:
			_integrate(roll,dt/steps,grip)
		var ground := maxf(0.0,game.city.wet_footstep_height(car.position)-0.023)
		_pose(car,roll,ground)
		if roll.strongest>3.1:
			var at:=car.position+Vector3.UP*(ground+.08)
			game.vehicle_effects.spark_shower(at,-roll.direction,game.camera.quaternion)
			if game.camera.position.distance_squared_to(at)<32.*32.:
				game.sound.crash(&"scrape",at,roll.strongest)
			roll.strongest=.0
		if not roll.landed:
			continue
		if not landed:
			Suspension.airborne(car,false)
			_touch_down(game,car,roll,ground)
		else:
			var skidding := roll.lift<0.03 and roll.velocity.length_squared()>1.0
			game.vehicle_effects.update_trail(car,car.position,car.position,game.city.wet,skidding,game.camera,roll.velocity.length())
		var settled := absf(roll.target-roll.angle)<0.006 and absf(roll.spin)<0.08
		if settled and roll.velocity.length()<0.2 and roll.lift<0.005 and absf(roll.rise)<0.3:
			reset(car)

func _touch_down(game, car: Node3D, roll: Roll, ground: float) -> void:
	var earshot := 1.0-smoothstep(8.0,36.0,game.camera.position.distance_to(car.position))
	if earshot > 0.05:
		game.sound.crash(&"roll",car.position+Vector3.UP*0.24,10.0+0.25*roll.velocity.length())
		if roll.velocity.length_squared()>5.0:
			game.sound.crash(&"skid",car.position,roll.velocity.length()+2.0)
	var local := car.basis.inverse()*roll.velocity.normalized()
	var edge := Vector3(1.05*local.x,0.21+ground,2.16*roll.length_ratio*local.z)
	_fragments(car.position+car.basis*edge,roll.velocity)
	car.set_meta("tire_sample",car.position)
	car.set_meta("trail_heading",car.rotation.y)

# Tiny glass and plastic pieces, with a hard cap across simultaneous crashes.
class Fragment extends MeshInstance3D:
	var velocity := Vector3.ZERO
	var life := 0.0

var chips: Array[Fragment] = []
var spare:Array[Fragment]=[]
const MAX_CHIPS:=48

func _ready()->void:
	underbody.prepare()
	var finishes:Array[BoxMesh]=[]
	for color:Color in [Color("29404a"),Color("bacfd1"),Color("8b1c10")]:
		var material:=StandardMaterial3D.new()
		material.albedo_color=color
		material.metallic=.65
		material.roughness=.23
		var chip:=BoxMesh.new()
		chip.material=material
		chip.size=Vector3(.115,.027,.075)
		finishes.append(chip)
	for i in MAX_CHIPS:
		var piece:=Fragment.new()
		piece.mesh=finishes[i%3]
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.hide()
		add_child(piece)
		spare.append(piece)

func _fragments(at:Vector3,velocity:Vector3)->void:
	for i in mini(10,spare.size()):
		var piece:Fragment=spare.pop_back()
		piece.transform=Transform3D(Basis.IDENTITY,at)
		piece.show()
		piece.velocity = velocity*0.31+Vector3(sin(i*2.4)*3.4,1.3+float(i%4),cos(i*2.4)*3.4)
		piece.life = 1.35+0.053*i
		chips.append(piece)

func _advance_fragments(dt: float) -> void:
	for i in range(chips.size()-1,-1,-1):
		var chip := chips[i]
		chip.life -= dt
		if chip.life <= 0.0:
			chip.hide()
			spare.append(chip)
			chips.remove_at(i)
			continue
		chip.velocity.y -= GRAVITY*dt
		chip.position += chip.velocity*dt
		if chip.position.y < 0.035:
			chip.position.y = 0.035
			chip.velocity *= Vector3(0.63,-0.37,0.63)
		else:
			chip.rotate_object_local(Vector3.RIGHT,11.0*dt)
			chip.rotate_object_local(Vector3.BACK,7.0*dt)
		if chip.life < 0.31:
			chip.scale = Vector3.ONE*(chip.life/0.31)
