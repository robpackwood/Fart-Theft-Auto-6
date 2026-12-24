extends RefCounted

# Brake for the unit actually ahead in the lane. The first patrol to
# reach a crossing has the right of way, regardless of dispatch order.
var yielding:=false
var ahead:Node3D
var crossing:=false

func clear()->void:
	yielding=false
	ahead=null
	crossing=false

static func approach(speed:float,room:float,grip:float)->float:
	var d:=maxf(.0,room)
	# Leave a short reaction interval in moving traffic. Fade that
	# interval at parking speeds so a queue can close up smoothly.
	var margin:=speed*.43/sqrt(grip)
	var cap:=sqrt(speed*speed+2.*12.*grip*d)
	var follow:=maxf(.0,speed+1.47*(d-margin))
	return lerpf(cap,minf(cap,follow),smoothstep(.0,6.,speed))

func _crossing(car:Node3D,other:Node3D,offset:Vector3,grip:float,first:bool)->float:
	var forward:=-car.basis.z
	var path:=-other.basis.z
	var lateral:=path.dot(car.basis.x)
	var distance:=-offset.dot(car.basis.x)/lateral
	var meet:=offset.dot(forward)+distance*forward.dot(path)
	if distance< -4.9 or meet<3.4 or meet>31.:return INF
	var pace:=maxf(0.,float(car.get_meta("road_speed",0.)))
	var theirs:=float(other.get_meta("road_speed",0.))
	if theirs<1. and distance>4.8:return INF
	var my_time:=meet/maxf(4.,pace)
	var their_time:=distance/maxf(4.,theirs)
	if my_time<their_time-.26 or my_time>their_time+1.57:return INF
	if first and distance>4.4 and absf(my_time-their_time)<=.26:return INF
	return sqrt(2.*13.*grip*maxf(.0,meet-5.91))

func limit(team:Array,car:Node3D,top:float,grip:float)->float:
	clear()
	var forward:=-car.basis.z
	var front:=2.4*float(car.get_meta("length_ratio",1.))
	var cap:=top
	var first:=false
	for unit in team:
		var other:Node3D=unit.car
		if other==car:
			first=true
			continue
		if not unit.showing or not other.visible or other.has_meta("stolen") or other.has_meta("leaving_garage"):continue
		var offset:=other.position-car.position
		if offset.length_squared()>42.*42.:continue
		var distance:=offset.dot(forward)
		var alignment:=-forward.dot(other.basis.z)
		var next:=INF
		var junction:=absf(alignment)<.66
		if junction:
			next=_crossing(car,other,offset,grip,first)
		elif distance>0. and alignment>.0:
			var side:=offset.dot(car.basis.x)
			var vy:=-other.basis.z.dot(car.basis.x)*float(other.get_meta("road_speed",.0))
			var half:=2.26+.75*(1.-alignment)
			if absf(side)>half and absf(side+.32*vy)>half:continue
			var pace:=maxf(0.,float(other.get_meta("road_speed",.0))*alignment)
			var rear:=2.34*float(other.get_meta("length_ratio",1.))
			next=approach(pace,distance-front-rear-1.53,grip)
		if next<cap:
			cap=next
			yielding=true
			ahead=other
			crossing=junction
	return cap
