extends RefCounted

const Street := preload("res://scripts/street_audio.gd")
const Dynamics := preload("res://scripts/driving_dynamics.gd")
const River := preload("res://scripts/river.gd")
const RATIOS := [3.67,2.24,1.56,1.13]
const UPSHIFT := [0.35,0.58,0.82]
const IDLE := 960.0
const REFERENCE := 3360.0

var audio: Street
var loops: Dictionary[StringName,AudioStreamPlayer] = {}
var vehicle: Node3D
var gear := 1
var rpm := IDLE
var load_factor := 0.0
var _wagon := false
var _shift := 0.0
var _start := 0.0
var _brake := false
var _windows := false
var _boost := false
var _pedal := 0.0
var _brake_armed := false
var _wiper := 0.0
var _deck := Vector2i.ZERO
var _last := Vector3.ZERO

func setup(street: Street) -> void:
	audio = street
	for key: StringName in [&"idle",&"block",&"intake",&"road",&"gravel",&"scrub",&"reverse",&"air"]:
		loops[key] = audio.speaker()

func mix_for(game: Node3D, dt: float) -> void:
	if game.current_car != vehicle:
		for voice in loops.values():
			voice.stop()
		if vehicle:
			audio.cue(&"door",-11.0,0.91 if _wagon else 1.0)
		vehicle = game.current_car
		if vehicle:
			_wagon = vehicle.has_meta("wagon")
			_deck = _axles()
			_last = vehicle.position
			_windows = game.windows_open
			_wiper = game.wiper_cycle
			_brake = false
			_brake_armed = false
			_boost = false
			_start = 0.4
			_pedal = 0.0
			_shift = 0.0
			load_factor = 0.0
			rpm = IDLE
			gear = 1
			audio.cue(&"start",-11.0,0.93 if _wagon else 1.0)
	if not vehicle:
		return
	var drive: Dynamics = game.vehicle_effects.dynamics if game.vehicle_effects.active_car == vehicle else null
	if game.windows_open != _windows:
		_windows = game.windows_open
		audio.cue(&"glass",-18.0,1.14 if _windows else 0.89)
		if _windows and game.cabin>12.0:
			audio.cue(&"vent",-22.0)
	if _wagon and game.city.wet:
		if game.wiper_cycle<_wiper or (_wiper==0.0 and game.wiper_cycle>0.0):
			audio.cue(&"wiper",-26.0)
		elif _wiper<0.775 and game.wiper_cycle>=0.775:
			audio.cue(&"wiper",-26.0,0.94)
	_wiper = game.wiper_cycle
	var speed := float(vehicle.get_meta("speed",0.0))
	_run(speed,dt,drive)
	var deck := _axles()
	if absf(speed)>1.5 and _last.distance_squared_to(vehicle.position)<49.0:
		if deck.x!=_deck.x:
			audio.cue(&"joint",-16.0,1.04)
		if deck.y!=_deck.y:
			audio.cue(&"joint",-18.0,0.94)
	_deck = deck
	_last = vehicle.position

func _run(speed: float, dt: float, drive: Dynamics) -> void:
	var pace := absf(speed)
	var pedal := 0.0
	var boost := false
	var locked := false
	var loose := 0.0
	var slip := 0.0
	if drive:
		locked = drive.handbrake
		loose = drive.loose_surface
		slip = drive.tire_slip
		boost = drive.boost>0.0 and speed>0.5 and not locked
		if not locked and drive.gear_delay<=0.0:
			pedal = drive.brake if speed<0.0 else drive.throttle
	if locked and not _brake:
		audio.cue(&"ratchet",-18.5)
	if pace>6.0:
		_brake_armed = true
	elif pace<1.7 and _brake_armed:
		_brake_armed = false
		if locked or (drive and drive.brake>0.15):
			audio.cue(&"brake",-20.0)
	if boost and not _boost:
		audio.cue(&"boost",-16.5)
	if pedal<0.15 and _pedal>0.66 and rpm>3200.0:
		audio.cue(&"overrun",-20.0,clampf(rpm/4200.0,0.88,1.15))
	_brake = locked
	_pedal = pedal
	_boost = boost
	_shift = maxf(0.0,_shift-dt)
	_start = maxf(0.0,_start-dt)
	var top:=float(vehicle.get_meta("handling").top)
	var series:int=vehicle.get_meta("series",0)
	var tone:float=[1.,1.29,1.49,.78,.85,1.08,.835,1.1,1.22,.795][series]
	if series in [3,4]:tone*=1.+.025*sin(Time.get_ticks_msec()*.043)+.013*sin(Time.get_ticks_msec()*.122)
	var previous := gear
	# Different up/down thresholds stop the transmission hunting on hills.
	if speed < -0.2:
		gear = -1
	elif speed>=0.0:
		gear = maxi(1,gear)
		while gear<4 and pace>top*UPSHIFT[gear-1]:
			gear += 1
		while gear>1 and pace<top*UPSHIFT[gear-2]*0.72:
			gear -= 1
	if gear!=previous:
		_shift = 0.125
		audio.cue(&"shift",-18.0 if gear>previous else -21.0,0.95+gear*0.05)
	var weight := 1.0-exp(-dt*15.0)
	var engage := 1.0-smoothstep(0.0,0.125,_shift)
	load_factor = lerpf(load_factor,maxf(pedal,float(boost))*engage,weight)
	var ratio := 3.08 if gear<0 else float(RATIOS[gear-1])
	var wheel_rpm := pace*60.0/(2.13 if _wagon else 2.06)
	var shaft := wheel_rpm*ratio*(4.78 if _wagon else 4.55)*(25./top if series else 1.)
	var clutch := IDLE+load_factor*(1100.0 if _wagon else 1420.0)
	var target := clampf(maxf(clutch,shaft)+slip*pedal*490.0,IDLE,5900.0)
	rpm = lerpf(rpm,target,1.0-exp(-dt*(18.0 if _shift>0.0 else 10.0)))
	var rev := smoothstep(1220.0,2110.0,rpm)
	var light := 1.0-smoothstep(0.0,0.27,_start)
	var block := (0.115+load_factor*0.059)*light
	var intake := (0.032+load_factor*0.091)*light
	audio.blend(loops.idle,&"wagon_idle" if _wagon else &"sedan_idle",block*sqrt(1.0-rev),minf(2.2,rpm/IDLE*tone),weight)
	audio.blend(loops.block,&"wagon_block" if _wagon else &"sedan_block",block*sqrt(rev),rpm/REFERENCE*tone,weight)
	audio.blend(loops.intake,&"wagon_intake" if _wagon else &"sedan_intake",intake*rev,rpm/REFERENCE*tone,weight)
	var rolling := sqrt(smoothstep(0.5,24.0,pace))
	var speed_pitch := 0.65+rolling*0.64
	var cabin := 1.0 if _windows else 0.72
	var dirt := smoothstep(0.0,0.9,loose)
	var scrub := smoothstep(0.12,0.85,slip)*(1.0-dirt*0.86)
	audio.blend(loops.road,&"road",0.113*rolling*(1.0-dirt)*cabin,speed_pitch,weight)
	audio.blend(loops.gravel,&"gravel",0.18*rolling*dirt*cabin,speed_pitch,weight)
	audio.blend(loops.scrub,&"scrub",0.18*scrub*cabin,0.75+rolling*0.38+slip*0.09,weight)
	audio.blend(loops.reverse,&"reverse",0.068*smoothstep(1.0,8.0,-speed),0.48+pace*0.075,weight)
	audio.blend(loops.air,&"air",(0.116 if _windows else 0.042)*rolling*rolling,speed_pitch,weight)

# Sound each axle at the bridge seam, including when braking or reversing.
func _axles() -> Vector2i:
	var center := Vector2(vehicle.position.x,vehicle.position.z)
	var rear := Vector2(vehicle.basis.z.x,vehicle.basis.z.z)*(1.29 if _wagon else 1.35)
	return Vector2i(int(River.on_bridge(center-rear)),int(River.on_bridge(center+rear)))
