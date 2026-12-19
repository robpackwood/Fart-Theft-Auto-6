extends Node3D

# The bank contains six takes per material in this order. The first three
# are lighter contacts. Voices are mono until the camera pans the actual
# contact position. A skid, a broken window and the chassis can all overlap.
const BANK := preload("res://assets/street-impacts.wav")
const CRASH_BANK:=preload("res://assets/heavy-traffic.wav")
const CUTS:=preload("res://scripts/traffic_cuts.gd").CUTS
var clips:Dictionary[StringName,AudioStreamWAV]={}
var last_fold:=-1
var last_wall:=-1
var last_shower:=0

const CELL_BYTES := 52920 * 2
const TAKES := 6
const POLYPHONY := 16
const MATERIALS := [&"vehicle",&"glass",&"metal",&"wood",&"fabric",&"plastic",
	&"masonry",&"scrape",&"roll",&"skid",&"foliage"]
# Material trim in dB and the changeover from a tap to a destructive sound.
const TRIM := [0.0,-4.1,-2.4,-2.0,-4.6,-2.9,0.0,-5.5,-1.0,-6.5,-6.0]
const HEAVY := [10.0,9.0,7.0,5.6,4.0,5.0,9.0,8.0,5.0,9.0,5.0]

var sounds: Array[AudioStreamWAV] = []
var voices: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()
var _last_take := {}
var _last_time := {}
var _last_place := {}
var _last_speed := {}
var _cursor := 0

func _ready() -> void:
	var pcm := BANK.data
	assert(BANK.mix_rate == 44100 and not BANK.stereo and BANK.format == AudioStreamWAV.FORMAT_16_BITS)
	assert(pcm.size() == MATERIALS.size()*TAKES*CELL_BYTES)
	for i in MATERIALS.size()*TAKES:
		var sample := AudioStreamWAV.new()
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate = BANK.mix_rate
		sample.data = pcm.slice(i*CELL_BYTES,(i+1)*CELL_BYTES)
		sounds.append(sample)
	var heavy:=CRASH_BANK.data
	assert(CRASH_BANK.mix_rate==44100 and not CRASH_BANK.stereo and CRASH_BANK.format==AudioStreamWAV.FORMAT_16_BITS)
	for key:StringName in CUTS:
		var cut:Vector2i=CUTS[key]
		var take:=AudioStreamWAV.new()
		take.mix_rate=44100
		take.format=AudioStreamWAV.FORMAT_16_BITS
		take.data=heavy.slice(cut.x*2,(cut.x+absi(cut.y))*2)
		if cut.y<0:
			take.loop_mode=AudioStreamWAV.LOOP_FORWARD
			take.loop_end=-cut.y
		clips[key]=take
	for i in POLYPHONY:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 8.0
		voice.max_db = -3.5
		voice.max_distance = 65.0
		voice.attenuation_filter_cutoff_hz = 5800.0
		voice.attenuation_filter_db = -14.0
		add_child(voice)
		voices.append(voice)

func cue(key:StringName,point:Vector3,gain:float,pitch:=1.) -> void:
	if voices.is_empty() or not point.is_finite():return
	var voice:=voices[_cursor]
	_cursor=(_cursor+1)%POLYPHONY
	voice.global_position=point
	voice.stream=clips[key]
	voice.volume_db=gain
	voice.pitch_scale=pitch
	voice.play()

func _play(index: int, point: Vector3, speed: float, gain: float) -> void:
	var base := index*TAKES + (3 if speed >= HEAVY[index] else 0)
	var take := base+_rng.randi_range(0,2)
	if take == _last_take.get(base,-1):
		take = base+(take-base+_rng.randi_range(1,2))%3
	_last_take[base] = take
	var voice := voices[_cursor]
	_cursor = (_cursor+1)%POLYPHONY
	voice.global_position = point
	voice.stream = sounds[take]
	# Harder strikes excite lower, heavier modes.
	var load_factor := smoothstep(1.5,24.0,speed)
	voice.pitch_scale = lerpf(1.095,0.91,load_factor)*_rng.randf_range(0.946,1.058)
	voice.volume_db = gain + float(TRIM[index]) + _rng.randf_range(-0.65,0.3)
	voice.play()

func crash(material: StringName, point: Vector3, speed: float) -> void:
	if not is_finite(speed) or speed < 0.55 or not point.is_finite() or voices.is_empty():
		return
	var index := MATERIALS.find(material)
	if index == -1:
		index = MATERIALS.find(&"masonry")
		material = &"masonry"
	var time := Time.get_ticks_msec()
	var interval := 57
	if material == &"scrape":
		interval = 270 if speed >= 8.0 else 172
	elif material == &"skid":
		interval = 390 if speed >= 9.0 else 248
	# Coalesce a series of substep reports from the same sustained contact.
	# Never suppress a heavier hit following a glancing one.
	if time-int(_last_time.get(index,-1000)) < interval:
		var radius := 10.0 if interval > 100 else 1.45
		if point.distance_squared_to(_last_place[index]) < radius*radius and speed < float(_last_speed[index])*1.6:
			return
	_last_time[index] = time
	_last_place[index] = point
	_last_speed[index] = speed
	var gain := lerpf(-25.0,-5.8,sqrt(smoothstep(0.0,23.0,speed)))
	# Retain the original short transients on light bumps. At road speed
	# a longer material-specific tail carries the weight of the impact.
	if material==&"roll" and speed>=8.:
		cue(&"landing",point,gain-2.2,_rng.randf_range(.85,1.07))
		return
	if speed<11. or material not in [&"vehicle",&"masonry"]:
		_play(index,point,speed,gain)
		return
	var load_factor:=smoothstep(11.,28.,speed)
	var pitch:=lerpf(1.16,.88,load_factor)*_rng.randf_range(.96,1.04)
	if material==&"vehicle":
		last_fold=posmod(last_fold+_rng.randi_range(1,2),3)
		cue([&"fold0",&"fold1",&"fold2"][last_fold],point,gain-.9,pitch)
	else:
		last_wall=1 if last_wall==0 else 0
		cue(&"wall0" if last_wall==0 else &"wall1",point,gain-1.6,pitch)
	if speed>=15.:
		last_shower=1-last_shower
		cue(&"shower0" if last_shower==0 else &"shower1",point+Vector3.UP*.49,gain-7.+load_factor*3.4,_rng.randf_range(.84,1.12))
