extends Node

# Live desk, on-air reprise and the saved single share one transport.
# Display the beat reaching the speakers. Schedule sample playback on
# the mix clock, ahead of it by exactly the driver's output latency.
const Take:=preload("res://scripts/single_chart.gd")
const BACKING:=preload("res://assets/studio/dead-air.ogg")
const TITLES:=["Dead Air","Free as the Wind","Windfall"]
const CUT:=80
var deck:=AudioStreamPlayer.new()
var bank:Array[AudioStream]=[]
var pads:Array[AudioStreamPlayer]=[]
var latency:=.0
var clock:=.0
var until:=.0
var playing:=false
var frozen:=false
var simulated:=false
var gain:=1.
var drum:=0
var sample_at:=0
var end_at:=0
var arrangement:=Take.new()
var pattern:=0
var riff:=""
var last_hit:=-1
var last_time:=-10.
var last_pos:=.0
var waiting:=.0

func _ready()->void:
	name="Mixdown"
	simulated=DisplayServer.get_name()=="headless"
	add_child(deck)
	deck.stream=BACKING

func _prepare()->void:
	if not bank.is_empty():return
	for family in ["toot","honk","bill"]:
		for i in 4:
			bank.append(load("res://assets/studio/%s%d.ogg"%[family,i]))
	for i in 8:
		var player:=AudioStreamPlayer.new()
		add_child(player)
		pads.append(player)

func level(music:float)->void:
	gain=clampf(music,.0,1.25)
	deck.volume_db=maxf(-80.,-7.5+linear_to_db(maxf(gain,.0001)))
	for pad in pads:
		pad.volume_db=maxf(-80.,-8.5+linear_to_db(maxf(gain,.0001)))

func tap(lane:int,pitch:int)->void:
	if frozen or lane<0 or lane>2:return
	last_hit=lane
	last_time=clock
	if gain<=.0:return
	if bank.is_empty():
		_prepare()
		level(gain)
	var p:=pads[drum]
	drum=(drum+1)%pads.size()
	p.stream=bank[lane*4+pitch%4]
	p.play()

func begin(volume:float,start:=0,ending:=Take.LENGTH)->void:
	stop()
	_prepare()
	level(volume)
	latency=clampf(AudioServer.get_output_latency(),.0,.35) if not simulated else .0
	clock=float(start)
	until=float(ending)
	last_pos=clock*Take.STEP
	waiting=.0
	playing=true
	if not simulated:deck.play(last_pos)

func reprise(volume:float,phrase:String,short:=false)->void:
	begin(volume,Take.BREAK if short else CUT)
	sample_at=Take.BREAK
	end_at=Take.OUTRO
	riff=phrase

func release(volume:float,record:Dictionary,full:=false)->void:
	begin(volume,0 if full else CUT)
	riff=record.phrase
	sample_at=Take.BREAK
	end_at=Take.OUTRO
	arrangement.reset()
	pattern=record.get("pattern",(1<<Take.COUNT)-1)
	while arrangement.cursor<Take.COUNT and arrangement.notes[arrangement.cursor].x<clock:
		arrangement.cursor+=1

func freeze(yes:bool)->void:
	if yes==frozen:return
	frozen=yes
	deck.stream_paused=yes
	for pad in pads:pad.stream_paused=yes

func stop()->void:
	freeze(false)
	deck.stop()
	for pad in pads:pad.stop()
	playing=false
	pattern=0
	riff=""
	last_hit=-1
	last_time=-10.
	sample_at=0
	end_at=0

func time_now()->float:
	if not playing or simulated or frozen or not deck.playing:return clock
	var t:=deck.get_playback_position()+AudioServer.get_time_since_last_mix()-latency
	return clampf(t/Take.STEP,clock,until)

func run(dt:float)->float:
	if not playing or frozen:return clock
	if simulated or not deck.playing:
		clock=minf(until,clock+dt/Take.STEP)
	else:
		clock=time_now()
		# Muted or disconnected sound devices may stop issuing callbacks.
		var pos:=deck.get_playback_position()
		waiting=waiting+dt if is_equal_approx(pos,last_pos) else .0
		if waiting>1.2:clock=minf(until,clock+dt/Take.STEP)
		last_pos=pos
	if pattern!=0:
		while arrangement.cursor<Take.COUNT:
			var i:=arrangement.cursor
			var hit:=arrangement.notes[i]
			if hit.x>clock+latency/Take.STEP:break
			if hit.x>=clock-.38 and pattern&(1<<i):
				arrangement.beat=hit.x
				tap(int(hit.y),arrangement.pitch(int(hit.y)))
			arrangement.cursor+=1
	while sample_at<end_at and sample_at<=clock+latency/Take.STEP:
		var i:=posmod(sample_at-Take.BREAK,8)
		if sample_at>=clock-.38:tap(Take.LANES.find(riff[i]),Take.SOLO_PITCH[i])
		sample_at+=1
	if clock>=until:stop()
	return clock
