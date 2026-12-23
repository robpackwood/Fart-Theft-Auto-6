extends RefCounted

# Neutral FW, FR and ID from Ian Mason's 100STYLE (CC BY 4.0).
# Each frame is expressed about the mean stance, in player space
# (right, up, back). Arm channels hold swing, flexion, and abduction.
const DATA:=preload("res://assets/performers/neutral.tres")
const HIPS:=0
const CHEST:=1
const HEAD:=2
const TRAVEL:=3
const ARM:=4
const SHOULDER:=5
const ANKLE:=6
const SIDE:=3
const STRIDE:=10
static var walk:PackedVector3Array=DATA.get_meta("walk")
static var run:PackedVector3Array=DATA.get_meta("run")
static var idle:PackedVector3Array=DATA.get_meta("idle")

const CAST:=preload("res://assets/performers/cast.tres")
static var proud:PackedVector3Array=CAST.get_meta("proud")
static var rushed:PackedVector3Array=CAST.get_meta("rushed")
static var greet:PackedVector3Array=CAST.get_meta("greet")
static var passing:PackedVector3Array=CAST.get_meta("passing")
static var phone:PackedVector3Array=CAST.get_meta("phone")

# One-shot captures store shoulder-to-elbow and elbow-to-wrist directions,
# so the same performance can drive several arm lengths.
static func direction(track:PackedVector3Array,t:float,joint:int)->Vector3:
	var frame:=clampf(t,.0,1.)*(track.size()/2-1)
	var index:=floori(frame)*2+joint
	return track[index].slerp(track[mini(index+2,track.size()-2+joint)],frame-floorf(frame)).normalized()

static func sample(track:PackedVector3Array,phase:float)->PackedVector3Array:
	var cursor:=fposmod(phase,TAU)/TAU*(track.size()/STRIDE)
	var index:=floori(cursor)*STRIDE
	var next:=(index+STRIDE)%track.size()
	var blend:=cursor-floorf(cursor)
	var frame:=PackedVector3Array()
	frame.resize(STRIDE)
	for i in STRIDE:frame[i]=track[index+i].lerp(track[next+i],blend)
	return frame

static func gait(phase:float,jog:float,style:float)->PackedVector3Array:
	var frame:=sample(walk if jog<1. else run,phase)
	if jog>.0 && jog<1.:
		var faster:=sample(run,phase)
		for i in STRIDE:frame[i]=frame[i].lerp(faster[i],jog)
	if style>.0:
		var second:=sample(proud if jog<1. else rushed,phase)
		if jog>.0 and jog<1.:
			var drive:=sample(rushed,phase)
			for i in STRIDE:second[i]=second[i].lerp(drive[i],jog)
		# Preserve the authored shoe contacts. Limit high elbow excursions
		# so sprinting and changing direction can share the same arm rig.
		for i in STRIDE:
			var weight:=style*(.52 if i==ARM or i==ARM+SIDE else 1.)
			frame[i]=frame[i].lerp(second[i],weight)
	return frame

static func player(phase:float,clock:float,moving:float,jog:float,style:=.0)->PackedVector3Array:
	if moving<=0.:return sample(idle,clock*TAU*.1)
	var frame:=gait(phase,jog,style)
	if moving<1.:
		var rest:=sample(idle,clock*TAU*.1)
		for i in STRIDE:frame[i]=rest[i].lerp(frame[i],moving)
	return frame
