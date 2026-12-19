extends Node3D

# One set of voices per line. Pan along a finite train, so a player
# walking from the first car to the third never outruns the motor.
const Line:=preload("res://scripts/metro_line.gd")
const BANK:=preload("res://assets/skyrail.wav")
const CUTS:=preload("res://scripts/metro_cuts.gd").CUTS
static var clips:Dictionary[StringName,AudioStreamWAV]={}
var line:Line
var g:Node3D
var muted:=false
var voices:Dictionary[StringName,AudioStreamPlayer3D]={}
var was_moving:=false
var last_left:=0.
var ringing:=false
var ready_bell:=false
var filter_strength:=.0

func setup(host:Node3D,route:Line)->void:
	g=host
	line=route
	name="RailSounds"+str(route.id)
	if not clips.size():
		var pcm:=BANK.data
		assert(BANK.mix_rate==44100 and not BANK.stereo and BANK.format==AudioStreamWAV.FORMAT_16_BITS)
		for key:StringName in CUTS:
			var span:Vector2i=CUTS[key]
			var clip:=AudioStreamWAV.new()
			clip.mix_rate=44100
			clip.format=AudioStreamWAV.FORMAT_16_BITS
			clip.data=pcm.slice(span.x*2,(span.x+absi(span.y))*2)
			if span.y<0:
				clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
				clip.loop_end=-span.y
			clips[key]=clip
	for key:StringName in clips:
		var voice:=AudioStreamPlayer3D.new()
		voice.name=key
		voice.stream=clips[key]
		voice.unit_size=9.463
		voice.max_distance=68.31
		voice.max_db=-9.
		voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.attenuation_filter_cutoff_hz=5160.
		voice.attenuation_filter_db=-9.5
		add_child(voice)
		voices[key]=voice

func pause(value:bool)->void:
	if not value and not muted:return
	muted=value
	for voice:AudioStreamPlayer3D in voices.values():
		if voice.stream_paused!=value and (not value or voice.playing):voice.stream_paused=value

func cue(key:StringName,gain:float,rate:=1.)->void:
	var clip:=voices[key]
	clip.volume_db=gain
	clip.pitch_scale=rate
	clip.play()

func _roll(key:StringName,strength:float,gain:float,pitch:float)->void:
	var voice:=voices[key]
	if strength<.019:
		if voice.playing:voice.stop()
		return
	voice.pitch_scale=pitch
	voice.volume_db=gain+linear_to_db(strength)
	if not voice.playing:voice.play()

func mix(rider:Node,dt:float)->void:
	pause(false)
	var eye:Vector3=g.camera.global_position
	var here:=line.car.to_local(eye)
	var riding:bool=rider.active and rider.line==line
	var inside:bool=riding and rider.aboard
	var at:=Vector3(0,1.097,clampf(here.z,-14.9,14.9))
	if inside:at=here+Vector3.DOWN*.672
	global_position=line.car.to_global(at)
	var dist:=global_position.distance_to(eye)
	var presence:=1.-smoothstep(4.9,55.94,dist)
	if not riding:presence*=.67 if not g.current_car or g.windows_open else .203
	var speed:=line.speed/Line.CRUISE
	var wheels:=presence*smoothstep(.0,.262,speed)
	var tone:float=.93 if line.id==0 else 1.047
	_roll(&"traction",wheels,-26.1 if inside else -22.7,(.608+speed*.707)*tone)
	_roll(&"sleepers",wheels,-21.5 if inside else -20.4,.35+speed*.717)
	var fade:=linear_to_db(maxf(.0001,presence))
	var left:=line.time_left()
	if line.running:
		if left<3.167 and last_left>=3.167 and presence>.054:
			cue(&"braking",(-24.6 if inside else -20.9)+fade,tone)
		ringing=false
		ready_bell=false
	else:
		if was_moving and presence>.054:cue(&"open",-18.1+fade,tone)
		if left<1.982 and not ringing:
			ringing=true
			if presence>.054:cue(&"bell",-23.1+fade,tone)
		if left<1.04 and not ready_bell:
			ready_bell=true
			if presence>.054:cue(&"close",-17.1+fade,tone)
	var blowing:bool=inside and rider.job.active and rider.job.victory<=.0 and rider.job.ready() and not rider.job.on_beat()
	filter_strength=move_toward(filter_strength,float(blowing),dt*14.)
	_roll(&"filter",filter_strength,-21.4,1.13)
	last_left=left
	was_moving=line.running
