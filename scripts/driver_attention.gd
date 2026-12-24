extends RefCounted

# Angles are relative to the cabin. Positive yaw looks down a left turn.
# The eyes pick up a change of direction before the neck finishes moving.
var angles:=Vector3.ZERO
var rate:=Vector3.ZERO
var offset:=Vector3.ZERO
var focus:=Vector2.ZERO
var mirror:=.0
var last:=-INF
var phase:=.0

func reset()->void:
	angles=Vector3.ZERO
	rate=Vector3.ZERO
	offset=Vector3.ZERO
	focus=Vector2.ZERO
	mirror=.0
	last=-INF

func _check(now:float,speed:float,steer:float,load:Vector2,stress:float)->float:
	# Vary both the intervals and the glance within each interval.
	# Abandon a check if braking, turning or reacting to an impact.
	var span:=9.4+2.25*phase
	var clock:=now+phase*span
	var elapsed:=fposmod(clock,span)-(4.9+1.68*sin(floor(clock/span)*4.42+phase*6.1))
	var check:=smoothstep(.0,.079,elapsed)*(1.-smoothstep(.348,.484,elapsed))
	var forward:=check*smoothstep(4.,9.,speed)*(1.-smoothstep(.027,.16,absf(steer)))
	forward*=1.-smoothstep(1.6,4.,load.length())
	var reversing:=smoothstep(.36,2.1,-speed)*(.85-.45*absf(steer))
	return maxf(forward,reversing)*(1.-smoothstep(.04,.41,stress))

func advance(dt:float,now:float,turn:float,speed:float,force:Vector2,pitch:float,bank:float,stress:float)->void:
	if dt<=.0:return
	var skipped:=now-last>.31 or now<last or dt>.28
	last=now
	var steer:=clampf(turn,-1.,1.)
	var load:=force.limit_length(9.)
	mirror=_check(now,speed,steer,load,stress)
	var breath:=sin(now*(1.83+.25*phase)+phase*TAU)
	var bend:=clampf(.33*steer,-.327,.327)
	var yaw:=lerpf(bend,-.269,mirror)
	var nod:=.006*breath+.048*mirror+.0065*load.y-.66*pitch
	var roll:=-.51*bank-.0058*load.x+.032*steer-.021*mirror
	var goal:=Vector3(nod,yaw,roll)
	var movement:=Vector3(.00175*load.x,.0014*breath-.00046*absf(load.y),.00198*load.y)
	if skipped:
		angles=goal
		rate=Vector3.ZERO
		offset=movement
	else:
		var count:=maxi(1,ceili(dt*150.))
		var step:=dt/float(count)
		for i in count:
			rate+=((goal-angles)*196.-rate*23.)*step
			angles+=rate*step
		offset=offset.lerp(movement,1.-exp(-dt*14.))
	# Eye target is the remaining angle to the fixation point, in
	# corneal coordinates (metres) used by the portrait shader.
	var sight:=lerpf(.57*steer,-.64,mirror)
	focus.x=clampf((sight-angles.y)*.0095,-.0038,.0038)
	focus.y=clampf(-.00018+.00171*mirror-.003*angles.x,-.0007,.00175)
