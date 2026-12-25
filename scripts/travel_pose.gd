extends RefCounted

# One-shot segments from the same 100STYLE takes as the gait cycles.
# See docs/graphics/3.8.39/transitions.py for frames and retargeting.
const DATA:=preload("res://assets/performers/transitions.tres")
const Pose:=preload("res://scripts/captured_pose.gd")
const COUNT:=5 # hips, chest, gaze relative to chest, left and right arms
const DRIVE:=0
const BRAKE:=1
const CORNER:=2
static var walk:Array[PackedVector3Array]=[DATA.get_meta("fw_drive"),DATA.get_meta("fw_brake"),DATA.get_meta("fw_turn")]
static var run:Array[PackedVector3Array]=[DATA.get_meta("fr_drive"),DATA.get_meta("fr_brake"),DATA.get_meta("fr_turn")]

var last_speed:=.0
var launch:=1.
var release:=1.
var launch_side:=1.
var release_side:=1.
var run_blend:=.0
var pressure:=.0
var corner_time:=.0
var corner:=.0
var catching:=false
var braking:=false

func reset(meters:=.0)->void:
	last_speed=meters
	launch=1.
	release=1.
	corner=.0
	corner_time=.0
	pressure=.0
	run_blend=.0
	catching=false
	braking=false

func advance(dt:float,meters:float,delta_yaw:float,phase:float,accel_scale:=1.)->void:
	# Start or brake on a change of load, with separate thresholds to
	# ignore the small speed corrections on a slope. Retain the last
	# running style while the trailing arm settles into its idle pose.
	var accel:=(meters-last_speed)/(dt*accel_scale)
	if accel>7. && not catching && launch>.68 && meters>.18:
		launch=.0
		launch_side=1. if cos(phase)>=.0 else -1.
		catching=true
	elif accel<2.:
		catching=false
	if accel< -8. && not braking && release>.74 && last_speed>.6:
		release=.0
		release_side=1. if cos(phase)>=.0 else -1.
		braking=true
	elif accel> -2.:
		braking=false
	if (not braking || meters>last_speed) && meters>.25:
		var style:=smoothstep(1.34,4.65,meters)
		run_blend=lerpf(run_blend,style,1.-exp(-dt*11.))
	launch=minf(1.,launch+dt*lerpf(2.41,2.96,run_blend))
	release=minf(1.,release+dt*lerpf(2.12,2.48,run_blend))
	# Stay in the middle of the corner take on a sustained bend.
	# Reversing steering first takes the weight off the outside arm.
	var spin:=clampf(delta_yaw/(dt*2.51),-1.,1.)*smoothstep(.28,2.2,meters)
	pressure=lerpf(pressure,spin,1.-exp(-12.*dt))
	if absf(pressure)<.012 || pressure*corner<.0:corner_time=.0
	elif absf(spin)>.12:corner_time=minf(.51,corner_time+dt*1.69)
	else:corner_time=minf(1.,corner_time+dt*2.09)
	corner=pressure
	last_speed=meters

static func add_sample(frame:PackedVector3Array,clip:int,time:float,fast:float,direction:float,weight:float)->void:
	if weight<.0001:return
	var a:=walk[clip]
	var b:=run[clip]
	var cursor:=clampf(time,.0,1.)*(a.size()/COUNT-1)
	var idx:=mini(floori(cursor),a.size()/COUNT-2)
	var t:=cursor-idx
	for bone in COUNT:
		var joint:=7-bone if direction<.0 && bone>=3 else bone
		var f:=idx*COUNT+joint
		var value:=a[f].lerp(a[f+COUNT],t).lerp(b[f].lerp(b[f+COUNT],t),fast)
		value*=weight
		if bone<3:
			value*=Vector3(1.,direction,direction)
			if bone==0:frame[Pose.HIPS]+=value*.83
			if bone==1:
				frame[Pose.CHEST]+=value
				frame[Pose.HEAD]+=value
			if bone==2:frame[Pose.HEAD]+=value
		else:
			var arm:=Pose.ARM+(bone-3)*Pose.SIDE
			frame[arm]+=value*Vector3(.69,.83,.71*direction)

func apply(frame:PackedVector3Array)->void:
	if launch<1.:add_sample(frame,DRIVE,launch,run_blend,launch_side,.71)
	if release<1.:add_sample(frame,BRAKE,release,run_blend,release_side,.76)
	if absf(corner)>.01:
		add_sample(frame,CORNER,corner_time,run_blend,signf(corner),absf(corner)*.91)
