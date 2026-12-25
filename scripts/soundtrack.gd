extends Node

const Crate:=preload("res://scripts/record_crate.gd")
enum { TITLE, WALK, DRIVE, RACE, AIR, NIGHT, STORY_A, STORY_B }
const LISTS:=[
	[Crate.FUNK,Crate.WAY,Crate.ELECTRO_CABELLO,Crate.EAT,Crate.FUNKY_CHUNK,Crate.MIDNIGHT,Crate.MONEY],
	[Crate.SLEEP,Crate.THIRD,Crate.HEP_CATS,Crate.JOBS,Crate.WEDNESDAY,Crate.SUNDAY_DUB,Crate.COOL,Crate.NILES_BLUES,Crate.DREAMED,Crate.KUMASI_GROOVE,Crate.LAUNDRY],
	[Crate.MIDNIGHT,Crate.BLUE_SKA,Crate.EMPTY,Crate.WINDOWS,Crate.REALIZER,Crate.SURF_SHIMMY,Crate.RHYTHM,Crate.FIRES,Crate.BARRIERS,Crate.DD_GROOVE,Crate.FREEFLOW,Crate.WEPA],
	[Crate.RHYTHM,Crate.WASP,Crate.JUNGLE,Crate.HOTROAD,Crate.READY_AIM_FIRE,Crate.ACHILLES,Crate.BRAVERY,Crate.WRECK,Crate.METALMANIA],
	[Crate.LOVE,Crate.SUPER,Crate.DISCO_CON_TUTTI,Crate.EAT,Crate.CELEBRATION,Crate.MALT_SHOP_BOP,Crate.HILLBILLY_SWING,Crate.WEDNESDAY,Crate.FUNKED,Crate.WHISKEY_ON_THE_MISSISSIPPI,Crate.BOOGIE],
	[Crate.ANXIETY,Crate.DANCE,Crate.RETRO,Crate.JAM,Crate.SYNTHS,Crate.NIGHTLIFE,Crate.DANCING,Crate.DEUCES,Crate.DRAMA,Crate.JUNGLE,Crate.OCTOBLUES]
]
const LEVELS:=[-10.8,-15.5,-13.5,-12.3,-14.,-13.,-13.,-13.]
const FEATURE:={
	"pest":[Crate.FM_I_KNEW_A_GUY,Crate.FM_SPY_GLASS,Crate.FM_FURIOUS_FREAK],
	"watt":[Crate.FM_SURF_INSPECTOR,Crate.FM_OCEANSIDE,Crate.FM_CHILL_WAVE],
	"heist":[Crate.FM_COVERT_AFFAIR,Crate.FM_SPY_GLASS,Crate.FM_NO_GOOD_LAYABOUT],
	"froth":[Crate.FM_CAT_CAFFE,Crate.FM_KOOL_KATS,Crate.FM_A_CUP_OF_TEA],
	"spin":[Crate.FM_ZIGZAG,Crate.LAUNDRY,Crate.FM_FLORIST],
	"pickle":[Crate.FM_SPY_GLASS,Crate.FM_STEALTH_GROOVER,Crate.FM_COVERT_AFFAIR],
	"board":[Crate.FM_LOCAL_FORECAST_ELEVATOR,Crate.FM_LOBBY_TIME,Crate.FM_BACKBAY_LOUNGE],
	"brown":[Crate.FM_FUNKORAMA,Crate.FM_NEWER_WAVE,Crate.FM_PROTOFUNK],
	"alibi":[Crate.FM_DEADLY_ROULETTE,Crate.FM_NO_GOOD_LAYABOUT,Crate.FM_I_KNEW_A_GUY],
	"midway":[Crate.FM_GLEE_CLUB_POLKA,Crate.FM_FOUR_BEERS_POLKA,Crate.FM_MEANWHILE_IN_BAVARIA],
	"riot":[Crate.FM_FLYING_KERFUFFLE,Crate.FM_FURIOUS_FREAK,Crate.FM_HYPERFUN],
	"stunt":[Crate.FM_BATTY_MCFADDIN,Crate.FM_FUNKY_ONE],
	"action":[Crate.FM_EXIT_THE_PREMISES,Crate.FM_GREAT_MISSION],
	"buns":[Crate.WAY,Crate.MONEY,Crate.LOVE],
	"copies":[Crate.MOIL,Crate.MACHINES,Crate.DRAMA],
	"express":[Crate.RACEWAY,Crate.SIDEWAYS,Crate.LIMIT],
	"shift":[Crate.SALOON,Crate.HILLBILLY_SWING,Crate.CELEBRATION],
	"fondue":[Crate.MALT_SHOP_BOP,Crate.WEPA],
	"deli":[Crate.GEORGE_STREET_SHUFFLE,Crate.JAZZY],
	"chili":[Crate.NO_FRILLS_SALSA,Crate.CUBAN_SANDWICH,Crate.ARROZ_CON_POLLO],
	"club":[Crate.MUTANT,Crate.MEGASONG,Crate.BRAVERY],
	"dash":[Crate.SIDEWAYS,Crate.PIXEL,Crate.SUPER],
	"coast":[Crate.MACCARY_BAY,Crate.UPBEAT_FOREVER,Crate.MONTEGO,Crate.DAYS,Crate.DANCE,Crate.SYNTHS],
	"dock":[Crate.LIMIT,Crate.HOTROAD,Crate.FACTORY],
	"tax":[Crate.FACTORY,Crate.SUPER,Crate.ANXIETY],
	"final":[Crate.RACEWAY,Crate.LIMIT,Crate.DRAMA],
	"sprint":[Crate.CLIMAX,Crate.LIMIT,Crate.SUPER],
	"wedding":[Crate.DANCE,Crate.FUNKY_CHUNK,Crate.LOVE,Crate.AUREA_CARMINA],
	"classic":[Crate.ACHILLES,Crate.SLOW_BURN,Crate.DISCO_MEDUSAE,Crate.JAM,Crate.WRECK]
}
var pool:RefCounted
var cuts:=["",""]
var feature:=""
var feature_deck:=STORY_B
var pickup_at:=.0
var decks:Array[AudioStreamPlayer]=[]
var current:=-1
var gains:=PackedFloat32Array()
var index:=PackedInt32Array()
var volume:=1.
var intro:=true
var chase_hold:=0.
var tension:=preload("res://scripts/gut_feeling.gd").new()

func _ready()->void:
	add_child(tension)
	gains.resize(LEVELS.size())
	index.resize(LEVELS.size())
	for i in LEVELS.size():
		var deck:=AudioStreamPlayer.new()
		if i<STORY_A:deck.stream=Crate.recording(track(i))
		deck.volume_db=-80.
		deck.finished.connect(advance.bind(i))
		add_child(deck)
		decks.append(deck)

func playlist(i:int)->Array:
	return LISTS[i] if i<STORY_A else FEATURE[cuts[i-STORY_A]]

func track(i:int)->int:return playlist(i)[index[i]]

func _score(g:Node3D)->String:
	if not g.campaign.live:return ""
	if g.campaign.odd_jobs.active:
		var id:String=g.campaign.odd_jobs.id
		return "" if id=="forecast" else id
	var race:Node3D=g.campaign.race
	if race.active:
		if race.phase in [race.GRID,race.COUNT]:return ""
		if race.id=="final" and race.player.progress>race.line.length*.68:return "sprint"
		return race.id
	if g.club.active:return "club"
	if g.dash.active:return "dash"
	if g.lunch.shift and g.lunch.shift.visible:return "shift"
	if g.campaign.copies.active:return "copies"
	if g.campaign.shifts.playing:return g.campaign.shifts.id
	if g.backlot.job.active:return "action" if g.backlot.job.stage==3 else "stunt"
	if g.metro.ride.job.active:return "brown"
	if g.midway.fight.active:return "riot" if g.midway.fight.stage>0 else "midway"
	if g.campaign.alibi.active:return "alibi"
	if g.campaign.logbook.active=="" and not g.current_car:
		var distance:float=g.player.position.distance_squared_to(g.midway.SITE)
		# Separate enter/leave radii keep the record playing as the player
		# paces around the gate. The train running past has its own ambience.
		if g.midway.trip.active or distance<(19.*19. if feature=="midway" else 14.6*14.6) and not g.metro.ride.active:return "midway"
	if g.lunch.active and g.lunch.order>=0:return ["fondue","deli","chili"][g.lunch.order]
	if g.campaign.logbook.active=="classic":return "classic"
	if g.tax.active:return "tax"
	if g.wedding.active:return "buns" if g.wedding.tour_active else "wedding"
	if g.coastal_drive:return "coast"
	return ""

func _cue(key:String)->void:
	if key==feature:return
	var previous:=feature
	feature=key
	if feature=="":return
	# Both versions have 256 beats. Match the playhead at the same
	# location in the arrangement, then let the last section accelerate.
	pickup_at=.0
	if key=="sprint" and previous=="final" and track(feature_deck)==Crate.RACEWAY:
		var t:=decks[feature_deck].get_playback_position()
		pickup_at=fposmod(t*160./175.,Crate.seconds(Crate.CLIMAX))
	elif key=="copies":pickup_at=1.51
	elif key=="wedding":pickup_at=4.33
	elif key=="dock" or key=="club":pickup_at=.32
	feature_deck=STORY_A if feature_deck==STORY_B else STORY_B
	var i:=feature_deck
	cuts[i-STORY_A]=key
	gains[i]=.0
	index[i]=0
	var deck:=decks[i]
	deck.stop()
	deck.stream=pool.fetch(track(i))
	deck.volume_db=-80.

func on_foot(g:Node3D,radio_track:int)->void:
	pool=g.radio.pool
	_cue(_score(g))
	# A delivery, a quick switch and a forced exit each get one new cue.
	var queues:=[WALK]
	if feature!="":queues.append(feature_deck)
	if g.heat>=.9 or chase_hold>0. or g.mission==8:queues.append(RACE)
	for i:int in queues:
		gains[i]=.0
		advance(i)
		if track(i)==radio_track and playlist(i).size()>2:advance(i)

func advance(i:int)->void:
	index[i]=(index[i]+1)%playlist(i).size()
	var deck:=decks[i]
	deck.stop()
	deck.stream=pool.fetch(track(i))
	if deck.stream and current==i and gains[i]>.0:
		_adjust(i)
		deck.play()

func _adjust(i:int)->void:
	var fade:=sin(.5*PI*gains[i])
	decks[i].volume_db=maxf(-80.,LEVELS[i]+Crate.trim(track(i))+linear_to_db(maxf(.0001,fade*volume)))

func playing_now(g:Node3D)->String:
	if tension.gain>0.:return "Gut Feeling  /  Gas City"
	if g.radio.master.playing or g.radio.on_air():return g.radio.current_title()
	if g.radio.enabled and g.current_car and g.radio.station>0:return g.radio.current_title()
	return Crate.label(track(current)) if current>=0 else ""

func skip(g:Node3D)->void:
	if tension.gain>0.:return
	if g.radio.on_air():
		g.radio.next_call()
		return
	if g.radio.master.playing:
		g.radio.master.stop()
		return
	if g.radio.enabled and g.current_car and g.radio.station>0:
		g.radio._advance(g.radio.station-1)
	elif current>=0:
		advance(current)
		g.radio_message(playing_now(g),3.6)

func mix_for(game:Node3D,enabled:bool,delta:float)->void:
	pool=game.radio.pool
	if game.campaign.race.active and game.campaign.race.phase in [game.campaign.race.GRID,game.campaign.race.COUNT]:
		pool.warm(FEATURE[game.campaign.race.id][0])
	if game.game_interface.settings_panel.page == "booth" or (game.campaign.music.is_inside_tree() and game.campaign.music.visible):
		enabled = false
	var inside:bool=game.running and game.pursuit.tense() and not game.campaign.finale.active and not game.immersion.active
	tension.mix(game,delta,enabled and inside,volume)
	game.radio.mix_songs(game,enabled and not inside,delta)
	_cue(_score(game) if game.running else "")
	var chosen:=TITLE
	var gain:=1.
	if game.running:
		var tuned:bool=game.radio.enabled and (game.current_car!=null or game.stores.home.listening)
		var frozen:bool=game.paused or game.campaign.frozen() or game.campaign.race.expanded or game.photo_mode.active or game.destination_map.visible
		if not frozen:
			chase_hold=2.4 if game.heat>=.9 else maxf(0.,chase_hold-delta)
		if tuned:
			chosen=AIR if game.radio.station==0 else -1
		elif feature!="" and (game.heat<.9 or game.campaign.race.active or game.tax.active or game.club.active):
			chosen=feature_deck
		elif game.campaign.race.active:
			chosen=NIGHT if game.city.wet else DRIVE
			gain=.36 if game.campaign.race.phase==game.campaign.race.GRID else .08
		elif game.dash.active or game.heat>=.9 or chase_hold>0. or game.mission==8:
			chosen=RACE
		elif game.current_car:
			chosen=NIGHT if game.city.night or game.city.wet else DRIVE
		else:chosen=WALK
		if frozen:gain=.17 if game.game_interface.settings_panel.page!="music" else .79
		if game.campaign.shifts.playing and game.campaign.shifts.id=="spin":
			gain=minf(gain,.134 if game.campaign.shifts.playback>.0 else .54)
		elif game.backlot.job.active and game.backlot.job.stage==2:
			gain=minf(gain,.483)
		if game.immersion.active or (game.wedding.active and game.mission==4):
			gain=0.
		elif game.campaign.odd_jobs.active:
			var mic:AudioStreamPlayer=game.campaign.odd_jobs.voice
			gain=minf(gain,.262 if mic.playing and not mic.stream_paused else .69)
		elif game.radio.talk.playing and not game.radio.talk.stream_paused:gain=minf(gain,.084)
		elif game.radio.debut_note>=0 and tuned:gain=minf(gain,.105)
		elif is_instance_valid(game.roadshow) and game.roadshow.live:gain=minf(gain,.34)
		elif tuned and game.game_interface.radio_remaining>0.:gain=minf(gain,.48)
	gain*=game.sound.voices.duck()
	if not enabled or inside or game.campaign.finale.active or (game.campaign.odd_jobs.active and game.campaign.odd_jobs.id=="forecast") or game.radio.master.playing or game.campaign.phone.recording.playing:chosen=-1
	# Equal-power fades. A muted deck keeps its playhead so stepping
	# out for a delivery doesn't keep restarting the same four bars.
	var step:=delta*(7.8 if chosen<0 or gain<.25 or game.sound.voices.presence>.1 or feature=="sprint" else 1.36)
	for i in decks.size():
		var deck:=decks[i]
		var target:=gain if chosen==i else 0.
		if target==0. and gains[i]==0.:continue
		if deck.stream==null:
			if target<=.0:
				gains[i]=.0
				continue
			var loaded:AudioStream=pool.fetch(track(i))
			if not loaded:continue
			deck.stream=loaded
		if target>.0 and gains[i]>.2:
			var queue:=playlist(i)
			var next:int=queue[(index[i]+1)%queue.size()]
			if i==feature_deck and feature=="final" and track(i)==Crate.RACEWAY:
				pool.warm(Crate.CLIMAX)
			pool.warm(next)
		gains[i]=move_toward(gains[i],target,step)
		_adjust(i)
		if gains[i]==0.:
			deck.stream_paused=true
		else:
			deck.stream_paused=false
			if not deck.playing:
				var pickup:=0.
				if i==feature_deck and pickup_at>.0:
					pickup=pickup_at
					pickup_at=.0
				if intro and i==RACE:
					# Join on a driving downbeat when the pursuit first kicks in.
					pickup=19.2
					intro=false
				deck.play(pickup)
	current=chosen
