extends RefCounted

# Ground track in course metres. Steer underwater, then commit to a
# launch. The swimmer can turn, stop or boost without towing the pod.
const Course:=preload("res://scripts/power_course.gd")
const PERIOD:=3.275
const GRAVITY:=9.81
const RUN_UP:=.325

var started:=false
var locked:=false
var at:=Vector2.ZERO
var velocity:=Vector2.ZERO
var launch:=Vector2.ZERO
var origin:=.0
var vertical:=.0
var phase:=.0
var y:=.0
var pitch:=.0
var roll:=.0
var lift:=.0
var heading:=Vector2.UP
var position:=Vector2.ZERO

func step(i:int,t:float,dt:float,span:float,target:Vector2,pace:Vector2,course:Course)->void:
	var side:=1. if i==0 else -1.
	var outward:=smoothstep(span-1.91,span,t)
	var lane:=side*(2.12+.43*sin(t*2.47)+4.56*outward)
	var lead:=1.89+1.05*sin(t*1.852+i)+5.19*outward
	var goal:=target+Vector2(lead,lane)
	var half_air:=sqrt(2.*(1.37 if i==2 else 1.11)/GRAVITY)
	phase=fposmod(t+.0625,PERIOD)-PERIOD*.5
	var travel:=phase+half_air
	var flight:=2.*half_air
	var duration:=minf(dt,t)
	var water:=course.water
	if not started:
		started=true
		at=target+Vector2(-3.01,lane)-pace*duration
		velocity=Vector2(clampf(pace.x+4.36,4.9,10.95),.48*side)
		roll=.0
		locked=false
	if travel>flight+.12 or travel< -RUN_UP:locked=false
	if not locked:
		var old:=velocity
		var desired:=pace+(goal-at)*Vector2(1.27,1.85)
		desired.x=clampf(desired.x,2.27,11.81)
		desired.y=clampf(desired.y,-3.42,3.42)
		velocity=velocity.move_toward(desired,8.9*duration)
		at+=(velocity+old)*(.5*duration)
		var turn:=old.angle_to(velocity)/maxf(.001,duration)
		roll=lerpf(roll,clampf(-turn*.36,-.42,.42),1.-exp(-duration*5.7))
		if travel>=-RUN_UP and travel<=flight:
			locked=true
			launch=at-velocity*travel
			var end:=launch+velocity*flight
			var clock:=water.clock-travel
			origin=water.height(course.at(launch.x,launch.y),clock)
			var landing:=water.height(course.at(end.x,end.y),clock+flight)
			vertical=(landing-origin)/flight+GRAVITY*half_air
	else:
		at=launch+velocity*travel
		roll*=exp(-duration*2.17)
	position=course.at(at.x,at.y)
	heading=(course.axis*velocity.x+course.side*velocity.y).normalized()
	var level:=water.height(position)
	var glide:=level-.84-.12*cos(phase*3.67)
	var blend:=smoothstep(-RUN_UP,-.095,travel)*(1.-smoothstep(flight+.094,flight+.396,travel))
	# Continue the tangent under the surface and recover into a glide.
	# Only the submerged recovery is allowed to follow passing waves.
	var elapsed:=clampf(travel,-.15,flight+.15)
	var ballistic:=origin+elapsed*(vertical-GRAVITY*.5*elapsed)
	y=lerpf(glide,ballistic,blend)
	pitch=atan2(vertical-GRAVITY*elapsed,velocity.length())*blend
	lift=y-level
