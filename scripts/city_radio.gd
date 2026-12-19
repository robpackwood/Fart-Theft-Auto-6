extends Node

const RATE := 22050
# Kit covers the wedding on location. Pick the current beat at airtime so
# a fast driver never hears a report about a goal they already cleared.
const LIVE := [
	"KIT   Live at Jules and Dev’s wedding. The bride’s brother just asked which end of him to put the mic on.",
	"KIT   That’s the first objection I’ve ever seen blow out a candle. Grandma, your hair’s in the punch.",
	"KIT   Police clocked a fart doing 94. The car behind it was doing 30.",
	"KIT   Found the groom! He’s down the street with a thumb out and the other hand over his nose.",
	"DJ DIZZY   “Kit, the groom just played our jingle.”\nKIT   “With his mouth?”\n“Nope.”",
	"KIT   Our friends on TV have lost the picture. One look at that green fog and I’m glad I picked radio.",
	"DOT   “Kit! My cake’s on a car!”\nKIT   “How many tiers?”\n“Depends how hard he brakes!”",
	"KIT   The bride’s bouquet is airborne. So is the man chasing it. Somebody check those beans.",
	"KIT   Traffic’s moving again! A car marked JUST FARTED has cleared all three lanes.",
	"KIT   Fartin’ Martin’s ready to marry the couple. He’s warming up his best man and a set of jumper cables.",
]
const TOUR := [
	"KIT   The line for Battle of the Buns wraps around the block. That’s two contestants and a lot of space.",
	"KIT   A local man has passed his audition. We’ll be airing it out until Thursday.",
	"KIT   There’s a full-bodied roast on the northbound lane. And now there’s coffee too.",
	"KIT   Drivers, give the blue car some room. It backfires even when it’s parked.",
	"KIT   Our finalist is playing by ear. The other end is doing all the work.",
	"KIT   Your children can meet Barry the Bean after the show. Bring a bag. He’ll be in pieces."
]
var debut_pending := false
var debut_note := -1
var debut_clock := 0.0
const SPOTS := [
	"KIT   First request of the hour, from the back seat of your car… “Open the damn window.”",
	"DJ DIZZY   “Kit, my ringtone’s a fart.”\nKIT   “So pick up.”\n“My phone’s at home.”",
	"FARTIN’ MARTIN’S GARAGE   We found the rattle under your seat. Stop sitting on your phone when you fart.",
	"LINE ONE    “Kit, I wrote you a song.”\nKIT    “Can you hum it?”\n“Sure. Hold the phone down here.”",
	"COACH CAL   “My team’s running twice as fast this year.”\nKIT   “New shoes?”\n“New cook.”",
	"DOT’S CAKES   We make birthday cakes with trick candles. They’ll relight twice. After that you can put your pants back on.",
	"The orchestra wants the man in row F to stop joining in. Apparently he’s half a cheek flat.",
	"LINE TWO    “Can we get the fart song again?”\nKIT    “Sure. Give the band ten minutes and a can opener.”",
	"AIR MILES   Book a window seat. We’ll even roll it down before the driver eats his egg salad.",
	"FLO   The gas bill came today. I sent it back with a sample. Let’s see who owes who.",
	"Somebody farted by the duck pond. Six ducklings just waddled into a pair of pants and called it Mama.",
	"DR. KIM    “I’ve isolated the world’s smallest fart.”\nKIT    “How?”\n“Tiny cork. Furious hamster.”",
	"To the couple sharing their first kiss by the fountain, lean left. There’s a fart coming downwind.",
	"ROY ON THE 07    “Kit, I need a traffic report.”\nKIT    “Where are you?”\n“Inside a fart. Can’t see the signs.”",
	"THE EVENING DRAFT   Yesterday we printed a scratch-and-sniff guide to local farts. Today we apologize.",
	"Traffic’s backed up behind a convertible. Both guys in it are blaming the dog. Folks, that’s a bag of groceries.",
	"SPORTS   The fartathlon ends in a photo finish. The winner broke the tape a full second before his pants did.",
	"BEA    “My husband can fart the alphabet.”\nKIT    “All of it?”\n“He gets a little wet around P.”",
	"Little Timmy wants a birthday shout-out. Ready? One, two, three… PFFFFFFT! He’s eight. He asked for that.",
	"SUSPICIOUS FREIGHT   Send a fart to a friend. We ship in a glass jar with a tiny hammer and no explanation.",
	"POND UPDATE   Three ducks have followed a man home. He says he only farted once. The ducklings disagree.",
	"Singles night starts at six. Wear your best perfume. If your best perfume is Burrito No. 5, come at seven.",
	"MRS. PRICE    “You signal, check the mirror, THEN pass gas. Every time. Even in an empty parking lot.”",
	"BREEZE MARKET   Buy two cans of beans, get a third free. That’s a three-toot salute!",
	"That last request came from a baby. We played a lullaby. He farted in his sleep. Best duet I’ve heard all year.",
	"LINE ONE   “Kit, my wife loved the fart song. Can we get it on vinyl?”\nKIT   “Try a leather couch.”",
	"The library installed silent chairs. We’ve narrowed the squeaking down to one man in corduroys.",
	"NORTH END LAUNDRETTE   We get the fart out of your pants or we hang them out back to scare the crows.",
	"Fun Run update. The man in first place had beans for breakfast. The runners behind him have spread out into a V.",
	"WEATHER   A warm front’s drifting up Bean Street. There’s a very embarrassed man walking just ahead of it.",
	"For sale, one used whoopee cushion. New baby makes all the same noises for free.",
	"A lost fart turned up on the 07. Roy tried to shoo it out. It’s got a bus pass.",
	"Six minutes of silent farts. Our phones never rang once. Then the studio next door called.",
	"VALET SERVICE   We’ll park your car, crack the windows and take the blame. Ask for the deluxe package.",
	"POND UPDATE   The ducks just called the station. Quack, quack, pffft. I think that last one was their dad.",
	"A quick word from our studio sponsor. Pffft. That was a short word. Len, give him another bean.",
	"LINE ONE   “Kit, my wife and I learned the whole fart song!”\nKIT   “And the couch?”\n“Total loss.”",
]
const SHOP_ADS := {
	"THE SPIN DOCTORS": "The Spin Doctors. Give us your dirtiest pants. We’ll spin a story about a faulty chair.",
	"FREQUENT FLYERS": "Frequent Flyers. Extra legroom, free peanuts and a tiny fan pointed at the next row.",
	"CLOUD NINE LAUNDRY": "Cloud Nine Laundry. If your socks can stand up by themselves, point them our way.",
	"BEAN THERE": "Bean There. Our chili comes in mild, spicy and call me a tow truck.",
	"THE LAST STRAW": "The Last Straw. Drink a gallon of fizzy pop in three minutes. Burp now or fart later.",
	"DRAFT DODGERS": "Draft Dodgers. We install a dog door for your farts. The dog can use it too.",
	"GAS CITY HOTEL": "Gas City Hotel. Every honeymoon suite comes with a king bed and two separate blankets.",
	"EXCHANGE TOWER": "Exchange Tower. Buy beans low. Sell gas high. Please stop doing both in the elevator.",
	"METRO OFFICES": "Metro Offices. Our swivel chairs squeak on purpose. Your secret’s safe with us.",
	"GRAND ARCADE": "Grand Arcade. Win a whoopee cushion for a thousand tickets. Sit on it for a free game of Guess Who.",
	"SUSPICIOUS FREIGHT": "Suspicious Freight. Every box marked FRAGILE. Some marked FOR THE LOVE OF GOD OPEN OUTSIDE.",
	"DEPARTMENT OF AIR": "Department of Air. To report a fart, press one. If it’s yours, press your knees together.",
	"ODOR IN THE COURT": "Odor in the Court. Accused of cutting the cheese? Demand a trial by dairy.",
	"EXHAUSTED AUTO": "Exhausted Auto. Bring your car in. Make the noise. If the noise comes out of you, that’s a different shop.",
}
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
var calls:Array=[]
var call_index:=-1
var break_time:=.0
const PROGRAMS:=["The Butt Dial","Rear End Radio","Gas City Sports","Ask Doctor Wind"]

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
	talk.stop()
	station_cue.stop()
	master.stop()
	enabled=false
	game.game_interface.theme_player.on_foot(game,previous)

func on_air()->bool:
	# Godot reports playing=false for a paused stream too.
	return talk.playing or talk.stream_paused

func next_call()->void:
	talk.stop()
	break_time=.0

func _broadcast(game:Node3D,delta:float)->void:
	if on_air() or debut_note>=0 or not game.game_interface.theme_on or game.sound.voices.gain<=0.:return
	break_time-=delta
	if break_time>0.:return
	if calls.is_empty():_fill(calls,24,call_index)
	call_index=calls.pop_back()
	talk.stream=load("res://assets/speech/draft/call_%02d.ogg"%call_index)
	talk.volume_db=-4.+linear_to_db(maxf(.0001,game.sound.voices.gain*game.game_interface.theme_player.volume))
	talk.play()
	break_time=2.6
	game.radio_message(station_name()+"     /     "+current_title(),3.2)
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
	title=Mix.TITLES[store.choices.signal]
	master.release(.47*game.game_interface.theme_player.volume,store.record)
	spot_timer=5.0
	game.radio_message("97.3   THE DRAFT     /     MARTY & LEN\n"+title,4.8)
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
	talk.stop()
	break_time=.4
	station_cue.stop()
	if enabled:
		station_cue.stream=idents[station]
		station_cue.play()
		if station==0:
			if premiered or not _premiere(game):
				if debut_pending:_announce(game)
				else:spot_timer=.5
		else:_now_playing(game)
	else:
		game.radio_message("Back to the sound of your own exhaust.",2.2)

func current_title()->String:
	if station==0 and on_air():return PROGRAMS[floori(call_index/6.)]
	if station<=0:return title if master.playing else ""
	var i:=station-1
	return Crate.label(TRACKS[i][indices[i]])

func _now_playing(game:Node3D)->void:
	var i:=station-1
	var song:Array=Crate.SONGS[TRACKS[i][indices[i]]]
	game.radio_message(station_name()+"     /     "+song[1]+"\n"+song[2],4.4)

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
		if not enabled or station!=0 or not driving:talk.stop()
		else:
			talk.stream_paused=duck or show or not music or master.playing or game.sound.voices.gain<=0. or game.sound.voices.presence>.1
			talk.volume_db=-4.+linear_to_db(maxf(.0001,game.sound.voices.gain*game.game_interface.theme_player.volume))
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
var next_spot := 0
var last_live_beat := -1
var shop_spot_cursor := 0
var regular_since_shop_ad := 0
var last_local_report := ""
var activity_bulletins: Array[String] = []
const DISTRICT_REPORTS := {
	"Downtown": [
		"DOWNTOWN   A man just farted in a revolving door. Folks, he’s about to find out where it went.",
		"DOWNTOWN   The fountain just did a little fart. Please remind your granddad it’s a fountain, not a bath.",
		"DOWNTOWN   The elevator’s stuck again. Nine people in there. Ten lunches. Nobody’s making eye contact.",
	],
	"Freight District": [
		"FREIGHT   Truck tipped over. Beans everywhere. Gas City, this is our moment.",
		"FREIGHT   The bubble wrap factory has gone quiet. You can hear the forklift driver fart from here.",
		"FREIGHT   A truckload of farts is missing. Found the trailer. Somebody left a window open.",
	],
	"North Gas City": [
		"NORTH SIDE   The laundrette’s offering free fart removal. Pick up your pants on Friday. Farts go straight to the dump.",
		"NORTH SIDE   A pair of boxer shorts just flew past the weather station. We’re clocking gusts of sixty.",
		"NORTH SIDE   The weather balloon has sprung a leak. Anyone on Bean Street, that’s a balloon. I swear.",
	],
	"South Gas City": [
		"SOUTH SIDE   The duck crossing’s clear. A man farted in a different pond.",
		"SOUTH SIDE   A man in Quiet Park is trying to cough over a fart. He’s going to need a longer cough.",
		"SOUTH SIDE   The fountain’s bubbling. The pump’s off. Whoever’s sitting in there, get out.",
	],
}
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
	var audible := enabled and driving
	# The soundtrack mixer handles the FM song and ducks it for the debut.
	if not audible:
		station_cue.stop()
	station_cue.stream_paused = audible and suspended
	if game.pursuit.tense() or not audible or suspended or station!=0:
		return
	if master.playing or (not premiered and _premiere(game)):return
	if debut_note >= 0:
		debut_clock -= delta
		if debut_clock <= 0.0:
			var track: String = "".join(game.wedding.tour.RIFFS)
			game.wedding._play_note(track[debut_note])
			debut_note += 1
			debut_clock = 0.48 if debut_note == 3 else 0.26
			if debut_note >= track.length():
				debut_note = -1
	_broadcast(game,delta)
	spot_timer -= delta
	if on_air():return
	if spot_timer <= 0.0:
		_announce(game, game.city.district_name(game.player.position))
		station_cue.play()

func _announce(game: Node3D, district := "") -> void:
	var report := _local_report(game)
	if report.is_empty():
		last_local_report = ""
	if debut_pending:
		debut_pending = false
		debut_note = 0
		debut_clock = 0.74
		game.radio_message("97.3 FM   Straight in at number one, your debut single…  ‘Total Eclipse of the Fart’!", 5.5)
	elif next_spot != 0 and not report.is_empty() and report != last_local_report:
		game.radio_message(report)
		last_local_report = report
	elif next_spot != 0 and not activity_bulletins.is_empty():
		game.radio_message(activity_bulletins.pop_front())
	elif game.wedding.active and game.mission != last_live_beat and game.mission >= 0 and game.mission < LIVE.size():
		last_live_beat = game.mission
		game.radio_message(TOUR[last_live_beat] if game.wedding.tour_active else LIVE[last_live_beat], 5.5)
		next_spot = maxi(next_spot, 1)
	elif next_spot != 0 and district != last_reported_district and DISTRICT_REPORTS.has(district):
		var reports: Array = DISTRICT_REPORTS[district]
		var index: int = district_report_cursor.get(district, 0)
		game.radio_message(reports[index])
		district_report_cursor[district] = (index + 1) % reports.size()
		last_reported_district = district
	else:
		var ad := _next_shop_ad(game.read_shop_notices) if next_spot != 0 and regular_since_shop_ad >= 3 else ""
		if ad.is_empty():
			game.radio_message(SPOTS[next_spot])
			next_spot = (next_spot + 1) % SPOTS.size()
			regular_since_shop_ad = mini(regular_since_shop_ad + 1, 3)
		else:
			game.radio_message(ad, 5.5)
			regular_since_shop_ad = 0
	spot_timer = 16.0 if activity_bulletins.is_empty() else 8.0

func _next_shop_ad(discovered: Dictionary) -> String:
	if discovered.is_empty():
		return ""
	var businesses := SHOP_ADS.keys()
	for i in businesses.size():
		var shop: String = businesses[shop_spot_cursor]
		shop_spot_cursor = (shop_spot_cursor + 1) % businesses.size()
		if discovered.has(shop):
			return "WINDOW SHOPPER SPONSOR · " + SHOP_ADS[shop]
	return ""

func queue_bulletin(bulletin: String) -> void:
	if enabled and not activity_bulletins.has(bulletin):
		activity_bulletins.append(bulletin)
		spot_timer = minf(spot_timer, 7.0)

func _local_report(game: Node3D) -> String:
	if game.heat >= 2.0:
		return "TRAFFIC: Police are following a car with a very loud exhaust. Update. The engine’s off and it’s still doing it."
	if game.current_car != null and game.current_car.position.distance_squared_to(game.city.QUIET_PARK_ENTRANCE) < 18.0 * 18.0:
		if game.city.wet:
			return "QUIET PARK   An appeal from the gutters. Please stop farting into the storm drain. It comes out at the playground."
		return "QUIET PARK   A moment of silence for the Unknown Muffler. Pffft. We lasted almost a second."
	if game.city.wet:
		return "Wet roads. Wet seats. And one very nervous man who thought that last one was just a fart."
	if game.city.night:
		return "AFTER DARK   Follow the fireflies down to the pond. Avoid the big green one. That’s a fart under a streetlight."
	if game.city.golden_hour:
		return "SUNSET   The sky is pink, the sun is gold, and thanks to the chili cook-off, the horizon is slowly turning green."
	return ""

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

