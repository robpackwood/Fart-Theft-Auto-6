extends "res://scripts/citizen_rest.gd"

# One six-second take in the same metre frame as CitizenRest. Grip
# registration is measured from the bind wrists of the street skeleton.
const Posture:=preload("res://scripts/citizen_posture.gd")
const CYCLE:=6.
const FRAMES:=240
const MOUNT:=.434
const HANDLE:=.926
const SPAN:=.229

static func pressure(angle:float)->float:
	return smoothstep(.32,.68,angle)*(1.-smoothstep(2.13,2.44,angle))+smoothstep(3.17,3.38,angle)*(1.-smoothstep(4.68,4.99,angle))

static func stroke(angle:float)->float:
	return .005*.5*(1.-cos(42.*angle))*pressure(angle)

static func grip(side:float,wrist:Vector3)->Vector3:
	return Vector3(.001,-.052,.037*side)+Vector3(-.042,1.275,.763*side)-wrist

func take(player:AnimationPlayer,outfit:MeshInstance3D)->AnimationLibrary:
	var rig:Skeleton3D=outfit.get_node(outfit.skeleton)
	var frames:=[]
	for i in FRAMES:frames.append(press(i*TAU/FRAMES))
	var clip:=Posture.keyframes(player.get_animation(Posture.IDLE),rig,outfit.skin,frames,CYCLE,1.69)
	var library:=AnimationLibrary.new()
	library.add_animation(Posture.IDLE,clip)
	return library

func press(angle:float)->Dictionary:
	var pose:={}
	var weight:=pressure(angle)
	var breath:=sin(angle*2.)
	var sway:=.018*sin(angle+.3)
	var bounce:=stroke(angle)
	var hips:=_stand(pose,angle,sway,breath)
	var shift:=.009*sin(angle*3.)
	var lean:=.347+.162*weight+.027*breath+.016*sin(42.*angle)*weight
	var glance:=smoothstep(4.77,5.33,angle)*(1.-smoothstep(5.76,6.27,angle))
	var look:=.617*glance+.044*sin(angle)
	var nod:=.753+.088*weight+.035*breath-.415*glance
	var yaw:=Basis(Vector3.UP,.044*breath)
	pose.position=turn*hips/scale
	pose.Spine=turn*Basis(Vector3.BACK,-.17*lean)
	pose.Spine1=turn*Basis(FORWARD,.034*breath)*Basis(Vector3.BACK,-lean*.712)
	pose.Spine2=turn*yaw*Basis(FORWARD,shift)*Basis(Vector3.BACK,-lean)
	pose.Neck=turn*Basis(Vector3.UP,look*.68)*Basis(Vector3.BACK,-nod-.114)
	pose.Head=turn*Basis(Vector3.UP,look)*Basis(Vector3.BACK,-nod)
	var trunk:=hips
	var joint:="Hips"
	for child:String in ["Spine","Spine1","Spine2"]:
		trunk+=turn.transposed()*(pose[joint]*(joints[child]-joints[joint]))
		joint=child
	for i in 2:
		var key:String=SIDE_NAMES[i]
		var side:float=SIDES[i]
		_arm_at_rest(pose,key,side,trunk,yaw,angle,.0,.0,false)
		var socket:Vector3=trunk+turn.transposed()*(pose.Spine2*(joints[key+"Shoulder"]-joints.Spine2)
			+pose[key+"Shoulder"]*(joints[key+"Arm"]-joints[key+"Shoulder"]))
		var fingers:=Vector3(1.,-.31-.17*weight,-.087*side).normalized()
		var palm:=Vector3.UP
		var z_axis:=side*fingers
		var x_axis:=palm.cross(z_axis).normalized()
		var hand:=Basis(x_axis,z_axis.cross(x_axis),z_axis)
		var bar:=Vector3(MOUNT,HANDLE+bounce,SPAN*side)
		var aim:Vector3=bar-hand*grip(side,joints[key+"Hand"])-socket
		_reach(pose,key,side,1.,aim,Vector3(-.749,-.346,.931*side),fingers,palm)
	return pose
