extends Node

# Diegetic sounds are synthesized once, including a two-speed door motor
# and the narrow harmonic whine of the variable-frequency drive.
enum { CALL, OPEN, CLOSE, UP, DOWN, MOTOR, COUNT }
const RATE:=24000
var voices:Array[AudioStreamPlayer]=[]
var motor:AudioStreamPlayer

func _ready()->void:
	for i in COUNT:
		var channel:=AudioStreamPlayer.new()
		channel.volume_db=[-19.,-14.,-14.,-13.,-13.,-17.][i]
		channel.stream=_make(i)
		voices.append(channel)
		add_child(channel)
	motor=voices[MOTOR]

func trigger(id:int)->void:
	voices[id].play()

func speed(v:float)->void:
	if v<=.001:
		motor.stop()
		return
	motor.volume_db=-18.+linear_to_db(v)
	motor.pitch_scale=.63+.37*v
	if not motor.playing:motor.play()

func _make(id:int)->AudioStreamWAV:
	var stream:=AudioStreamWAV.new()
	var pcm:=PackedByteArray()
	stream.mix_rate=RATE
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var length:float=[.15,.73,.73,1.93,1.93,1.][id]
	var samples:=roundi(length*RATE)
	pcm.resize(samples*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=43732+id
	var low:=.0
	var phase:=.0
	for i in samples:
		var t:=float(i)/RATE
		var edge:=smoothstep(.0,.008,t)*(1.-smoothstep(length-.04,length,t))
		var y:=.0
		match id:
			CALL:
				y=(sin(t*TAU*1318.5)*.43+sin(t*TAU*2637.)*.13)*exp(-t*23.)
			OPEN,CLOSE:
				low=lerpf(low,rng.randf_range(-1.,1.),.158)
				var drive:=smoothstep(.0,.16,t)*(1.-smoothstep(.48,.68,t))
				phase+=TAU*(82.+drive*(51. if id==OPEN else 36.))/RATE
				y=drive*(.54*low+.147*sin(phase)+.068*sin(phase*2.97))
				var impact:=t-.621
				if impact>0.:y+=exp(-impact*31.)*(.43*sin(impact*TAU*73.)+.71*low)
				y+=smoothstep(.0,.017,t)*exp(-t*44.)*.47*sin(t*TAU*156.)
			UP,DOWN:
				for j in 2:
					var tick:=t-.29*j
					if tick<=0.:continue
					var pitch:=659.25 if (j==0)==(id==UP) else 987.77
					var a:=tick*TAU*pitch
					y+=smoothstep(.0,.008,tick)*exp(-tick*3.6)*(.47*sin(a)+.181*sin(a*2.01)+.07*sin(a*3.997))
			MOTOR:
				var a:=t*TAU
				y=.217*sin(a*58.)+.138*sin(a*116.)+.052*sin(a*233.+.74*sin(a*6.))+.031*sin(a*465.+.97*sin(a*3.))
		pcm.encode_s16(i*2,roundi(clampf(y*(1. if id==MOTOR else edge),-1.,1.)*32767.))
	stream.data=pcm
	if id==MOTOR:
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=samples
	return stream
