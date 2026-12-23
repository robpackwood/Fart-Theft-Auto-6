extends Node

const RATE := 22050
# Short live dispatches between episodes, tied to the action on screen.
const LIVE := [
	"KIT   We’re at the wedding. I asked for a sound check. The best man turned around.",
	"KIT   Whoever just objected, Grandma’s veil is on fire.",
	"KIT   Police clocked a fart at 94. The car was doing 30.",
	"KIT   Found the groom. He’s hitchhiking with both hands over his nose.",
	"KIT   That’s our jingle! Why’s the microphone on the chair?",
	"KIT   TV has lost the picture. I knew I’d picked the right medium.",
	"DOT   My cake’s on a car!\nKIT   How many tiers?\nDOT   Depends how hard he brakes.",
	"KIT   The bouquet went up ten minutes ago. We’re still here.",
	"KIT   One car marked JUST FARTED. Three clear lanes.",
	"KIT   Fartin’ Martin’s marrying them. Do you take this man as is, no warranty?",
]
const TOUR := [
	"KIT   Two contestants in line for Battle of the Buns. The line’s a block long.",
	"KIT   You passed the audition. We’re airing it out until Thursday.",
	"KIT   I smell a dark roast. Please let that be coffee.",
	"KIT   Give the blue car room. It backfires in park.",
	"KIT   Our finalist plays by ear. That’s the only part we can show on TV.",
	"KIT   Barry the Bean is signing autographs. Bring a lid."
]
const SHOP_ADS := {
	"SILENT BUT DELI": "SILENT BUT DELI   Today’s soup is split pea. Tomorrow’s special is an alibi.",
	"THE SPIN DOCTORS": "THE SPIN DOCTORS   Big date? Bring both pairs of pants.",
	"FREQUENT FLYERS": "FREQUENT FLYERS   Put your own mask on first. Especially in the lavatory.",
	"CLOUD NINE LAUNDRY": "CLOUD NINE   If your socks can stand up by themselves, point them our way.",
	"BEAN THERE": "BEAN THERE   Try our three kinds of chili. Mild, hot and get the keys.",
	"THE LAST STRAW": "THE LAST STRAW   Free refills. Please finish burping before you order.",
	"DRAFT DODGERS": "DRAFT DODGERS   We’ll install a second dog door at waist height.",
	"GAS CITY HOTEL": "GAS CITY HOTEL   The windows open. Yes, even on the first date.",
	"EXCHANGE TOWER": "EXCHANGE TOWER   Buy beans low. Sell gas high. Do neither in the elevator.",
	"METRO OFFICES": "METRO OFFICES   Our swivel chairs squeak on purpose.",
	"GRAND ARCADE": "GRAND ARCADE   Win a whoopee cushion. Lose a friend.",
	"SUSPICIOUS FREIGHT": "SUSPICIOUS FREIGHT   Some boxes say FRAGILE. Ours say OPEN OUTSIDE.",
	"DEPARTMENT OF AIR": "DEPT OF AIR   To report a fart, press one. If it’s yours, press your knees together.",
	"ODOR IN THE COURT": "ODOR IN THE COURT   Accused of cutting the cheese? Demand a trial by dairy.",
	"EXHAUSTED AUTO": "EXHAUSTED AUTO   We fixed your tailpipe. Your husband’s still making that noise."
}
const DISTRICT_REPORTS := {
	"Downtown": [
		"LIBRARY   We’ve replaced all the squeaky chairs. It’s you, Glen.",
		"CITY HALL   The mayor says the new bus runs on natural gas. The seats have funnels.",
		"CONSUMER DESK   Yesterday we ran a scratch-and-sniff supplement. Today we apologize.",
	],
	"Freight District": [
		"PORT AUTHORITY   The foghorn’s been out for weeks. Thank you, Roy.",
		"DOCKS   We found the missing shipment of gas. Somebody packed it in a wicker basket.",
		"WAREHOUSE 6   The bubble wrap factory is closed. We can still hear one last pop.",
	],
	"North Gas City": [
		"CLASSIFIEDS   One whoopee cushion, barely used. New baby does the same thing for free.",
		"LAUNDRY   Someone’s left their shorts in the dryer. They’re trying to get out.",
		"WEATHER   Gusts of sixty miles an hour. We’re tracking a single pair of boxers.",
	],
	"South Gas City": [
		"DUCK POND   A man farted on a bench. Six ducklings are following him home.",
		"LOST AND FOUND   Who left a jar on the 07? Roy opened it. Roy would like a word.",
		"PARKS   The fountain’s bubbling again. The pump’s in my garage.",
	],
}
var debut_pending:=false
var debut_note:=-1
var debut_clock:=.0
var station_cue: AudioStreamPlayer
var idents:Array[AudioStreamWAV]=[]
const Crate:=preload("res://scripts/record_crate.gd")
const Dial:=preload("res://scripts/fm_dial.gd")
const NAMES:=Dial.NAMES
const TRACKS:=Dial.TRACKS
var pool:=preload("res://scripts/record_pool.gd").new()
var needles:=PackedFloat32Array()
var station:=0
var enabled := false
var discs:Array[AudioStreamPlayer]=[]
var indices:=PackedInt32Array()
var gains:=PackedFloat32Array()
var requested:=false
var rng:=RandomNumberGenerator.new()
var rotations:Array[Array]=[]
var frequencies:Array=[]
var rides:=0
var talk:=AudioStreamPlayer.new()
var program:=preload("res://scripts/draft_program.gd").new()
var call_index:int:
	get:return program.current
var break_time:=.0

# Keep the dial independent of the world's deterministic generation seed.
func _fill(bag:Array,count:int,last:int)->void:
	bag.assign(range(count))
	for i in range(count-1,0,-1):
		var j:=rng.randi_range(0,i)
		var tmp:int=bag[i]
		bag[i]=bag[j]
		bag[j]=tmp
	if count>1 and bag.back()==last:bag.push_front(bag.pop_back())

func board(game:Node3D)->void:
	last_car=game.current_car
	if requested:
		requested=false
		_now_playing(game)
		return
	if game.campaign.race.active or debut_pending:
		enabled=false
		return
	enabled=true
	if rides%3==0 and (rides==0 or station!=0):
		station=0
	else:
		if frequencies.is_empty():_fill(frequencies,TRACKS.size(),station-1)
		if frequencies.back()==station-1:frequencies.push_front(frequencies.pop_back())
		station=1+int(frequencies.pop_back())
		var i:=station-1
		indices[i]=_next_index(i)
		_release(i,false)
		pool.warm(queued(i))
	rides+=1
	_changed(game)

func disembark(game:Node3D)->void:
	var previous:=queued(station-1) if enabled and station>0 else -1
	last_car=null
	program.cancel(game,talk)
	game.game_interface.clear_radio()
	station_cue.stop()
	master.stop()
	enabled=false
	game.game_interface.theme_player.on_foot(game,previous)

func on_air()->bool:
	return program.active

func next_call()->void:
	program.cancel(get_parent(),talk)
	break_time=.0

func answer(g:Node3D,horn:bool)->void:
	if enabled and station==0 and g.current_car==last_car and g.game_interface.theme_on:
		program.answer(g,talk,horn)

func _broadcast(g:Node3D,delta:float)->void:
	if not g.game_interface.theme_on or g.sound.voices.presence>.1 or (g.wedding.active and g.mission==4):return
	if on_air():
		program.tick(g,talk,delta)
		return
	break_time-=delta
	if break_time>.0:return
	program.start(g,talk,program.choose(g,rng))
	break_time=rng.randf_range(4.9,7.7)

var last_car:Node3D
const Mix:=preload("res://scripts/single_audio.gd")
var master:=Mix.new()
var premiered:=false
var title:=""

func new_record()->void:
	master.stop()
	premiered=false
	debut_note=-1
	debut_pending=false
	spot_timer=.0

func _premiere(game:Node3D)->bool:
	var store:RefCounted=game.campaign.logbook
	if not game.campaign.live or store.record.is_empty() or not game.game_interface.theme_on or debut_note>=0 or debut_pending:return false
	premiered=true
	program.cancel(game,talk)
	title=Mix.TITLES[store.choices.signal]
	master.release(.47*game.game_interface.theme_player.volume,store.record)
	spot_timer=5.0
	game.radio_message("MARTY & LEN\n"+title,4.8)
	return true

func station_name() -> String:
	return NAMES[station] if enabled else "FM   /   RADIO OFF"

func tune(game:Node3D,direction:int) -> void:
	var choice:=posmod((station+1 if enabled else 0)+direction,NAMES.size()+1)
	enabled=choice!=0
	if enabled:station=choice-1
	_changed(game)

func _changed(game:Node3D) -> void:
	master.stop()
	program.cancel(game,talk)
	game.game_interface.clear_radio()
	break_time=.4
	station_cue.stop()
	if enabled:
		station_cue.stream=idents[station]
		if game.game_interface.theme_on:station_cue.play()
		if station==0:
			if premiered or not _premiere(game):
				if debut_pending:_announce(game)
				else:spot_timer=16. if activity_bulletins.is_empty() else 5.
		else:_now_playing(game)
	else:
		game.radio_message("Back to the sound of your own exhaust.",2.2)

func current_title()->String:
	if station==0 and on_air():return program.title()
	if station<=0:return title if master.playing else ""
	var i:=station-1
	return Crate.label(TRACKS[i][indices[i]])

func _now_playing(game:Node3D)->void:
	var i:=station-1
	var song:Array=Crate.SONGS[TRACKS[i][indices[i]]]
	game.radio_message(song[1]+"\n"+song[2],4.4)

func queued(i:int)->int:
	return TRACKS[i][indices[i]]

func following(i:int)->int:
	if rotations[i].is_empty():_fill(rotations[i],TRACKS[i].size(),indices[i])
	return TRACKS[i][rotations[i].back()]

func _next_index(i:int)->int:
	following(i)
	return rotations[i].pop_back()

func _release(i:int,remember:bool)->void:
	var deck:=discs[i]
	if remember and deck.stream and deck.playing:
		needles[i]=maxf(.0,minf(deck.get_playback_position(),deck.stream.get_length()-.1))
	if not remember:needles[i]=.0
	deck.stop()
	deck.stream=null
	deck.stream_paused=true
	gains[i]=.0

func _advance(i:int)->void:
	var live:=enabled and station==i+1 and get_parent().current_car!=null
	indices[i]=_next_index(i)
	_release(i,false)
	if live:
		_now_playing(get_parent())
		# The next record will usually have arrived before the needle lifts.
		discs[i].stream=pool.fetch(queued(i))
		if discs[i].stream and get_parent().game_interface.theme_on:
			gains[i]=.56
			_volume(get_parent(),i)
			discs[i].stream_paused=false
			discs[i].play()

func _volume(g:Node3D,i:int)->void:
	var gain:float=sin(gains[i]*PI*.5)*g.game_interface.theme_player.volume
	discs[i].volume_db=-12.5+Crate.trim(TRACKS[i][indices[i]])+linear_to_db(maxf(.0001,gain))

func mix_songs(game:Node3D,music:bool,delta:float) -> void:
	pool.pump()
	var driving:bool=game.running and (game.current_car!=null or game.stores.home.listening) and not game.immersion.active
	var duck:bool=game.paused or game.campaign.frozen() or game.campaign.race.expanded or game.destination_map.visible or game.photo_mode.active
	var show:bool=game.wedding.active and game.mission==4
	if on_air():
		if not enabled or station!=0 or not driving:program.cancel(game,talk)
		else:program.mix(game,talk,duck or show or not music or master.playing or game.sound.voices.presence>.1)
	if master.playing:
		if not (music and enabled and station==0 and driving) or show:master.stop()
		else:
			master.freeze(duck)
			master.level(.47*game.game_interface.theme_player.volume*game.sound.voices.duck())
			master.run(delta)
	for i in discs.size():
		var deck:=discs[i]
		var live:bool=music and driving and enabled and station==i+1 and not show
		if not live and deck.stream==null:continue
		if live and deck.stream==null:
			var record:=pool.fetch(queued(i))
			if not record:continue
			deck.stream=record
		var target:= (0.18 if duck else 1.0) if live else 0.0
		if live and game.game_interface.settings_panel.page=="music":target=.79
		if is_instance_valid(game.roadshow) and game.roadshow.live:target*=.35
		target*=game.sound.voices.duck()
		gains[i]=move_toward(gains[i],target,delta*(3.7 if live else 6.))
		if gains[i]==0.:
			if driving and station==i+1 and enabled:
				deck.stream_paused=true
			else:_release(i,true)
			continue
		_volume(game,i)
		deck.stream_paused=false
		if not deck.playing:deck.play(needles[i])
		if live:
			if gains[i]>.54:pool.warm(following(i))
			# Skip dead air on the radio only. The library plays complete recordings.
			var cue:float=Crate.RADIO_END.get(queued(i),.0)
			if cue>0. and deck.playing and deck.get_playback_position()>=cue:_advance(i)

func _exit_tree()->void:
	pool.finish()

var spot_timer := 0.0
var last_live_beat := -1
var shop_spot_cursor := 0
var regular_since_shop_ad := 0
var activity_bulletins: Array[String] = []
var last_reported_district := ""
var district_report_cursor: Dictionary[String, int] = {}

func _ready() -> void:
	rng.randomize()
	add_child(talk)
	add_child(master)
	station_cue = AudioStreamPlayer.new()
	station_cue.volume_db = -19.0
	for i in NAMES.size():idents.append(_station_cue(i))
	station_cue.stream = idents[0]
	add_child(station_cue)
	needles.resize(TRACKS.size())
	indices.resize(TRACKS.size())
	gains.resize(TRACKS.size())
	for i in TRACKS.size():
		rotations.append([])
		indices[i]=rng.randi_range(0,TRACKS[i].size()-1)
		var deck:=AudioStreamPlayer.new()
		deck.stream_paused=true
		deck.finished.connect(_advance.bind(i))
		discs.append(deck)
		add_child(deck)

func toggle(game: Node3D) -> void:
	enabled = not enabled
	if enabled and debut_pending:station=0
	_changed(game)

func update(game: Node3D, delta: float, driving: bool, suspended: bool) -> void:
	if not driving and last_car!=null:disembark(game)
	if driving and not suspended and last_car!=game.current_car:board(game)
	var audible:bool=enabled and driving and game.game_interface.theme_on
	if not audible:station_cue.stop()
	station_cue.stream_paused=audible and suspended
	if game.pursuit.tense() or not audible or suspended or station!=0:return
	if master.playing or (not premiered and _premiere(game)):return
	if debut_pending:_announce(game)
	if debut_note>=0:
		debut_clock-=delta
		if debut_clock<=.0:
			var track:String="".join(game.wedding.tour.RIFFS)
			game.wedding._play_note(track[debut_note])
			debut_note+=1
			debut_clock=.48 if debut_note==3 else .26
			if debut_note>=track.length():
				debut_note=-1
				break_time=2.3
		return
	# Let the current caller finish. Keep a music bed between shows,
	# sometimes with a local headline instead of another station jingle.
	spot_timer-=delta
	if not on_air() and spot_timer<=.0 and break_time>.0:
		_announce(game)
	_broadcast(game,delta)

func _announce(g:Node3D)->void:
	if debut_pending:
		program.cancel(g,talk)
		debut_pending=false
		debut_note=0
		debut_clock=.74
		g.radio_message("Straight in at number one, your debut single…\n‘Total Eclipse of the Fart’!",5.5)
		spot_timer=22.
		return
	spot_timer=rng.randf_range(35.,53.)
	if not g.game_interface.fm_captions:return
	var words:=""
	var district:String=g.city.district_name(g.player.position)
	if not activity_bulletins.is_empty():
		words=activity_bulletins.pop_front()
	elif g.wedding.active and g.mission!=last_live_beat:
		var bits:Array=TOUR if g.wedding.tour_active else LIVE
		if g.mission>=0 and g.mission<bits.size():
			last_live_beat=g.mission
			words=bits[last_live_beat]
	elif regular_since_shop_ad>=1:
		words=_next_shop_ad(g.read_shop_notices)
		if not words.is_empty():regular_since_shop_ad=0
	if words.is_empty() and district!=last_reported_district and DISTRICT_REPORTS.has(district):
		var reports:Array=DISTRICT_REPORTS[district]
		var index:int=district_report_cursor.get(district,0)
		words=reports[index]
		district_report_cursor[district]=(index+1)%reports.size()
		last_reported_district=district
		regular_since_shop_ad+=1
	if not words.is_empty():
		g.radio_message(words,4.7)
		break_time=maxf(break_time,g.game_interface.radio_duration+1.1)

func _next_shop_ad(discovered: Dictionary) -> String:
	if discovered.is_empty():
		return ""
	var businesses := SHOP_ADS.keys()
	for i in businesses.size():
		var shop: String = businesses[shop_spot_cursor]
		shop_spot_cursor = (shop_spot_cursor + 1) % businesses.size()
		if discovered.has(shop):
			return SHOP_ADS[shop]
	return ""

func queue_bulletin(bulletin: String) -> void:
	if enabled and not activity_bulletins.has(bulletin):
		activity_bulletins.append(bulletin)
		spot_timer = minf(spot_timer, 7.0)

func _station_cue(id:int) -> AudioStreamWAV:
	# Major triad, swung blues lick, or a tuba doing its best impression
	# of a leaky valve. Integrate the slide so the pitch drop stays smooth.
	var notes:Array=[
		[523.25,659.25,783.99],[110.,164.81,196.,220.],
		[440.,554.36,659.25,880.],[329.63,493.88,369.99,415.3],
		[311.13,373.,392.,466.16,392.],[146.83,220.,146.83,98.],
		[164.81,246.94,329.63,415.30,659.25],[659.25,587.33,440.,293.66,392.,783.99],
		[110.,110.,130.81,164.81,220.],[293.66,369.99,440.,587.33,554.36],
		[261.63,311.13,329.63,196.],[392.,493.88,587.33,493.88,392.],
		[349.23,440.,392.,523.25,440.,698.46],[164.81,329.63,293.66,246.94,164.81],
		[220.,329.63,493.88,523.25],[392.,440.,523.25,659.25,587.33],
		[146.83,220.,261.63,311.13,293.66],
		[523.25,659.25,987.77,880.,783.99],
		[130.81,261.63,392.,523.25],
		[98.,146.83,98.,103.83,98.,196.],
		[110.,164.81,185.,130.81,82.41]][id]
	const NOTE_SECONDS := 0.085
	var note_frames := roundi(RATE * NOTE_SECONDS)
	var pcm := PackedByteArray()
	pcm.resize(note_frames * notes.size() * 2)
	for note in notes.size():
		var phase:=0.
		for frame in note_frames:
			var t := float(frame) / RATE
			var envelope := smoothstep(0.0, 0.008, t) * (1.0 - smoothstep(0.032, NOTE_SECONDS, t))
			var pitch:float=notes[note]
			if id in [1,4]:
				pitch*=1.0-0.054*exp(-t*120.)
				if note%2==1:envelope*=1.-smoothstep(.018,.05,t)
			elif id==6:
				pitch*=1.-.28*exp(-t*90.)
			elif id==7:
				phase=fmod(phase,TAU)
			elif id==5:
				pitch*=1.+.068*sin(t*196.)-(.38*t/NOTE_SECONDS if note==3 else 0.)
			phase+=TAU*pitch/RATE
			var sample := (sin(phase) + 0.18 * sin(phase * 2.0)) * envelope
			if id==7:sample=.73*signf(sin(phase))*envelope
			elif id>=8:
				var bite:=float(id-8)*.38
				sample=envelope*(.82*sin(phase+.51*sin(phase*(1.+floorf(bite))))+.21*sin(phase*3.))
				match id:
					16:sample=envelope*(.74*sin(phase)+.15*sin(phase*2.)+.11*sin(phase*3.1))
					17:sample=envelope*(.79*sin(phase)+.18*sin(phase*4.02)*exp(-t*41.))
					18:sample=envelope*.73*tanh(sin(phase+.94*sin(phase*2.))*2.36)
					19:sample=envelope*.81*tanh((sin(phase)+sin(phase*1.5))*3.4)
					20:sample=envelope*(.74*sin(phase)+.22*sin(.5*phase))
			elif id>0:sample+=envelope*(.24*sin(3.*phase)+.14*sin(4.*phase))
			pcm.encode_s16((note * note_frames + frame) * 2, roundi(sample * 18000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream

