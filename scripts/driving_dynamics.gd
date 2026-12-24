extends "res://scripts/chassis_response.gd"

# Bicycle steering at parking speeds blends into a grip-limited arc at speed.
# The body heading and the direction the tires are actually travelling can differ.
# Speeds are metres/second and angles are radians. Positive rack is a right turn.
const Relief := preload("res://scripts/relief.gd")
const MAX_STEP := 1.0 / 90.0
var slip_angle := 0.0
var rack := 0.0
var yaw_rate := 0.0
var tire_slip := 0.0
var gear_delay := 0.0
var impact := 0.0
var position := Vector3.INF
var heading := 0.0
var wagon := false
var wheelbase := 2.70
var steering := 0.0
var throttle := 0.0
var brake := 0.0
var handbrake := false
var boost := 0.0
var grip := 1.0
var loose_surface := 0.0
var handling: Dictionary
var velocity := Vector3.ZERO
# Other competitors can plug into the same drivetrain. They drive stock
# cars, yield to walkers and never charge the player for their own crashes.
var competitor:=false

func _drive(dt: float) -> void:
	var power := float(handling.power)
	var top := float(handling.top)
	var braking := float(handling.brakes)
	var pace := absf(speed)
	var ratio := minf(1.0, pace / top)
	var service := throttle if speed < 0.0 else brake
	var changing := brake > 0.15 and speed > 0.0 or throttle > 0.15 and speed < 0.0
	gear_delay = maxf(0.0,gear_delay-dt)
	var locking := handbrake or (changing and service > 0.78 and grip < 0.85)
	lockup = move_toward(lockup,1.0 if locking else 0.0,dt*(10.0 if locking else 6.5))
	if handbrake:
		# A pulled rear axle is free to rotate about the front wheels.
		var drag := lerpf(38.0,18.5,smoothstep(0.10,0.48,absf(steering)))
		speed = move_toward(speed,0.0,dt*drag*grip)
	elif changing:
		speed = move_toward(speed,0.0,dt*braking*service*grip)
		if is_zero_approx(speed):
			gear_delay = 0.115
	elif gear_delay <= 0.0 and brake > 0.15:
		speed = move_toward(speed,-11.0,dt*power*0.60*grip*brake)
	elif gear_delay <= 0.0 and throttle > 0.15:
		# Engine force tails off near redline. Coasting above redline after a
		# boost bleeds off the extra velocity rather than snapping to the cap.
		var load := 1.0 - 0.18*minf(1.0,absf(slip_angle)*2.6)
		var acceleration := power * (0.94 - ratio*ratio*0.45) * grip * load
		if speed < top:
			speed = minf(top,speed + throttle*acceleration*dt)
		elif boost <= 0.0:
			speed = move_toward(speed,top,dt*7.5)
	else:
		var resistance := 1.75 + pace*pace*0.006 + 1.45*(1.0-grip)
		speed = move_toward(speed,0.0,resistance*dt)
	if boost > 0.0 and not handbrake and brake < 0.1 and (speed > 0.5 or throttle>.15):
		var thrust := 29.0*boost*(.48+.52*grip)
		var ceiling:=top+boost*(13.5+top*.088)
		if speed<ceiling:speed=minf(ceiling,speed+dt*thrust)
		else:speed=move_toward(speed,ceiling,dt*6.5)
	# Sand and turf absorb motion and leave less lateral grip for turns.
	if loose_surface>0.0:
		speed = move_toward(speed,0.0,dt*loose_surface*(1.65+pace*0.047+pace*pace*0.006))
	speed = move_toward(speed,0.0,dt*pace*absf(slip_angle)*0.33)

func advance(dt: float) -> float:
	var old := speed
	_drive(dt)
	var pace := absf(speed)
	var turn := float(handling.turn)
	var relaxing := absf(steering) < absf(rack)
	rack = lerpf(rack,steering,1.0-exp(-dt*(22.0 if relaxing else 17.0)))
	var bicycle := tan(0.585*(turn/1.5))*pace/wheelbase
	var limit := turn*lerpf(1.33,0.96,smoothstep(7.0,26.0,pace))
	var rear_free := smoothstep(5.0,13.0,pace) if handbrake else 0.0
	var arc := lerpf(minf(bicycle,limit),turn*2.26,rear_free)
	var target := -signf(speed)*rack*arc*sqrt(grip)
	# Light centering on a straight after the player releases the stick.
	if absf(steering)<0.01 and absf(rack)<0.08 and speed>4.0 and (
		not position.is_finite() or preload("res://scripts/avenues.gd").distance_to_road(Vector2(position.x,position.z))>5.):
		var correction := angle_difference(heading,snappedf(heading,PI/2.0))
		if absf(correction)<0.175:
			target = correction*8.4
	elif pace<0.05:
		target = 0.0
	var straighten:=lerpf(17. if wagon else 22.,4.78,smoothstep(.0,.51,impact))
	yaw_rate = lerpf(yaw_rate,target,1.0-exp(-dt*straighten))
	if pace<0.05:
		yaw_rate = 0.0
	# Damped tire relaxation. Sideways momentum survives a handbrake turn,
	# then decays under renewed grip instead of being discarded on release.
	var change := yaw_rate*dt
	heading += change
	var lag := (0.024 + 0.035*smoothstep(4.0,24.0,pace)+0.139*rear_free)/grip
	# A lateral shove loses energy as the tires regain traction. Do
	# not turn a broadside kick into free engine speed.
	var shunt:=smoothstep(.0,.57,impact)
	lag+=.166*shunt/maxf(grip,.4)
	var settle := exp(-dt/lag)
	var angle_limit:=maxf(.93,absf(slip_angle)*settle)
	speed*=1.-shunt*(1.-settle)*sin(slip_angle)*sin(slip_angle)
	slip_angle = clampf(slip_angle*settle+yaw_rate*lag*(1.0-settle),-angle_limit,angle_limit)
	if pace < 0.4:
		slip_angle = 0.0
	velocity = Vector3.FORWARD.rotated(Vector3.UP,heading-slip_angle)*speed
	steer_angle = -atan(rack*arc*wheelbase/pace) if pace>0.05 else -rack*0.585*(turn/1.5)
	tire_slip = clampf((absf(slip_angle)*2.85+lockup*0.82)*smoothstep(2.5,9.0,pace),0.0,1.0)
	var accel := (speed-old)/dt
	var side_accel := speed*(yaw_rate-slip_angle/lag)*0.25 + speed*yaw_rate*0.75
	transfer(dt,accel,side_accel)
	impact = maxf(0.0,impact-dt*3.5)
	return change

# Use the same tire-frame velocity when this car strikes another car or
# receives an impact while driven by a rival.
const Impact:=preload("res://scripts/impact_response.gd")
var weight:=1320.
var _struck:Dictionary[Node3D,Vector3]={}

func _receive(delta_v:Vector3,arm:Vector3,front:Vector3)->void:
	var spin:=arm.cross(delta_v).y*Impact.inverse_inertia(wheelbase)
	yaw_rate=clampf(yaw_rate+spin,-2.25,2.25)
	var strength:=minf(delta_v.length(),17.)
	impact=maxf(impact,minf(1.,strength*.096))
	var reaction:=delta_v.limit_length(16.)
	pitch_rate=clampf(pitch_rate+.079*reaction.dot(front),-1.35,1.35)
	bank_rate=clampf(bank_rate+.089*reaction.dot(front.cross(Vector3.UP)),-1.47,1.47)
	lift_rate=maxf(lift_rate,strength*.026)

func _realign(front:Vector3)->void:
	var facing:=1. if velocity.dot(front)>=.0 else -1.
	speed=velocity.length()*facing
	slip_angle=(velocity*facing).signed_angle_to(front,Vector3.UP) if absf(speed)>.05 else .0
	if absf(speed)<.18:
		speed=.0
		velocity=Vector3.ZERO
		slip_angle=.0

func resolve(normal:Vector3,other_velocity:Vector3,arm:Vector3,other_mass:float,separating:=false,
		other_arm:=Vector3.ZERO,other_span:=2.636,other_yaw:=.0)->Vector3:
	var relative:=Impact.point_velocity(velocity,yaw_rate,arm)-Impact.point_velocity(other_velocity,other_yaw,other_arm)
	var closing:=-relative.dot(normal)
	if closing<.0001:return Vector3.ZERO
	var ratio:=weight/other_mass if other_mass>.0 else .0
	var spring:=smoothstep(1.,6.,closing)*(.105 if separating else (.19 if ratio>.0 else .156))
	var friction:=clampf(grip,.45,1.)*(.207 if ratio>.0 else .295)
	var impulse:=Impact.impulse(normal,relative,arm,other_arm,Impact.inverse_inertia(wheelbase),
		Impact.inverse_inertia(other_span),ratio,spring,friction)
	var front:=Vector3.FORWARD.rotated(Vector3.UP,heading)
	var inbound:=maxf(.0,-velocity.dot(normal))
	velocity+=impulse
	_receive(impulse,arm,front)
	# A rigid wall has no second car to open space in the following
	# step. Arrest remaining inward motion without braking along it.
	if ratio==.0 and velocity.dot(normal)<.0:
		velocity+=normal*(inbound*spring*.52-velocity.dot(normal))
	_realign(front)
	return -impulse*ratio

var touched: Node3D
var overlap:=0.
var contact_arm := Vector3.ZERO
var contact_normal := Vector3.ZERO
var hardest := 0.0
var spark_point := Vector3.ZERO
var spark_dir := Vector3.ZERO
var yielded := false
var impact_material: StringName = &"masonry"
var scrape_delay := 0.0

func _contact(city: Node3D, car: Node3D, motion: Vector3, cars: Array[Node3D]) -> void:
	var origin := car.position
	var goal := origin + motion
	touched = null
	overlap=0.
	var no_cars: Array[Node3D] = []
	if not cars.is_empty() and city.car_fits(goal,heading,no_cars,car,origin):
		# Find the nearest exterior point in the other car's local frame.
		var samples:=0
		var closest := pow(float(city.CAR_RADIUS)+0.025,2.0)
		var side := car.basis.x * (float(city.vehicle_half_width(car)) - float(city.CAR_RADIUS))
		for other in cars:
			if other == car or not other.visible:
				continue
			var width: float = city.vehicle_half_width(other)
			var rear: float = city.vehicle_rear_extent(other)
			for probe: float in city.CAR_PROBES:
				var z:float=probe*city.probe_span(car)
				for sign_x: float in [-1.0, 1.0]:
					var point := goal + car.basis.z * z + side * sign_x
					var local := other.to_local(point)
					var edge := Vector3(clampf(local.x,-width,width),0.0,clampf(local.z,-city.vehicle_front_extent(other),rear))
					var gap := local-edge
					var distance := gap.length_squared()
					var normal := other.basis*gap.normalized()
					if distance<=.00001 or motion.dot(normal)>=.0:continue
					var arm:=other.to_global(edge)-goal
					if touched==other and absf(distance-closest)<.00008 and contact_normal.dot(normal)>.9999:
						samples+=1
						contact_arm=contact_arm.lerp(arm,1./samples)
					elif distance<closest:
						closest = distance
						touched = other
						samples=1
						contact_arm = arm
						contact_normal = normal
						overlap=clampf(city.CAR_RADIUS-sqrt(distance)+motion.dot(normal),0.,.2)
		if touched:
			# On parallel bumpers use the centre of the overlapping widths.
			# A centred tap must never favour the first probe in the array.
			if absf(car.basis.z.dot(touched.basis.z))>.999 and absf(car.basis.z.dot(contact_normal))>.999:
				var tangent:=Vector3.UP.cross(contact_normal)
				var offset:=tangent.dot(touched.position-goal)
				var a:float=city.vehicle_half_width(car)
				var b:float=city.vehicle_half_width(touched)
				var centre:=.5*(maxf(-a,offset-b)+minf(a,offset+b))
				contact_arm+=tangent*(centre-contact_arm.dot(tangent))
			return
	# Probe tangential freedom at a wall. At corners the two contact
	# constraints cancel both directions and the normal opposes the motion.
	var stop_x: bool = absf(motion.x)>0.00001 and not city.car_fits(origin+Vector3.RIGHT*motion.x,heading,cars,car,origin)
	var stop_z: bool = absf(motion.z)>0.00001 and not city.car_fits(origin+Vector3.BACK*motion.z,heading,cars,car,origin)
	contact_normal = -motion.normalized()
	if stop_x != stop_z:
		contact_normal = Vector3.LEFT*signf(motion.x) if stop_x else Vector3.FORWARD*signf(motion.z)
	var frontal := -contact_normal.dot(car.basis.z)
	contact_arm = -contact_normal*city.CAR_RADIUS + car.basis.z*1.40*clampf(frontal*2.0,-1.0,1.0)

func _sweep(game: Node3D, car: Node3D, motion: Vector3, cars: Array[Node3D], walkers: Array[Node3D]) -> void:
	if motion.is_zero_approx():
		return
	var city: Node3D = game.city
	var origin := car.position
	var goal := origin + motion
	var safe := 0.0
	var blocked := 1.0
	while true:
		if city.car_fits(goal,heading,cars,car,origin,walkers):
			car.position = goal
			return
		# First contact wins. Bracket to about one centimetre, then test
		# solids first so a pedestrian behind a stopped car cannot be hit.
		safe = 0.0
		blocked = 1.0
		for i in 5:
			var t := (safe+blocked)*0.5
			if city.car_fits(origin+motion*t,heading,cars,car,origin,walkers):
				safe = t
			else:
				blocked = t
		var at := origin+motion*blocked
		if walkers.is_empty() or not city.car_fits(at,heading,cars,car,origin):
			var prop = city.street_objects.contact(city,car,at)
			if prop:
				var retained: float = city.street_objects.strike(game,car,prop,velocity)
				if retained<1.0:
					var load := absf(speed)*(1.0-retained)
					pitch_rate += minf(0.89,load*0.24)*signf(speed)
					speed *= retained
					velocity *= retained
					# Recheck the remaining sweep. A building just behind a
					# flimsy sign still has to stop the vehicle.
					motion *= safe+(1.0-safe)*retained
					goal = origin+motion
					continue
			impact_material = prop.sound if prop else &"masonry"
			break
		var contact := {"person":null,"point":Vector3.ZERO}
		city.car_fits(at,heading,cars,car,origin,walkers,contact)
		var person: Node3D = contact.person
		if competitor or absf(speed) <= 2.8 or not person or person not in game.people or not game.injuries.hit(game,person,car,velocity,contact.point):
			car.position = origin+motion*safe
			yielded = true
			speed = 0.0
			slip_angle = 0.0
			yaw_rate = 0.0
			velocity = Vector3.ZERO
			return
		# Marked walkers no longer block the remaining fraction of this step.
		# Preserve the caller's array, including when several are hit together.
		var strength := smoothstep(2.8,22.0,absf(speed))
		lift_rate = maxf(lift_rate,0.17+strength*0.49)
		pitch_rate += signf(speed)*(0.23+0.48*strength)
		game.camera_shake = maxf(game.camera_shake,0.063+0.13*strength)
		var keep := 0.946 if wagon else 0.934
		speed *= keep
		velocity *= keep
	_contact(city,car,motion*blocked,cars)
	car.position = origin + motion*safe
	var other_velocity := Vector3.ZERO
	var mass := 0.0
	var other_arm:=Vector3.ZERO
	var other_span:=2.636
	var other_spin:=.0
	if touched:
		other_velocity = touched.get_meta("wake_velocity",-touched.basis.z*float(touched.get_meta("road_speed",0.0)))
		if _struck.has(touched):other_velocity=_struck[touched]
		mass = game.pushes.mass(touched)
		other_arm=car.position+contact_arm-touched.position
		other_span=Impact.wheelbase(touched)
		other_spin=float(touched.get_meta("yaw_rate",.0))+float(touched.get_meta("kick_spin",.0))
	var closing:=-contact_normal.dot(Impact.point_velocity(velocity,yaw_rate,contact_arm)
		-Impact.point_velocity(other_velocity,other_spin,other_arm))
	var material: StringName = &"vehicle" if touched else impact_material
	if closing>hardest:
		hardest = closing
		spark_dir = -contact_normal
		spark_point = car.position + contact_arm
	var point := car.position+contact_arm
	if scrape_delay<=0.0:
		if closing>1.4:
			game.sound.crash(material,point+Vector3.UP*0.54,closing)
			scrape_delay = 0.14
		elif velocity.slide(contact_normal).length()>3.5:
			game.sound.crash(&"scrape",point+Vector3.UP*0.48,velocity.length())
			scrape_delay = 0.27
	if closing >= 5.0:
		game.bodywork.hit(car,point,closing if competitor else closing*(1.-game.wallet.levels[3]*.10))
		if touched and not game.rollovers.is_active(touched):
			game.vehicle_effects._finish_jolt(touched)
			game.bodywork.hit(touched,point,closing)
			if not competitor and closing>6.:
				game.pursuit.incident(game,1.45 if touched.has_meta("patrol") else clampf((closing-5.)*.062,.19,1.28),touched.position,"HIT & RUN",touched.has_meta("patrol") or touched in game.traffic or touched.get_meta("occupied",false))
	if not competitor and touched and not touched.has_meta("race_drive") and not handbrake and (throttle>.15 or brake>.15) and closing<5.25 and not game.rollovers.is_active(touched):
		var dt:=motion.length()/maxf(.001,velocity.length())
		var keep:float=game.pushes.press(game,car,touched,motion*(1.-safe),contact_normal,absf(speed),dt,overlap)
		if keep>0.:
			speed*=keep
			velocity*=keep
			impact=maxf(impact,.08)
			return
	var flipped: bool = touched != null and game.rollovers.hit(game,touched,-contact_normal,point,closing,velocity,car)
	var incoming_velocity:=velocity
	var kick:=resolve(contact_normal,other_velocity,contact_arm,mass,flipped,other_arm,other_span,other_spin)
	if not competitor and closing>=14.:
		game.wrecks.strike(car,touched,point,closing,velocity.distance_to(incoming_velocity))
	if flipped:
		# The struck car will advance on its own simulation step.
		cars.erase(touched)
	elif touched and closing>1.0 and not game.rollovers.is_active(touched):
		# A route car moves on the next traffic update. Until then its
		# new velocity is already in force for this frame's substeps.
		_struck[touched]=other_velocity+kick.limit_length(14.)
		if touched.has_meta("race_drive"):
			var other:RefCounted=touched.get_meta("race_drive")
			other.accept_impact(touched,kick,point)
		elif competitor and touched==game.current_car:
			if game.vehicle_effects.active_car==touched:
				game.vehicle_effects.dynamics.accept_impact(touched,kick,point)
		else:game.pushes.strike(game,touched,kick,point)
	var slide:=motion.slide(contact_normal)*(1.-safe)
	if not slide.is_zero_approx():
		var along:=slide.normalized()
		slide*=clampf(velocity.dot(along)/maxf(.001,incoming_velocity.dot(along)),.0,1.)
	if not slide.is_zero_approx() and city.car_fits(car.position+slide,heading,cars,car,car.position,walkers):
		car.position += slide

# An active race driver already has a suspension and velocity. Apply the
# collision impulse in the tire frame instead of starting a parked-car jolt.
func accept_impact(car:Node3D,kick:Vector3,point:Vector3)->void:
	var forward:=-car.basis.z
	var impulse:=kick.limit_length(14.)
	velocity+=impulse
	_receive(impulse,point-car.position,forward)
	_realign(forward)
	car.set_meta("speed",speed)
	car.set_meta("wake_velocity",velocity)
	car.set_meta("yaw_rate",yaw_rate)
	car.set_meta("side_speed",velocity.dot(car.basis.x))

func drive(game: Node3D, car: Node3D, walkers: Array[Node3D], dt: float) -> void:
	var city: Node3D = game.city
	if design<0:tune(preload("res://scripts/fleet.gd").design(car))
	var previous: float = car.get_meta("speed",0.0)
	var moved_externally := not position.is_equal_approx(car.position) or absf(angle_difference(heading,car.rotation.y))>0.001
	if moved_externally or not is_equal_approx(previous,speed):
		speed = previous
		yaw_rate = 0.0
		impact = 0.0
		slip_angle = 0.0
		rack = 0.0
		gear_delay = 0.0
		car.set_meta("tire_sample",car.position)
		car.set_meta("trail_heading",car.rotation.y)
	heading = car.rotation.y
	handling = car.get_meta("handling",game.SEDAN) if competitor else game.wallet.handling(car.get_meta("handling",game.SEDAN))
	wagon = car.has_meta("wagon")
	wheelbase = 2.58 if wagon else 2.70
	weight=game.pushes.mass(car)
	if not is_equal_approx(float(car.get_meta("length_ratio",1.)),1.):wheelbase=2.636*float(car.get_meta("length_ratio"))
	loose_surface = 0.0
	if city.foot_surface(car.position) == 1:
		loose_surface = 0.55
		if maxf(absf(car.position.x),absf(car.position.z)) > city.LIMIT and city.island.inland(Vector2(car.position.x,car.position.z))<30.0:
			loose_surface = 1.0
	if car.get_meta("series",0) in [6,9]:loose_surface*=.52
	grip = city.road_grip()*(1.0-0.32*loose_surface)*(1. if competitor else 1.+game.wallet.levels[2]*.05)
	scrape_delay = maxf(0.0,scrape_delay-dt)
	# The upgraded coupes can travel more than ten metres in a 100 ms
	# frame. Query the whole reach, including both vehicles' bumpers.
	var max_travel:float=(absf(speed)+dt*(float(handling.power)*grip+boost*29.+10.))*dt
	var near: Array[Node3D] = city._nearby(car.position,game.vehicle_obstacles,7.+max_travel)
	if is_same(near,game.vehicle_obstacles):
		near = near.duplicate()
	_struck.clear()
	hardest = 0.0
	yielded = false
	travel = 0.0
	turn_distance = 0.0
	# Use small steps for stable spring response and a swept car footprint.
	var grade:=Relief.gradient(Vector2(car.position.x,car.position.z))
	# A time step alone is too long for a glancing hit at boosted speed.
	var steps := maxi(1,ceili(maxf(dt/MAX_STEP,max_travel/.49) - 0.00001))
	var h := dt / float(steps)
	for i in steps:
		var start := car.position
		var old_heading := car.rotation.y
		# Component of gravity along the tire path. Retain static brake
		# hold at rest, including when parking on a hill.
		if absf(speed)>.28 and not handbrake:
			var slope:=grade.dot(Vector2(-sin(heading),-cos(heading)))
			speed-=9.81*slope*h/sqrt(1.0+slope*slope)
		var turn := advance(h)
		if absf(turn)>0.000001:
			if city.car_fits(start,heading,near,car,start,walkers):
				car.rotation.y = heading
			else:
				heading = old_heading
				slip_angle -= turn
				# A car hit earlier in this simulation frame has not moved
				# away yet. Hold the angle here but keep the new yaw for
				# the next substep, subject to the usual steering damping.
				if _struck.is_empty():yaw_rate=.0
				velocity = Vector3.FORWARD.rotated(Vector3.UP,heading-slip_angle)*speed
		else:
			heading = old_heading
		turn_distance += angle_difference(old_heading,heading)
		_sweep(game,car,velocity*h,near,walkers)
		travel += (car.position-start).dot(-car.basis.z)
		if yielded:
			break
	position = car.position
	car.set_meta("speed",speed)
	car.set_meta("side_speed",velocity.dot(car.basis.x))
	car.set_meta("yaw_rate",yaw_rate)
	car.set_meta("tire_slip",tire_slip)
