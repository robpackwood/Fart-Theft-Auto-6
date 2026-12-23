extends RefCounted

# A wheel of six programs. Each program draws a different cut each turn.
# Live calls and news interrupt the wheel without consuming its next episode.
const Reel:=preload("res://scripts/draft_reel.gd")
const LIVE:=36
const REPLIES:=40
const NEWS:=52
const OPEN_TIME:=4.5
const GROUPS:=6
var cycle:Array[int]=[]
var questions:Array[int]=[]
var heard:Dictionary={}
var since_live:=6
var since_news:=3
var previous:=-1
var current:=-1
var active:=false
var suspended:=false
var waiting:=false
var response:=-1
var remaining:=.0

func _shuffle(source:Array,rng:RandomNumberGenerator)->void:
	for i in range(source.size()-1,0,-1):
		var k:=rng.randi_range(0,i)
		var other:int=source[k]
		source[k]=source[i]
		source[i]=other

func _prepare(rng:RandomNumberGenerator)->void:
	var programs:=[]
	for i in GROUPS:
		var songs:=range(i*6,i*6+6)
		_shuffle(songs,rng)
		programs.append(songs)
	var last:=previous
	for lap in 6:
		var order:=range(GROUPS)
		_shuffle(order,rng)
		if last>=0 and Reel.TRACKS[last][0]==Reel.TRACKS[order[0]*6][0]:
			order.push_back(order.pop_front())
		for group:int in order:
			last=programs[group].pop_back()
			cycle.append(last)
	if previous<0:
		# Put one quick, sound-led gag on the first drive.
		var leads:=[2,8,24,31]
		var first:int=leads[rng.randi_range(0,leads.size()-1)]
		var idx:=cycle.find(first)
		var slot:=idx%GROUPS
		cycle[idx]=cycle[slot]
		cycle[slot]=cycle[0]
		cycle[0]=first
	if questions.is_empty():
		questions.assign(range(LIVE,REPLIES))
		_shuffle(questions,rng)
	heard.clear()

func _news(g:Node3D)->int:
	var story:bool=g.campaign.live
	var jobs:Dictionary=g.campaign.logbook.done
	var heist:=story and jobs.has("heist")
	var power:=story and jobs.has("watt")
	if since_news>=1:
		if heist and not heard.has(52):return 52
		if power and not heard.has(53):return 53
	if since_news<4:return -1
	if g.read_shop_notices.has("SILENT BUT DELI") and not heard.has(57):return 57
	if g.city.wet and not heard.has(58):return 58
	if power and not heard.has(56):return 56
	if g.city.night and not heard.has(59):return 59
	if heist and not heard.has(55):return 55
	if power and not heard.has(54):return 54
	return -1

func choose(g:Node3D,rng:RandomNumberGenerator)->int:
	if cycle.is_empty():_prepare(rng)
	var id:=_news(g)
	if id>=0:
		heard[id]=true
		since_news=0
	elif since_live>=7 and not questions.is_empty() and g.current_car and not g.current_car.has_meta("patrol") and not g.wedding.active and not g.campaign.race.active:
		id=questions.pop_back()
		if previous>=0 and Reel.TRACKS[id][0]==Reel.TRACKS[previous][0] and not questions.is_empty():
			questions.push_front(id)
			id=questions.pop_back()
		since_live=0
	else:
		var first:=cycle[0]
		if previous>=0 and Reel.TRACKS[first][0]==Reel.TRACKS[previous][0] and cycle.size()>1:
			first=cycle[1]
			cycle.remove_at(1)
		else:cycle.pop_front()
		id=first
		since_live+=1
		since_news+=1
	previous=id
	return id

func title()->String:
	return Reel.TRACKS[current][0] if current>=0 else ""

func episode()->String:
	return Reel.TRACKS[current][1] if current>=0 else ""

func is_question()->bool:
	return current>=LIVE and current<REPLIES

func cancel(g:Node3D,deck:AudioStreamPlayer)->void:
	deck.stop()
	deck.stream_paused=false
	active=false
	suspended=false
	waiting=false
	response=-1
	remaining=.0
	g.game_interface.hide_transcript()

func start(g:Node3D,deck:AudioStreamPlayer,id:int)->void:
	current=id
	active=true
	waiting=false
	suspended=false
	response=-1
	remaining=.0
	deck.stream=load("res://assets/speech/draft/call_%02d.ogg"%id)
	deck.stream_paused=false
	mix(g,deck,false)
	deck.play()
	_transcript(g,.0,deck.stream.get_length())

func mix(g:Node3D,deck:AudioStreamPlayer,freeze:bool)->void:
	suspended=freeze
	if freeze:g.game_interface.hide_transcript()
	if not waiting:
		deck.stream_paused=freeze
		deck.volume_db=-4.+linear_to_db(maxf(.0001,g.sound.voices.gain*g.game_interface.theme_player.volume))

func answer(g:Node3D,deck:AudioStreamPlayer,horn:bool)->void:
	if not active or suspended or not is_question() or response>=0:return
	if not waiting and deck.playing and deck.get_playback_position()<deck.stream.get_length()-1.12:return
	response=0 if horn else 1
	remaining=.47 if horn else .75
	if not horn and g.sound.wind_player.stream:
		remaining=clampf(g.sound.wind_player.stream.get_length()/g.sound.wind_player.pitch_scale+.12,.53,1.85)

func _transcript(g:Node3D,time:float,duration:float)->void:
	var ui:Control=g.game_interface
	if not ui.fm_captions:
		ui.hide_transcript()
		return
	var cues:Array=Reel.TRACKS[current][2]
	var line:Array=cues[0]
	for cue:Array in cues:
		if cue[0]>time:break
		line=cue
	var who:String=line[2]
	var words:String=line[3]
	if g.sound.voices.gain<=.0:
		for effect:Array in Reel.TRACKS[current][3]:
			if time>=effect[0] and line[0]<effect[0]:
				who="FX"
				words="["+effect[2]+"]"
	ui.transcript(title(),who,words,1.-time/duration,false)

func _prompt(g:Node3D)->void:
	var buttons:="[L3]  Honk" if g.using_pad else "[H]  Honk"
	if g.gas>=8.:buttons+=("       [RB]  Fart" if g.using_pad else "       [F]  Fart")
	g.game_interface.transcript("YOU’RE ON AIR","LIVE",buttons,remaining/OPEN_TIME,true)

# Advance from the real playhead. Only the open mic and the delay for
# the driver's own sound are timed in simulation seconds.
func tick(g:Node3D,deck:AudioStreamPlayer,dt:float)->void:
	if suspended:return
	if not waiting and deck.playing:
		_transcript(g,deck.get_playback_position(),deck.stream.get_length())
		if response>=0:remaining=maxf(.14,remaining-dt)
		return
	if not is_question():
		cancel(g,deck)
		return
	if not waiting:
		waiting=true
		if response<0:remaining=OPEN_TIME
	remaining-=dt
	if remaining<=.0:
		var id:=REPLIES+(current-LIVE)*3+(response if response>=0 else 2)
		start(g,deck,id)
	elif response<0:_prompt(g)
	else:g.game_interface.hide_transcript()
