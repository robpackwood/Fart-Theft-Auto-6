extends RefCounted

# Build loops in the pedestrian rig's bind space, in metres (+X ahead,
# +Z to the right). The skeleton faces +Z after the final quarter turn.
const Capture:=preload("res://scripts/captured_pose.gd")
const Stride := preload("res://scripts/stride.gd")
const WALK := 1.28
const RUN := 2.70
const SPRINT := 4.72
const FORWARD := Vector3.RIGHT
const SIDES := [-1.,1.]
const SIDE_NAMES := ["Left","Right"]
const HIP_Y := .901
# Horizontal and vertical distances from the ankle to the shared
# contact profile on the underside of the shoes, heel first.
const SOLE := [Vector2(-.061,.058),Vector2(.178,.058),Vector2(.197,.056),Vector2(.212,.051),Vector2(.216,.048)]
const SOLE_PAD := .0017
var turn := Basis(Vector3.UP,-PI*.5)
var joints: Dictionary
var scale:float
var stance:int
var apron:=false
var body:float
var jog:float
var dash:float
var speed:float
var style_speed:float
var step_length:float
var duration:float
var contact:float
var recovery:Vector3
var drive:Vector3
var apex:Vector3
var tuck:Vector3

func _init(skin:Skin, unit:float, variant:int, meters_second:float) -> void:
	scale=unit
	stance=variant
	body=stance*2./3.-1.
	speed=meters_second
	jog=1. if speed>=RUN else 0.
	dash=1. if speed>=SPRINT else 0.
	# Vary cadence without changing ground speed. The clip duration is
	# calculated from the same length used to place the supporting foot.
	style_speed=speed+body*(.41 if jog>0. else .136)
	step_length=Stride.length_at(style_speed)
	duration=step_length*2./speed
	contact=Stride.contact_span(step_length)
	# Key ankle points during swing. X is forward reach, Y the ankle
	# height and Z the shoe pitch. Higher speeds fold the trailing leg
	# up, then carry the knee past the other thigh before extension.
	recovery=Vector3(-.431-.046*jog-.037*dash,.191+.044*jog+.028*dash,-.623-.104*jog-.133*dash)
	tuck=Vector3(-.313-.031*jog,.197+.136*jog+.207*dash,-.676-.18*jog-.276*dash)
	drive=Vector3(-.012+.048*dash,.124+.114*jog+.129*dash,-.216-.09*jog-.131*dash)
	apex=Vector3(.286+.011*jog+.01*dash,.111+.034*jog+.024*dash,.246-.037*jog-.042*dash)
	for i in skin.get_bind_count():
		var name:=skin.get_bind_name(i)
		joints[name]=skin.get_bind_pose(i).affine_inverse().origin*scale

func _support(u:float)->Vector3:
	# Roll around the rear of the outsole on landing and the toes at
	# push-off. A planted foot travels backwards at exactly road speed.
	var load:=u/contact
	var roll:=smoothstep(.26,.73,step_length)
	var pitch:=roll*((.219-.036*jog-.044*dash)*(1.-smoothstep(.0,.216,load))
			-(.57+.036*jog+.037*dash)*smoothstep(.613,1.,load))
	var pivot:=-.066 if pitch>=.0 else .207
	var x:=Stride.reach_at(step_length)-.016-.024*jog-.023*dash-u*step_length
	x+=pivot*(1.-cos(pitch))-.0595*sin(pitch)
	var y:=.0
	var vertical:=Vector2(-sin(pitch),cos(pitch))
	for point:Vector2 in SOLE:
		y=maxf(y,point.dot(vertical))
	return Vector3(x,y+SOLE_PAD,pitch)

func _swing(t:float)->Vector3:
	# Shared endpoint velocities keep toe-off, recovery and the next
	# heel strike continuous. Tangents are per unit of the swing phase.
	var planted:=Vector3(-step_length*(2.-contact),0.,0.)
	var rear:=Vector3(.0,.205+.337*jog+.619*dash,-.681-.49*jog-1.32*dash)
	var high:=Vector3(.983+.22*jog,.0,.0)
	var cross:=Vector3(1.318+.164*dash,-.491-.126*jog-.192*dash,2.41+.541*jog+.529*dash)
	var ahead:=Vector3(.0,-.327-.306*jog-.279*dash,.0)
	var a:=.166-.026*jog-.041*dash
	var b:=.327
	var c:=.611
	var d:=.84+.014*jog+.013*dash
	if t<a:return _curve(_support(contact),recovery,planted,rear,t/a,a)
	if t<b:return _curve(recovery,tuck,rear,high,(t-a)/(b-a),b-a)
	if t<c:return _curve(tuck,drive,high,cross,(t-b)/(c-b),c-b)
	if t<d:return _curve(drive,apex,cross,ahead,(t-c)/(d-c),d-c)
	return _curve(apex,_support(.0),ahead,planted,(t-d)/(1.-d),1.-d)

func _curve(a:Vector3,b:Vector3,va:Vector3,vb:Vector3,t:float,span:float)->Vector3:
	return a.bezier_interpolate(a+va*(span/3.),b-vb*(span/3.),b,t)

func _hip_height(phase:float,rebound:float)->float:
	if jog==.0:return HIP_Y-.025+.018*rebound
	# During a run both feet clear the ground. Follow a ballistic arc
	# between push-off and impact, matching vertical speed on landing.
	var support:=duration*.5*contact
	var flight:=duration*.5-support
	var t:=fposmod(phase,PI)/PI
	var ground:=.847+.0015*body
	if t<=contact:
		var load:=t/contact
		return ground-4.905*flight*support*load*(1.-load)
	var air:=(t-contact)/(1.-contact)
	return ground+4.905*flight*flight*air*(1.-air)

func _leg(pose:Dictionary, prefix:String, hip:Vector3, toe:Vector4, pitch:float, side:float) -> void:
	var thigh:=prefix+"UpLeg"
	var shin:=prefix+"Leg"
	var shoe:=prefix+"Foot"
	var upper:Vector3=joints[shin]-joints[thigh]
	var lower:Vector3=joints[shoe]-joints[shin]
	var goal:=Vector3(toe.x,toe.y,toe.z)
	var delta:=goal-hip
	var d:=delta.length()
	var axis:=delta/d
	var pole:=Vector3(1.,0.,side*(.11+.021*body)).slide(axis).normalized()
	var along:=(upper.length_squared()+d*d-lower.length_squared())/(2.*d)
	var knee:=axis*along+pole*sqrt(maxf(0.,upper.length_squared()-along*along))
	pose[thigh]=turn*Basis(Quaternion(upper.normalized(),knee.normalized()))
	pose[shin]=turn*Basis(Quaternion(lower.normalized(),(delta-knee).normalized()))
	var foot:=turn*Basis(Vector3.UP,toe.w)*Basis(Vector3.BACK,pitch)
	pose[shoe]=foot

func sample(phase:float) -> Dictionary:
	var take:=Capture.gait(phase,jog,.13+.16*posmod(stance,4))
	var roll:=sin(phase-.04)
	var lead:=cos(phase-.15)
	var rebound:=-cos(2.*phase-(1.781*jog-.481*dash))
	var position:=Vector3(.0,_hip_height(phase,rebound),-(.028-.012*jog)*roll)
	var pelvis:=Basis(Vector3.UP,-(.098+.045*jog+.031*dash)*lead)*Basis(FORWARD,-.044*roll)*Basis(Vector3.BACK,-.072*jog-.046*dash)
	var hip_turn:=take[Capture.HIPS]
	position.z=lerpf(position.z,take[Capture.TRAVEL].x,.52)
	position.y+=take[Capture.TRAVEL].y*(.45-.22*jog)
	pelvis=pelvis.slerp(Basis(Vector3.UP,hip_turn.y)*Basis(FORWARD,-hip_turn.z)*Basis(Vector3.BACK,hip_turn.x-.09*jog),.61)
	var pose:={}
	var shoes:Array[Vector4]=[]
	var angles:Array[float]=[]
	var socket:Array[Vector3]=[]
	for i in 2:
		var side:float=SIDES[i]
		var hip:String=SIDE_NAMES[i]+"UpLeg"
		var u:=fposmod(phase+i*PI,TAU)/PI
		var lift:=maxf(.0,(u-contact)/(2.-contact))
		var state:=_support(u) if u<=contact else _swing(lift)
		state.y+=smoothstep(.0,.25,minf(lift,1.-lift))*.19*take[Capture.ANKLE+i*Capture.SIDE].y
		var width:=.087-.022*jog+.007*body+.015*sin(lift*PI)
		var foot:=Vector4(state.x,state.y,side*width,-side*(.082-.039*jog))
		shoes.append(foot)
		angles.append(state.z)
		var off:Vector3=pelvis*(joints[hip]-joints["Hips"])
		socket.append(off)
		var link:String=SIDE_NAMES[i]+"Leg"
		var end:String=SIDE_NAMES[i]+"Foot"
		var reach:float=joints[hip].distance_to(joints[link])+joints[link].distance_to(joints[end])-.0016
		var across:=Vector2(position.x+off.x-foot.x,position.z+off.z-foot.z)
		var ceiling:=foot.y-off.y+sqrt(maxf(.01,reach*reach-across.length_squared()))
		var margin:=maxf(0.,.019-absf(ceiling-position.y))
		position.y=minf(position.y,ceiling)-margin*margin/.076
	pose["position"]=turn*position/scale
	pose["Hips"]=turn*pelvis
	for i in 2:
		_leg(pose,SIDE_NAMES[i],position+socket[i],shoes[i],angles[i],SIDES[i])
	var lean:=.124+.135*jog+.142*dash+.029*body+.027*rebound
	# Delay chest rotation through the spine. Separate the loading of the
	# supporting leg from the forward swing of the opposite hand.
	var lag:=.08+.058*jog+.026*body
	var travel:=.114+.08*jog+.032*dash
	var twist:=travel*cos(phase-.251-lag)
	var tilt:=roll*(.045-.019*jog)+.024*body
	var thorax:=take[Capture.CHEST]
	twist=lerpf(twist,thorax.y*1.28,.68)
	tilt=lerpf(tilt,-thorax.z,.69)
	lean-=thorax.x*.77
	pose["Spine"]=turn*Basis(Vector3.UP,travel*.19*cos(phase-.12))*Basis(Vector3.BACK,-lean*.75)
	pose["Spine1"]=turn*Basis(Vector3.UP,travel*.646*cos(phase-.23))*Basis(Vector3.BACK,-lean*.928)
	var yaw:=Basis(Vector3.UP,twist)*turn
	pose["Spine2"]=yaw*Basis(FORWARD,tilt)*Basis(Vector3.BACK,-lean)
	# Keep the eyes up as the sternum leans into the run.
	var look:=(.052-.026*jog)*sin(phase-.663)+body*.051
	look+=take[Capture.HEAD].y*.81
	pose["Neck"]=Basis(Vector3.UP,look*.62)*Basis(Vector3.RIGHT,.281+lean*.54)*turn
	pose["Head"]=Basis(Vector3.UP,look)*Basis(Vector3.RIGHT,.207-take[Capture.HEAD].x*.75+.026*body+.021*rebound+.044*jog)*Basis(Vector3.BACK,tilt*.52)*turn
	for i in 2:
		_arm(pose,SIDE_NAMES[i],SIDES[i],phase,yaw,take[Capture.ARM+Capture.SIDE*i],take[Capture.SHOULDER+Capture.SIDE*i])
	return pose

func _arm(pose:Dictionary, prefix:String, side:float, phase:float, yaw:Basis,arm:Vector3,shoulder:Vector3) -> void:
	# A shoulder drives opposite the advancing thigh. The elbow folds
	# toward the chest, then opens as it passes the rear pocket.
	var swing:=side*cos(phase-.184-.082*body)
	var follow:=side*cos(phase-.431-.077*body)
	var elbow:=-.203-.205*jog+.031*dash+(.302+.228*jog+.275*dash+.039*body)*swing
	elbow=lerpf(elbow,-.188-.219*jog+arm.x*(1.81+.68*jog),.65-.26*dash)
	# Carry the whole forearm a little higher on the forward sprint
	# stroke. Preserve the captured elbow bend and rearward reach.
	elbow+=.036*dash*smoothstep(.0,1.,swing)
	var flex:=elbow+arm.y*.67+.367+.132*follow+.058*body+jog*(.964+.128*follow)+.213*dash
	var roll:=side*sin(phase-.32)
	var lift:=-shoulder.y*3.2+.121-.044*swing+.021*body-.044*dash+.021*roll
	# Open the rear elbow slightly as the wrist passes the belt.
	var sweep:=smoothstep(.08,.831,-swing)*(.376*jog+.624*dash)
	var spread:=1.22-side*.38*arm.z-.027*body-.053*jog+.024*dash-.091*sweep
	if apron:spread-=.169
	var inward:=smoothstep(-.13,.951,follow)*jog
	var stroke:=.047*swing+.052*jog*follow-3.1*shoulder.z
	pose[prefix+"Shoulder"]=yaw*Basis(Vector3.UP,side*stroke)*Basis(FORWARD,side*lift)
	pose[prefix+"Arm"]=yaw*Basis(Vector3.BACK,elbow)*Basis(FORWARD,side*spread)
	pose[prefix+"ForeArm"]=yaw*Basis(Vector3.BACK,flex)*Basis(FORWARD,side*(1.462+.038*jog+.209*inward-.083*sweep))*Basis(Vector3.BACK,.192)
	var wrist:=side*cos(phase-.659-.09*body)
	var hand:=yaw*Basis(Vector3.BACK,flex-.081+.095*wrist)*Basis(FORWARD,side*(1.502+.032*jog+.206*inward-.067*sweep))*Basis(Vector3.BACK,.362-.18*jog)
	pose[prefix+"Hand"]=hand
