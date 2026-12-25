extends Node3D

# One gas tank feeds both the character and the engine. The initial toot
# buys the first pulse, then a held button opens the valve continuously.
const TAP:=.72
const FLOW:=17.5
const RESERVE:=24.
var primary_trail:Node3D
var car:Node3D
var tap:=0.
var power:=0.
var timer:=0.
var coasting:=0.
var holding:=false
var efficiency:=1.
var pressure:=1.
var surge:=AudioStreamPlayer.new()
var trail:=preload("res://scripts/boost_trail.gd").new()

func _ready()->void:
	name="Afterburner"
	add_child(trail)
	add_child(surge)
	surge.stream=_jet()
	surge.volume_db=-19.

func arm(g:Node3D)->void:
	if not g.current_car or g.immersion.active:return
	if g.wedding.active and g.mission==4:return
	if g.wedding.active and not g.wedding.tour_active and g.mission==6 and g.wedding.tiers<3:return
	car=g.current_car
	tap=TAP+(.25 if g.wallet.has_kit("tickets") else .0)
	coasting=0.
	holding=true
	if float(car.get_meta("speed",0.))>1.:
		g.camera_shake=maxf(.063,g.camera_shake)

func cut()->void:
	car=null
	holding=false
	tap=0.
	power=0.
	timer=0.
	trail.hide()
	if primary_trail:primary_trail.hide()
	surge.stop()

func update(g:Node3D,drive:RefCounted,dt:float)->float:
	if car and car!=g.current_car:cut()
	var held:bool=g.pressed(KEY_F,JOY_BUTTON_RIGHT_SHOULDER)
	holding=holding and held
	if not car:
		coasting+=dt
		if not held and not g.wedding.active and coasting>3. and g.gas<RESERVE:
			g.gas=minf(RESERVE,g.gas+2.8*dt)
		return 0.
	var speed:=float(car.get_meta("speed",0.))
	if drive.handbrake or drive.brake>.12 or speed<-.15:
		cut()
		return 0.
	if speed<=.5 and drive.throttle<.15:
		# A stationary press is still a cabin fart. No uncommanded launch.
		tap=maxf(0.,tap-dt)
		if tap<=0.:cut()
		return 0.
	var paid:=minf(dt,tap)
	tap-=paid
	var cost:=FLOW/efficiency
	var extension:=minf(dt-paid,g.gas/cost) if holding else 0.
	g.gas=maxf(0.,g.gas-cost*extension)
	if paid+extension<=.00001:
		cut()
		return 0.
	timer+=dt
	var sustain:bool=holding and g.gas>.0
	var tail:=1. if sustain else .28+.72*smoothstep(.0,.35,tap)
	power=(.66+.34*smoothstep(.0,.1,timer))*tail*(paid+extension)/dt
	if not surge.playing:surge.play()
	surge.pitch_scale=.81+.24*power+minf(.22,speed*.004)
	surge.volume_db=linear_to_db(maxf(.001,power))-12.5
	return power*pressure

func pose(g:Node3D)->void:
	if car and car!=g.current_car:cut()
	if not car or power<=0.:return
	# The campaign car already has an exhaust attached to its suspension.
	if car==g.wedding.wedding_car:
		primary_trail=g.wedding.exhaust
		g.wedding.exhaust.drive(power)
		trail.hide()
	else:
		var mouth:Vector3=car.get_meta("tailpipe",Vector3(.577,.215,2.348*float(car.get_meta("length_ratio",1.))))
		var at:=Vector3(0,mouth.y-.215,mouth.z-2.348)
		trail.global_transform=car.global_transform.translated_local(at).scaled_local(Vector3(mouth.x/.577,1.,1.))
		trail.drive(power)

# A phase-continuous compressor whine under a filtered jet. Flutter runs
# down into the same pitch as the exhaust raspberry at the loop boundary.
static func _jet()->AudioStreamWAV:
	const HZ:=24000
	var samples:=PackedByteArray()
	samples.resize(HZ*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=939
	var low:=0.
	var band:=0.
	for i in HZ:
		var t:=TAU*i/HZ
		var hiss:=rng.randf_range(-1.,1.)
		low+=.056*(hiss-low)
		band+=.41*(hiss-band)
		var phase:=t*71.+.44*sin(t*14.)
		var putter:=.55+.45*sin(phase)
		var air:=(band-low)*.51+low*1.23
		var tone:=.17*sin(phase)+.056*sin(phase*2.)+.064*sin(t*923.+6.8*sin(t*3.))
		var mixed:=tone+air*(.71+.29*putter)
		samples.encode_s16(i*2,int(28000.*tanh(mixed*1.5)))
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=HZ
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=HZ
	clip.data=samples
	return clip
