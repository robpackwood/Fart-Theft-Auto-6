extends Node

# One shared bank for the two outdoor events. Loops follow the moving
# objects. One-shot sounds finish independently of each actor's lifetime.
const CUTS:=preload("res://scripts/event_cuts.gd").CUTS
const BANK:=preload("res://assets/outtakes.wav")
const MIX:=5
var clips:Dictionary[StringName,AudioStreamWAV]={}
var beds:Dictionary[StringName,AudioStreamPlayer3D]={}
var cues:Array[AudioStreamPlayer3D]=[]
var slot:=0
var audible:=false
var muted:=false
var blend:=1.

func _speaker()->AudioStreamPlayer3D:
	var voice:=AudioStreamPlayer3D.new()
	voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.panning_strength=1.51
	voice.max_db=-6.
	voice.volume_db=-80.
	add_child(voice)
	return voice

func _ready()->void:
	name="StreetEvents"
	assert(BANK.mix_rate==44100 and not BANK.stereo and BANK.format==AudioStreamWAV.FORMAT_16_BITS)
	var data:=BANK.data
	for key:StringName in CUTS:
		var span:Vector2i=CUTS[key]
		var clip:=AudioStreamWAV.new()
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=44100
		clip.data=data.slice(span.x*2,(span.x+absi(span.y))*2)
		if span.y<0:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=-span.y
			var voice:=_speaker()
			voice.stream=clip
			beds[key]=voice
		clips[key]=clip
	for i in MIX:cues.append(_speaker())

func pause(state:bool)->void:
	if not state and not muted:return
	muted=state
	# 3D sources can still be waiting for their first physics tick.
	# Recheck during pause in case the mixer accepted play() after it began.
	for p in cues:
		if p.stream_paused!=state and (not state or p.playing):p.stream_paused=state
	for p in beds.values():
		if p.stream_paused!=state and (not state or p.playing):p.stream_paused=state

func silence()->void:
	for p in cues:p.stop()
	for p in beds.values():p.stop()
	audible=false
	pause(false)

func cue(id:StringName,pos:Vector3,db:float,rate:=1.)->void:
	var p:=cues[slot]
	slot=(slot+1)%MIX
	audible=true
	p.stream=clips[id]
	p.global_position=pos
	p.volume_db=db
	p.pitch_scale=rate
	p.play()
	p.stream_paused=muted

func _blend(id:StringName,at:Vector3,level:float,rate:float,weight:float)->void:
	var p:=beds[id]
	if not p.playing and level<.0003:return
	p.global_position=at
	if not p.playing:
		p.volume_db=-80.
		p.play()
	p.volume_linear=lerpf(p.volume_linear,level*blend,weight)
	p.pitch_scale=rate
	if p.volume_linear<.0003 and level<.0003:p.stop()
	else:audible=true

func mix(g:Node3D,dt:float)->void:
	var fair:Node3D=g.midway
	var studio:Node3D=g.backlot
	var pos:Vector3=g.player.position
	var d:float=pos.distance_squared_to(fair.SITE)
	var movie:RefCounted=studio.job
	if not audible and d>52.*52. and not movie.active:return
	var strength:=1.-smoothstep(11.,47.,sqrt(d))
	var tone:float=(.46 if g.current_car and not g.windows_open else 1.)*g.sound.street.trim
	blend=tone
	audible=false
	var w:=1.-exp(-dt*6.18)
	var crowd:float=strength*(.196 if fair.fight.active and fair.fight.stage>0 else .119)
	_blend(&"murmur",fair.SITE+Vector3.UP*1.6,crowd,1.,w)
	var wheel:float=1.-smoothstep(6.742,34.,pos.distance_to(fair.DESK))
	_blend(&"bearings",fair.AXIS,wheel*.086,.939,w)
	var level:=.0
	var pace:=1.
	if movie.active and movie.stage==1:
		var gap:float=pos.distance_to(studio.dolly.global_position)
		pace=.652+.5*absf(sin(movie.age*movie.dolly_rate()))
		level=(.26-.183*smoothstep(.0,9.,gap))*pace
	_blend(&"dolly",studio.dolly.global_position,level,pace,w)
	var slot_at:Vector3=studio.SITE+Vector3(.0,1.,movie.coin_z)
	var rolling:float=.281*(1.-smoothstep(1.6,13.,slot_at.distance_to(pos))) if movie.active and movie.disc.visible else .0
	_blend(&"coin",slot_at,rolling,1.073,w)
