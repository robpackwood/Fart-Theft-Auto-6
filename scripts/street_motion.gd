extends RefCounted

# Treat each waypoint as the intersection of two tangents. The vehicle
# follows a circular fillet between them, with a short steering preview.
const RADIUS := 3.08
const PREVIEW := 0.86

static func route_direction(position: Vector3, corner: Vector3, incoming: Vector3, outgoing: Vector3) -> Vector3:
	var toward := corner-position
	var along := toward.dot(incoming)
	var exit := -toward.dot(outgoing)
	var start := corner-incoming*RADIUS
	if along > RADIUS + PREVIEW:
		var lane := start-position
		return (incoming*1.8 + lane-incoming*lane.dot(incoming)).normalized()
	var aim := atan2(maxf(RADIUS-along,0.0),maxf(RADIUS-exit,0.0001))
	aim += (PREVIEW-maxf(along-RADIUS,0.0))/RADIUS
	var center := start+outgoing*RADIUS
	var preview := center + RADIUS*(sin(aim)*incoming-cos(aim)*outgoing)
	if aim > PI*0.5:
		preview = corner+outgoing*(RADIUS*(1.0+aim-PI*0.5))
	return position.direction_to(preview)

static func approach(car: Node3D, goal: float, gap: float, grip: float, dt: float) -> float:
	var now := float(car.get_meta("road_speed",0.0))
	var safe := minf(goal,sqrt(maxf(0.0,2.0*5.35*grip*gap)))
	var decel := 7.1 if safe < now else 2.6
	return move_toward(now,safe,dt*decel*grip)

# Anticipate crossing motion a fraction of a second ahead, leaving room
# to walk around one another instead of oscillating at the collision edge.
static func personal_space(person: Node3D, crowd: Array[Node3D], user: Node3D, desired: Vector3) -> Vector3:
	var separation := Vector3.ZERO
	var at := person.position
	for peer in crowd:
		if peer == person or not peer.visible:
			continue
		var offset := at-peer.position
		var d2 := offset.length_squared()
		if d2 < 0.0001 or d2 > 2.89:
			continue
		var relative: Vector3 = desired-peer.get_meta("walk_velocity",Vector3.ZERO)
		var closing := clampf(-offset.dot(relative)/maxf(0.01,relative.length_squared()),0.0,0.38)
		var closest := offset+relative*closing
		var crowding := maxf(0.0,1.1-closest.length())
		separation += (closest*0.66+offset*0.34).normalized()*crowding*1.9
		if closing > 0.15 and crowding > 0.38:
			separation += Vector3.UP.cross(offset).normalized()*crowding*0.83
	if user != null:
		var away := at-user.position
		separation += away.normalized()*maxf(0.0,1.05-away.length())*2.5
	return (desired+separation).limit_length(maxf(desired.length(),0.67))
