extends Node

# The player, passing cars and the city share these mono recordings. Only
# the nearest vehicles get mixers. Parked cars allocate no audio nodes.
const BANK := preload("res://assets/motors.wav")
const CUTS := preload("res://scripts/motor_cuts.gd").CUTS
const River := preload("res://scripts/river.gd")
const Park := preload("res://scripts/riverside_park.gd")
const Relief := preload("res://scripts/relief.gd")
const MAX_TRAFFIC := 4
const RANGE := 38.0

class Passer:
	var car: Node3D
	var speaker: AudioStreamPlayer3D
	var distance := 0.0
	var closing := 0.0
	var blocked := 0.0
	var passed := false
	var braking := false

var clips: Dictionary[StringName,AudioStreamWAV] = {}
var local: Array[AudioStreamPlayer] = []
var spatial: Array[AudioStreamPlayer3D] = []
var traffic: Array[Passer] = []
var beds: Dictionary[StringName,AudioStreamPlayer] = {}
var cursor := 0
var world_cursor := 0
var trim := 1.0
var _random := RandomNumberGenerator.new()
var _scan := 0.0
var _horn_wait := 0.0
var _bird_wait := 1.4
var _suspended := false

func _ready() -> void:
	var pcm := BANK.data
	assert(BANK.mix_rate == 44100 and not BANK.stereo and BANK.format == AudioStreamWAV.FORMAT_16_BITS)
	for key: StringName in CUTS:
		var cut: Vector2i = CUTS[key]
		var clip := AudioStreamWAV.new()
		clip.mix_rate = BANK.mix_rate
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.data = pcm.slice(cut.x*2, (cut.x+absi(cut.y))*2)
		if cut.y > 0:
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = cut.y
		clips[key] = clip
	for i in 8:
		local.append(speaker())
	for i in 4:
		spatial.append(_world_speaker())
	for i in MAX_TRAFFIC:
		var passer := Passer.new()
		passer.speaker = _world_speaker()
		traffic.append(passer)
	for key: StringName in [&"town",&"branches",&"night",&"river",&"surf",&"air"]:
		beds[key] = speaker()

func speaker() -> AudioStreamPlayer:
	var voice := AudioStreamPlayer.new()
	voice.volume_db = -80.0
	add_child(voice)
	return voice

func _world_speaker() -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	# The orbiting camera pans sources. Distance and Doppler below use
	# the player, so zooming the camera never revs a passing car.
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	voice.panning_strength = 1.65
	voice.volume_db = -80.0
	add_child(voice)
	return voice

func suspend() -> void:
	if _suspended:
		return
	_suspended = true
	for voice in get_children():
		voice.stop()
	for passer in traffic:
		passer.car = null
	_scan = 0.0

func cue(key: StringName, db: float, pitch := 1.0) -> void:
	var voice := local[cursor]
	cursor = (cursor+1)%local.size()
	voice.stream = clips[key]
	voice.pitch_scale = pitch
	voice.volume_db = db
	voice.play()

func _at(key: StringName, point: Vector3, db: float, pitch: float) -> void:
	var voice := spatial[world_cursor]
	world_cursor = (world_cursor+1)%spatial.size()
	voice.stream = clips[key]
	voice.global_position = point
	voice.volume_linear = db_to_linear(db)*trim
	voice.pitch_scale = pitch
	voice.play()

# Amplitude interpolation keeps new loops audible in the first few frames.
func blend(voice: AudioStreamPlayer, key: StringName, level: float, pitch: float, weight: float) -> void:
	var target := level*trim
	if not voice.playing and target < 0.0005:
		return
	if not voice.playing or voice.stream != clips[key]:
		voice.stream = clips[key]
		voice.volume_db = -80.0
		voice.play()
	voice.pitch_scale = pitch
	var gain := lerpf(voice.volume_linear,target,weight)
	if gain < 0.0005 and target < 0.0005:
		voice.stop()
	else:
		voice.volume_linear = gain

func mix_for(game: Node3D, dt: float) -> void:
	_suspended = false
	var driving: bool = game.current_car != null
	var at: Vector3 = game.current_car.position if driving else game.player.position
	var cabin := 0.46 if driving and not game.windows_open else 1.0
	_horn_wait = maxf(0.0,_horn_wait-dt)
	_scan -= dt
	if _scan <= 0.0:
		_scan = 0.16
		_assign(game,at)
	for passer in traffic:
		if passer.car:
			_pass(passer,at,cabin,dt,passer.car.has_meta("patrol"))
	_landscape(game,Vector2(at.x,at.z),cabin,dt)

func _assign(game: Node3D, at: Vector3) -> void:
	var nearby: Array[Node3D] = []
	for car: Node3D in game.traffic:
		if car.visible and car.position.distance_squared_to(at) < RANGE*RANGE and not game.rollovers.is_active(car):
			nearby.append(car)
	for unit in game.pursuit.team:
		var cruiser:Node3D=unit.car
		if cruiser.visible and cruiser.position.distance_squared_to(at)<RANGE*RANGE and not game.rollovers.is_active(cruiser):
			nearby.append(cruiser)
	if nearby.size() > MAX_TRAFFIC:
		nearby.sort_custom(func(a: Node3D,b: Node3D) -> bool:
			return a.position.distance_squared_to(at)<b.position.distance_squared_to(at))
		nearby.resize(MAX_TRAFFIC)
	# Retain each source's phase across changes in distance ordering.
	for passer in traffic:
		if passer.car in nearby:
			nearby.erase(passer.car)
		elif passer.car:
			passer.speaker.stop()
			passer.car = null
	for passer in traffic:
		if nearby.is_empty():
			break
		if passer.car:
			continue
		passer.car = nearby.pop_back()
		passer.distance = at.distance_to(passer.car.position)
		passer.closing = 0.0
		passer.passed = false
		passer.braking = false
		passer.blocked = 0.0
		passer.speaker.stream = clips[&"wagon_idle" if passer.car.has_meta("wagon") else &"sedan_idle"]
		passer.speaker.volume_db = -80.0
		passer.speaker.play(_random.randf_range(0,1.9))

func _pass(passer: Passer, at: Vector3, cabin: float, dt: float, patrol: bool) -> void:
	var car := passer.car
	var position := car.position + Vector3.UP*(Relief.ground(car.position)+0.63)
	var toward := at-car.position
	var distance := toward.length()
	var voice := passer.speaker
	voice.global_position = position
	var speed := clampf(float(car.get_meta("road_speed",0.0)),0.0,20.0)
	var radial := clampf((passer.distance-distance)/maxf(dt,0.001),-50.0,50.0)
	passer.distance = distance
	passer.closing = lerpf(passer.closing,radial,1.0-exp(-dt*17.0))
	var doppler := 343.0/(343.0-passer.closing)
	var pitch := 0.92+speed*0.098+float(car.get_index()%5)*0.026
	voice.pitch_scale = minf(2.5,pitch)*doppler
	var reach := (1.0-smoothstep(5.0,RANGE,distance))/(1.0+distance*distance*0.006)
	var gain := (0.071+minf(speed,9.0)*0.011)*trim*cabin*reach
	voice.volume_linear = maxf(0.0001,lerpf(voice.volume_linear,gain,1.0-exp(-dt*13.0)))
	if passer.closing>10.0 and distance<6.2 and not passer.passed:
		passer.passed = true
		_at(&"flyby",position,-19.0+linear_to_db(cabin),_random.randf_range(0.93,1.09))
	elif distance>12.0:
		passer.passed = false
	if speed>3.2:
		passer.braking = true
	elif speed<0.9 and passer.braking:
		passer.braking = false
		if distance<13.0:
			_at(&"brake",position,-22.0+linear_to_db(cabin*reach),_random.randf_range(0.88,1.11))
	# A stopped driver only complains when the player occupies their lane.
	if not patrol and speed<0.6 and distance<6.8 and toward.dot(-car.basis.z)>1.2 and absf(toward.dot(car.basis.x))<1.48:
		passer.blocked += dt
		if passer.blocked>1.25 and passer.blocked<2.0 and _horn_wait<=0.0:
			_at(&"honk" if car.has_meta("wagon") else &"horn",position,-18.5+linear_to_db(cabin),_random.randf_range(0.89,1.12))
			_horn_wait = 6.0
	else:
		passer.blocked = 0.0

func _landscape(game: Node3D, point: Vector2, cabin: float, dt: float) -> void:
	var city: Node3D = game.city
	var shore := 1.0-smoothstep(6.0,60.0,float(city.island.inland(point)))
	var bank := absf(point.x-River.center(point.y))-River.half_width(point.y)
	var river := 1.0-smoothstep(2.0,22.0,bank)
	var hill := smoothstep(5,29,Relief.altitude(point))
	var park := 1.0-smoothstep(15.0,36.0,point.distance_to(Park.GARDEN))
	park = maxf(park,0.42*(1.0-smoothstep(15.0,36.0,point.distance_to(Park.LOT))))
	park = maxf(park,1.0-smoothstep(7.0,22.0,point.distance_to(Vector2(city.QUIET_PARK_READER.x,city.QUIET_PARK_READER.z))))
	for tile: Vector2i in city.PLAZAS:
		var garden: Vector2 = (Vector2(tile)+Vector2.ONE*0.5)*city.BLOCK
		park = maxf(park,1.0-smoothstep(5.0,17.0,point.distance_to(garden)))
	var town := (1.0-smoothstep(100,290,point.length()))*(1.0-park*0.87)
	var night := 1.0 if city.night else 0.0
	var weight := 1.0-exp(-dt*4.0)
	blend(beds.town,&"town",0.037*town*cabin,1.0,weight)
	blend(beds.branches,&"branches",0.051*park*cabin,1.0,weight)
	blend(beds.night,&"night",0.043*night*maxf(hill,park)*cabin,1.0,weight)
	blend(beds.river,&"river",0.085*river*cabin,1.0,weight)
	blend(beds.surf,&"surf",0.117*shore*cabin,1.0,weight)
	blend(beds.air,&"air",0.066*hill*cabin,0.8,weight)
	_bird_wait = maxf(0.0,_bird_wait-dt)
	if _bird_wait==0.0 and not city.night and not city.wet and maxf(park,shore)>0.38:
		var bird := &"gull" if shore>park else (&"robin" if _random.randf()>0.5 else &"finch")
		var tree := point+Vector2.from_angle(_random.randf()*TAU)*9.0
		_at(bird,Vector3(tree.x,Relief.altitude(tree)+5.0,tree.y),-24.0+linear_to_db(cabin),_random.randf_range(0.86,1.13))
		_bird_wait = _random.randf_range(5.0,12.0)
