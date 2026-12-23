extends RefCounted

# The courier operates the same steering rack and pedals as the player.
# Its inputs are also useful in course tests without moving a car by hand.
const Line:=preload("res://scripts/race_line.gd")
var car:Node3D
var line:Line
var lane:=1.48
var desired_lane:=1.48
var home:=1.48
var cruise:=23.
var pace:=1.
var steering:=.0
var pedal:=.0
var handbrake:=false
var metres:=.0
var position:=Vector2.ZERO
var aim:=Vector2.ZERO
var target:=.0
var angle:=.0
var corner_gap:=INF
var blocked:=.0
var reverse:=.0
var brake_time:=.0
var stuck:=0
var limit:=INF
var reaction:=.0

func attach(course:Line,vehicle:Node3D,offset:float,speed:float)->void:
	line=course
	car=vehicle
	lane=offset
	desired_lane=offset
	home=offset
	cruise=speed
	steering=.0
	pedal=.0
	handbrake=false
	angle=.0
	blocked=.0
	reverse=.0
	brake_time=.0
	stuck=0
	limit=INF
	reaction=.0
	position=Line.flat(car.position)
	metres=line.progress(position,0)

func plan(dt:float,n:int,grip:float)->void:
	position=Line.flat(car.position)
	metres=line.progress(position,n)
	var v:=float(car.get_meta("speed",0.))
	var pace_now:=absf(v)
	corner_gap=line.turn_at(metres)-metres
	var preview:=clampf(2.76+pace_now*.25,3.46,13.8)
	lane=move_toward(lane,desired_lane,dt*minf(3.7,pace_now*.27))
	var here:=line.point(metres,lane)
	var offset:=here.distance_to(position)
	# Start the turn while there is still room to let the rear wheels
	# follow. A short look-through is more stable after heavy braking.
	if corner_gap<preview+3. or line.turn_at(metres-7.)<metres:
		preview=minf(preview,4.84)
	aim=line.smooth_point(metres+preview,lane)
	angle=angle_difference(car.rotation.y,Line.heading(aim-position))
	var arc:float=car.get_meta("handling").turn
	var brakes:float=car.get_meta("handling").brakes
	var radius:=4.77
	var corner_speed:=minf(9.3,radius*arc*sqrt(grip))
	var brake_cap:=maxf(8.,brakes*grip*.63)
	var ease:=maxf(.0,corner_gap-maxf(6.9,pace_now*.24))
	target=minf(cruise*pace,sqrt(corner_speed*corner_speed+2.*brake_cap*ease))
	target=minf(target,limit)
	if absf(angle)>.43 or offset>2.45:target=minf(target,corner_speed*.93)
	if absf(angle)>.98:target=minf(target,5.4)
	steering=clampf(-angle*2.76,-1.,1.)
	pedal=clampf((target-v)*.47,-1.,1.)
	handbrake=false
	if absf(angle)>1.2 and pace_now>11.:
		handbrake=true
		pedal=0.
	if reverse>0.:
		reverse-=dt
		pedal=-.83 if v> -3.7 else .0
		steering=clampf(angle*2.1,-1.,1.)
		if reverse<=0.:brake_time=.23
		return
	if brake_time>0.:
		brake_time=maxf(.0,brake_time-dt)
		pedal=0.
		handbrake=true
		return
	if pace_now<.65 and (target>2. or limit<2.):blocked+=dt
	else:blocked=.0
	if blocked>.95 or (absf(angle)>2.17 and pace_now<5.):
		reverse=.99
		blocked=.0
		stuck+=1
