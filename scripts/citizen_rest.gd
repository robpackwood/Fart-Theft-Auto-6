extends "res://scripts/citizen_gait.gd"

# All coordinates are in metres relative to the T pose. +X is forward,
# +Y is up and +Z is the right side. Build each idle cycle around the
# planted shoes, then aim gestures relative to the moving rib cage.
enum { RIGHT_HIP, COLLAR, CLASP, LEFT_HIP, SLEEVE, CROSS_ARMS, CHIN, EAR, LAP }
const SEATED_GESTURES := [LAP,LAP,CROSS_ARMS,CLASP]

# Each standing pose gives half-width, stagger, weight on the right hip and toe-out.
const STANCE := [
	Vector4(.125,-.051,.72,.136), Vector4(.096,.072,-.48,.087),
	Vector4(.106,-.018,.16,.159), Vector4(.115,.068,-.89,.118),
	Vector4(.127,.021,-.19,.173), Vector4(.132,-.081,.81,.112),
	Vector4(.097,.053,-.63,.092), Vector4(.119,-.034,.42,.133)
]

const SEAT_DEPTH := [-.039,-.014,-.067,-.028]
const SEAT_LEAN := [.032,.141,-.067,.185]
const THIGH_TILT := [Vector2(1.331,1.224),Vector2(1.246,1.371),Vector2(1.234,1.28),Vector2(1.381,1.232)]
const SHIN_TILT := [Vector2(-.331,.076),Vector2(-.051,-.263),Vector2(-.033,.036),Vector2(-.38,-.145)]
const LAP_HEIGHT := [Vector2(.685,.63),Vector2(.652,.705)]

func _init(skin:Skin, unit:float, variant:int)->void:
	super(skin,unit,variant,WALK)
	body=STANCE[stance].z

func _stand(pose:Dictionary,phase:float,shift:float,breath:float)->Vector3:
	var style:Vector4=STANCE[stance]
	var hips:=Vector3(.011+.005*sin(phase+.46),.897+.0017*breath,shift)
	var pelvis:=Basis(Vector3.UP,style.y*1.27+shift*.61)*Basis(FORWARD,-shift*1.09)
	var offsets:Array[Vector3]=[]
	var targets:Array[Vector4]=[]
	for i in 2:
		var side:float=SIDES[i]
		var prefix:String=SIDE_NAMES[i]
		var anchor:=Vector4(-.03+side*style.y,.059,side*style.x,-side*style.w+.026*body)
		var upper:Vector3=joints[prefix+"UpLeg"]
		var knee:Vector3=joints[prefix+"Leg"]
		var foot:Vector3=joints[prefix+"Foot"]
		var offset:Vector3=pelvis*(upper-joints["Hips"])
		var reach:=upper.distance_to(knee)+knee.distance_to(foot)-.0019
		var across:=Vector2(hips.x+offset.x-anchor.x,hips.z+offset.z-anchor.z)
		var ceiling:=anchor.y-offset.y+sqrt(reach*reach-across.length_squared())
		# Ease into a straight leg as the weight passes over that foot.
		var margin:=maxf(.0,.007-absf(ceiling-hips.y))
		hips.y=minf(hips.y,ceiling)-margin*margin/.028
		offsets.append(offset)
		targets.append(anchor)
	pose["Hips"]=turn*pelvis
	for i in 2:
		_leg(pose,SIDE_NAMES[i],hips+offsets[i],targets[i],.0,SIDES[i])
	return hips

var seat_height:=.0

func _sit(pose:Dictionary)->Vector3:
	# Default to the train bench. Use the chair fit for outdoor diners.
	var hips:=Vector3(SEAT_DEPTH[stance],.649,.0)
	if seat_height>0.:
		hips=Vector3(.055 if stance==0 else .028+.23*SEAT_DEPTH[stance],seat_height+.163,.0)
	pose["Hips"]=turn
	for i in 2:
		var side:float=SIDES[i]
		var prefix:String=SIDE_NAMES[i]
		var upper:Vector3=joints[prefix+"UpLeg"]
		var knee:Vector3=joints[prefix+"Leg"]
		var foot:Vector3=joints[prefix+"Foot"]
		var thigh:=Basis(FORWARD,-side*(.024+.032*stance))*Basis(Vector3.BACK,THIGH_TILT[stance][i])
		var shin:=Basis(FORWARD,-side*.028)*Basis(Vector3.BACK,SHIN_TILT[stance][i])
		if seat_height>0.:
			# On a rigid chair the knee must clear the forward edge.
			# Aim for the same ankle height across different builds.
			shin=Basis(FORWARD,-side*.028)*Basis(Vector3.BACK,-.175+.16*SHIN_TILT[stance][i])
			var rise:float=hips.y+upper.y-joints["Hips"].y+(shin*(foot-knee)).y-.154
			var leg:=knee-upper
			var flex:=acos(clampf(rise/Vector2(leg.x,leg.y).length(),-.99,.99))-atan2(leg.x,-leg.y)
			thigh=Basis(FORWARD,-side*.045)*Basis(Vector3.BACK,flex)
		var ankle:Vector3=hips+(upper-joints["Hips"])+thigh*(knee-upper)+shin*(foot-knee)
		var pitch:=-PI*.5
		for point:Vector2 in SOLE:
			if point.x>.0:
				var drop:=clampf((ankle.y-SOLE_PAD)/point.length(),.0,1.)
				pitch=maxf(pitch,atan2(point.y,point.x)-asin(drop))
		pose[prefix+"UpLeg"]=turn*thigh
		pose[prefix+"Leg"]=turn*shin
		var shoe:=turn*Basis(Vector3.UP,-side*.13)*Basis(Vector3.BACK,pitch)
		pose[prefix+"Foot"]=shoe
	return hips

func rest(phase:float,seated:bool)->Dictionary:
	var pose:={}
	var breath:=sin(phase*2.+.54+stance*.41)+.13*sin(phase*3.)
	var onset:=.59+fposmod(stance*.448,1.29)
	var reach:=smoothstep(onset,onset+.964,phase)*(1.-smoothstep(3.61,4.697,phase))
	var hold:=smoothstep(onset+.55,onset+.94,phase)*(1.-smoothstep(3.28,3.83,phase))
	if stance==CROSS_ARMS:reach=.971+.029*reach
	elif stance==CLASP:reach=smoothstep(.056,.987,phase)*(1.-smoothstep(4.89,5.93,phase))
	var glance:=smoothstep(4.36,4.93,phase)*(1.-smoothstep(5.46,5.98,phase))
	var sway:=sin(phase+.92*stance)
	var shift:=.043*body+.023*sway+.019*body*reach
	var hips:=_sit(pose) if seated else _stand(pose,phase,shift,breath)
	pose["position"]=turn*hips/scale
	var side_bend:=shift*1.29
	var yaw:=.112*body+.036*sway+.055*body*hold
	var lean:=.119+.023*breath+.029*sway
	var look:=.086*body+.048*sway+glance*(.37 if stance%2==0 else -.317)
	var nod:=.192+.013*breath+.009*sway
	if seated:
		lean+=SEAT_LEAN[stance]
		side_bend*=.62
		look-=(.29 if stance%2 else -.26)*hold
		nod+=.103*hold
	else:
		match stance:
			RIGHT_HIP, LEFT_HIP:
				look+=.33*body*reach
				side_bend+=.042*body*hold
			COLLAR:
				nod+=.23*hold
				look-=.077*hold
			CLASP, CROSS_ARMS:look-=.246*reach
			SLEEVE:
				lean+=.092*reach
				nod+=.406*hold
			CHIN:
				nod+=.097*hold
				side_bend-=.047*hold
			EAR:
				side_bend-=.05*reach
				look-=.12*reach
	if not seated:
		var take:=Capture.sample(Capture.idle,phase+stance*.88)
		var ease:=1.-.77*reach
		lean-=take[Capture.CHEST].x*ease
		yaw+=take[Capture.CHEST].y*ease
		look+=take[Capture.HEAD].y*.68*ease
		nod-=take[Capture.HEAD].x*.8*ease
	var torso:=Basis(Vector3.UP,yaw)
	pose["Spine"]=turn*Basis(FORWARD,side_bend)*Basis(Vector3.BACK,.015-.009*breath)
	pose["Spine1"]=turn*Basis(FORWARD,side_bend*.87)*Basis(Vector3.BACK,-lean*.43)
	pose["Spine2"]=turn*torso*Basis(FORWARD,-side_bend*.83)*Basis(Vector3.BACK,-lean)
	pose["Neck"]=turn*Basis(Vector3.UP,look*.55)*Basis(Vector3.BACK,-nod-.159)
	pose["Head"]=turn*Basis(Vector3.UP,look)*Basis(FORWARD,side_bend*.59)*Basis(Vector3.BACK,-nod)
	var trunk:=hips
	var joint:="Hips"
	for child:String in ["Spine","Spine1","Spine2"]:
		trunk+=turn.transposed()*(pose[joint]*(joints[child]-joints[joint]))
		joint=child
	for i in 2:
		_arm_at_rest(pose,SIDE_NAMES[i],SIDES[i],trunk,torso,phase,reach,hold,seated)
	return pose

func _arm_at_rest(pose:Dictionary,prefix:String,side:float,trunk:Vector3,yaw:Basis,
		phase:float,reach:float,hold:float,seated:bool)->void:
	var weight:=side*body
	var breath:=sin(2.*phase+stance*.41)
	var chest:Basis=turn.transposed()*pose["Spine2"]
	var collar:=yaw*Basis(FORWARD,side*(.119+.032*weight-.013*breath))
	var arm:Vector3=joints[prefix+"Shoulder"]
	var socket:Vector3=chest*(arm-joints["Spine2"])+collar*(joints[prefix+"Arm"]-arm)
	var swing:=-.078+.14*weight+.076*sin(phase+2.*side)
	var flex:=.361+swing+.055*breath-.064*weight
	pose[prefix+"Shoulder"]=turn*collar
	pose[prefix+"Arm"]=turn*yaw*Basis(Vector3.BACK,swing)*Basis(FORWARD,side*(1.216+.02*weight-(.168 if apron else .0)))
	pose[prefix+"ForeArm"]=turn*yaw*Basis(Vector3.BACK,flex)*Basis(FORWARD,side*1.493)*Basis(Vector3.BACK,.185)
	pose[prefix+"Hand"]=turn*yaw*Basis(Vector3.BACK,flex*.59)*Basis(FORWARD,side*1.51)*Basis(Vector3.BACK,.324)
	# A gesture specifies the wrist point, direction of the fingers and
	# back of the hand. The elbow follows a separate, outwards-facing pole.
	var amount:=reach
	var target:=Vector3.ZERO
	var fingers:=Vector3(.0,-1.,.0)
	var back:=Vector3(.95,.0,.31*side)
	var pole:=Vector3(-.51,-.84,side*.78)
	var gesture:=stance
	if seated:
		amount=1.
		gesture=SEATED_GESTURES[stance]
		if gesture==LAP:
			# Rest palms at different heights on the sloping thighs.
			var palm:float=LAP_HEIGHT[stance][int(side>0.)]
			if seat_height>0.:palm+=.052
			target=Vector3(.184+.032*weight-.011*hold,palm,.122*side)-trunk
			fingers=Vector3(.84,-.309,-.151*side)
			pole=Vector3(-.765,-.84,.311*side)
			back=Vector3(.21,1.,.17*side)
	if amount>.0:
		match gesture:
			RIGHT_HIP, LEFT_HIP:
				if (gesture==RIGHT_HIP and side>0.) or (gesture==LEFT_HIP and side<0.):
					target=Vector3(.076,-.297,side*.169)
					fingers=Vector3(.539,-.814,-side*.304)
					back=Vector3(.5,.0,.87*side)
					pole=Vector3(-.71,-.217,.89*side)
			COLLAR:
				if side<0.:
					target=Vector3(.176,-.044+.024*hold,-.106+.012*breath)
					fingers=Vector3(-.117,.713,.549)
					pole=Vector3(.62,-1.,-.51)
			CLASP:
				target=Vector3(.206-.023*side,-.281-.024*side,.084*side)
				fingers=Vector3(.119,-.321,-side)
			SLEEVE:
				# Raise a wrist, then brush the other sleeve.
				if side>0.:
					target=Vector3(.254,-.128,.024)
					fingers=Vector3(-.087,.053,-1.)
					back=Vector3(-.082,1.,.0)
					pole=Vector3(.49,-.86,.78)
				else:
					amount=smoothstep(.147,1.,reach)
					target=Vector3(.274,-.061,-.098+.055*hold+.015*breath)
					fingers=Vector3(-.143,.044,.947)
					back=Vector3(.41,.86,.0)
					pole=Vector3(.86,-1.,-.81)
			CROSS_ARMS:
				target=Vector3(.231+.011*side,-.101+.054*side,-.078*side)
				fingers=Vector3(-.15,.167,-side)
				pole=Vector3(.43,-.82,.76*side)
			CHIN:
				pole=Vector3(.62,-.95,.15*side)
				if side>0.:
					target=Vector3(.204,.074+.009*breath,.053)
					fingers=Vector3(-.466,.807,-.34)
					back=Vector3(.56,.0,.81)
				else:
					target=Vector3(.227,-.198,.036)
					fingers=Vector3(.07,.08,1.)
			EAR:
				if side<0.:
					# Mirror the captured phone hand onto the left side.
					# Map the shoulder-relative motion into the reach solver's
					# forward/up/right frame, retaining the earpiece offset.
					var onset:=.59+fposmod(stance*.448,1.29)
					var t:=clampf((phase-onset)/3.27,.0,1.)
					var arm_axis:=Capture.direction(Capture.phone,t,0)
					var hand_axis:=Capture.direction(Capture.phone,t,1)
					var wrist:=.31*arm_axis+.254*hand_axis
					target=Vector3(.111,.223,-.187+.007*breath)
					target+=Vector3(-wrist.z-.19,wrist.y-.033,-wrist.x-.094).limit_length(.033)*.68
					pole=Vector3(-arm_axis.z,arm_axis.y,-.61-arm_axis.x)
					fingers=Vector3(-.418,.74,.626)
					back=Vector3(.15,.0,-1.)
	if target!=Vector3.ZERO:
		# The rigid crest, bib and raised pockets sit beyond the shirt.
		if apron:
			match gesture:
				RIGHT_HIP, LEFT_HIP:target+=Vector3(.047,.0,.043*side)
				COLLAR:target.x+=.072
				CLASP:
					target+=Vector3(.135,.026,.0)
					pole=Vector3(.32,-.83,side*1.58)
				SLEEVE,CROSS_ARMS:target.x+=.032
				CHIN:target.x+=.032 if side<0. else .0
		var to:=target-socket if gesture==LAP else yaw*target-socket
		_reach(pose,prefix,side,amount,to,yaw*pole,yaw*fingers,yaw*back)

func _reach(pose:Dictionary,prefix:String,side:float,weight:float,goal:Vector3,
		pole:Vector3,fingers:Vector3,back:Vector3)->void:
	var upper:Vector3=joints[prefix+"ForeArm"]-joints[prefix+"Arm"]
	var lower:Vector3=joints[prefix+"Hand"]-joints[prefix+"ForeArm"]
	var shoulder:Basis=turn.transposed()*pose[prefix+"Arm"]
	var forearm:Basis=turn.transposed()*pose[prefix+"ForeArm"]
	var rest:Basis=turn.transposed()*pose[prefix+"Hand"]
	var a:=shoulder*upper
	var b:=forearm*lower
	var neutral:=a+b
	# Bring the wrist around the jacket instead of straight through it.
	var arc:=4.*weight*(1.-weight)
	var target:=neutral.lerp(goal,weight)+arc*Vector3(.141,.0,.045*side)
	target=target.limit_length(upper.length()+lower.length()-.0001)
	var axis:=target.normalized()
	var bend:=a.slide(neutral.normalized()).normalized().lerp(pole,weight)
	bend=bend.slide(axis).normalized()
	var d:=target.length()
	var along:=(d*d+upper.length_squared()-lower.length_squared())/(2.*d)
	var elbow:=axis*along+bend*sqrt(maxf(.0,upper.length_squared()-along*along))
	var fore:=(target-elbow).normalized()
	var swing:=_hinge(elbow,fore)*_hinge(a,b).transposed()
	pose[prefix+"Arm"]=turn*Basis(Quaternion(a.normalized(),elbow.normalized()))*shoulder
	var z_axis:=side*fingers.normalized()
	var x_axis:=back.cross(z_axis).normalized()
	var wrist:=(swing*rest).slerp(Basis(x_axis,z_axis.cross(x_axis),z_axis),weight)
	# Roll the forearm with the palm to avoid twisting a full turn over
	# the last few centimetres of a cuff.
	forearm=swing*forearm
	var twist:=forearm.y.slide(fore).signed_angle_to(wrist.y.slide(fore),fore)
	pose[prefix+"ForeArm"]=turn*Basis(fore,clampf(twist,-1.17,1.17)*.55)*forearm
	pose[prefix+"Hand"]=turn*wrist

# Transport the forearm along the bend axis. Turning a lowered hand
# straight up can otherwise flip the shortest rotation at 180 degrees.
func _hinge(upper:Vector3,fore:Vector3)->Basis:
	var x:=fore.normalized()
	var z:=upper.cross(x).normalized()
	return Basis(x,z.cross(x),z)
