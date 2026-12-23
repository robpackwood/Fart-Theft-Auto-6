extends AudioStreamPlayer

# "Gut Feeling". The muted drum stem keeps running under the search cue,
# so even a quick change from search to pursuit stays in time.
const TRACKS:=[
	preload("res://assets/studio/gut-feeling-0.ogg"),
	preload("res://assets/studio/gut-feeling-1.ogg")
]
var parts:=AudioStreamSynchronized.new()
var pressure:=0.
var gain:=0.

func _ready()->void:
	parts.stream_count=2
	for i in 2:
		var track:AudioStreamOggVorbis=TRACKS[i]
		track.loop=true
		parts.set_sync_stream(i,track)
	stream=parts
	volume_db=-80.

func mix(g:Node3D,dt:float,live:bool,volume:float)->void:
	var freeze:bool=g.paused or g.campaign.frozen() or g.photo_mode.active or g.destination_map.visible
	gain=move_toward(gain,float(live),dt*(3.2 if live else 2.35))
	if gain<=.0:
		if playing:stop()
		pressure=.0
		return
	var target:=.0 if g.pursuit.searching else clampf(.38+.105*g.heat,.0,1.)
	pressure=move_toward(pressure,target,dt*2.7)
	parts.set_sync_stream_volume(1,linear_to_db(maxf(.0001,pressure)))
	volume_db=-10.25+linear_to_db(maxf(.0001,gain*volume*g.sound.voices.duck()))
	if not playing:play()
	stream_paused=freeze
