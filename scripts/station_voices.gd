extends Node

# Keep announcers, story dialogue and phone playback on separate players.
# The two in-world players can hold their precise place when AirMail opens.
const PA:="res://assets/speech/announcer/"
var announcer:=AudioStreamPlayer.new()
var dialogue:=AudioStreamPlayer.new()
var mail:=AudioStreamPlayer.new()
var locals:=preload("res://scripts/local_voices.gd").new()
var lead:=preload("res://scripts/voice_performance.gd").new()
var sidewalk:=preload("res://scripts/sidewalk_chat.gd").new()
var gain:=1.
var presence:=.0
var hold:=.0
var cache:Dictionary={}
var last:=""
var ready_for:=""

func _ready()->void:
	name="Microphones"
	for player in [announcer,dialogue,mail]:
		add_child(player)
		player.max_polyphony=1
	add_child(locals)
	adjust(1.)

func adjust(level:float)->void:
	gain=clampf(level,.0,1.25)
	announcer.volume_db=level_db(-8.8)
	dialogue.volume_db=level_db(-6.)
	mail.volume_db=level_db(-5.)
	if gain==.0:
		cut()
		mail.stop()

func level_db(trim:float)->float:
	return maxf(-80.,linear_to_db(maxf(gain,.0001))+trim)

func cut()->void:
	announcer.stop()
	dialogue.stop()
	locals.reset()
	sidewalk.clear()
	lead.frames.clear()
	hold=.0
	last=""

# Keys are derived from the exact subtitle. A changed line falls back to
# captions until its new performance is recorded. Load only the active clip.
func source(words:String)->String:
	return "res://assets/speech/cast/"+words.md5_text().left(12)+".wav"

func say(words:String,inbox:=false,avatar:=-1)->float:
	var player:=mail if inbox else dialogue
	player.stop()
	if not inbox:lead.frames.clear()
	if gain<=.0 or words=="":return .0
	var file:=source(words)
	if not inbox and avatar>=0:
		var key:=words.md5_text().left(12)
		if avatar==2:
			var take:=lead.ROOT+"lead_"+key+".ogg"
			if ResourceLoader.exists(take):file=take
		lead.read("lead" if file.ends_with(".ogg") else "man",key)
	if not ResourceLoader.exists(file):return .0
	var voice:=load(file) as AudioStream
	if not voice:return .0
	end_exchange()
	locals.release()
	if not inbox:announcer.stop()
	player.stream=voice
	player.stream_paused=false
	player.play()
	presence=maxf(.77,presence)
	return voice.get_length()+.065

func hero_pose()->Vector4:
	if not dialogue.playing or dialogue.stream_paused or lead.frames.is_empty():return Vector4.ZERO
	return lead.sample(dialogue.get_playback_position())

func end_exchange()->void:
	if sidewalk.turn>0:
		sidewalk.clear()
		locals.release()
		locals.gap=.0

func nearby(g:Node3D,speaker:String,words:String,actor:Node3D=null,ambient:=false)->float:
	if not ambient:end_exchange()
	if gain<=.0 or not g.running or g.paused or g.campaign.frozen() or mail.playing:return .0
	if g.photo_mode.active or g.destination_map.visible or g.stores.passage.active:return .0
	if not g.stores.inside and (hold>0. or dialogue.playing or announcer.playing or g.wedding.call_left>0.):return .0
	var spoken:=locals.start(g,speaker,words,actor)
	if spoken>0.:presence=maxf(.7,presence)
	return spoken

func announce(word:String,lower:=false)->void:
	if gain<=.0:return
	end_exchange()
	locals.release()
	var id:=("m_" if lower else "f_")+word
	if not cache.has(id):cache[id]=load(PA+id+".ogg")
	last=id
	dialogue.stop()
	announcer.stream=cache[id]
	announcer.stream_paused=false
	announcer.play()
	hold=maxf(hold,announcer.stream.get_length()*.82)
	presence=maxf(presence,.71)

func update(g:Node3D,dt:float)->void:
	var phone:bool=g.campaign.phone.visible
	var suspended:bool=g.paused or g.campaign.frozen() or g.campaign.race.expanded or g.photo_mode.active or g.destination_map.visible
	var pause:bool=suspended or (g.stores.inside and (not g.campaign.shifts.playing or g.campaign.shifts.paused))
	if not g.running and (announcer.playing or dialogue.playing or locals.duration>0.):cut()
	locals.update(g,dt,suspended)
	if g.running and not suspended:sidewalk.update(g,self)
	if announcer.stream_paused!=pause:announcer.stream_paused=pause
	if dialogue.stream_paused!=pause:dialogue.stream_paused=pause
	if not phone and mail.playing:mail.stop()
	if not pause:hold=maxf(.0,hold-dt)
	var active:bool=(not pause and (hold>0. or announcer.playing or dialogue.playing)) or mail.playing or (not suspended and locals.duration>0.)
	presence=move_toward(presence,1. if active else .0,dt*(22. if active else 2.7))

func duck()->float:
	return lerpf(1.,.34,presence)
