extends CanvasLayer

# Construct the decoder only when the player selects Watch Trailer.
signal closed
const T:=preload("res://scripts/air_type.gd")
const Press:=preload("res://scripts/press.gd")
const FILM:="res://assets/final-cut.ogv"
const SUBS:="res://assets/final-cut.srt"
const FRAME:=Vector2(1280,720)
const LENGTH:=120.
var movie:VideoStreamPlayer
var frame:Control
var bar:Control
var elapsed:Label
var subtitle:Label
var fill:Polygon2D
var pause_hint:Label
var cc_hint:Label
var back_hint:Label
var cues:Array[Dictionary]=[]
var cue:=0
var captions:=false
var pad:=false
var timer:=3.
var closing:=false

static func seconds(stamp:String)->float:
	var fields:=stamp.replace(",",".").split(":")
	return fields[0].to_int()*3600.+fields[1].to_int()*60.+fields[2].to_float()

func load_captions()->void:
	if not FileAccess.file_exists(SUBS):return
	for block in FileAccess.get_file_as_string(SUBS).replace("\r","").strip_edges().split("\n\n"):
		var rows:=block.split("\n")
		if rows.size()<3:continue
		var bounds:=rows[1].split(" --> ")
		if bounds.size()!=2:continue
		cues.append({"begin":seconds(bounds[0]),"end":seconds(bounds[1]),"line":"\n".join(rows.slice(2))})

func start(using_pad:bool)->void:
	layer=110
	pad=using_pad
	var matte:=ColorRect.new()
	matte.color=Color.BLACK
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame=Press.card(self,Rect2(Vector2.ZERO,FRAME))
	get_viewport().size_changed.connect(_fit)
	_fit()
	movie=VideoStreamPlayer.new()
	movie.expand=true
	movie.size=FRAME
	frame.add_child(movie)
	subtitle=T.label(frame,"",Rect2(72,522,1136,114),31,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	Press.outline(subtitle,7,Color("060918ea"))
	bar=Press.card(frame,Rect2(0,648,1280,72))
	T.frame(bar,Rect2(0,0,1280,72),Color("080e1dfa"))
	Press.strip(bar,Rect2(0,0,1280,4),Color("475062"),0.)
	fill=Press.strip(bar,Rect2(0,0,1280,4),T.MINT,0.)
	fill.scale.x=0.
	T.label(bar,"THE FINAL CUT",Rect2(34,5,208,62),32,T.SUN,T.HEAD)
	elapsed=T.label(bar,"0:00  /  2:00",Rect2(238,5,172,62),22,T.PAPER,T.NARROW)
	pause_hint=T.label(bar,"",Rect2(501,4,235,64),21,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	cc_hint=T.label(bar,"",Rect2(746,4,263,64),21,T.MINT,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	back_hint=T.label(bar,"",Rect2(1018,4,243,64),21,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_CENTER)
	load_captions()
	_hints()
	movie.stream=load(FILM)
	movie.finished.connect(leave)
	movie.play()
	if not movie.is_playing():leave.call_deferred()

func _fit()->void:
	var area:=get_viewport().get_visible_rect().size
	frame.scale=Vector2.ONE*minf(area.x/FRAME.x,area.y/FRAME.y)
	frame.position=(area-FRAME*frame.scale)*.5

func _hints()->void:
	pause_hint.text=("A / Cross" if pad else "Space")+"    "+("Resume" if movie.paused else "Pause")
	cc_hint.text=("Y / Triangle" if pad else "C")+"    Captions "+("on" if captions else "off")
	back_hint.text=("B / Circle" if pad else "Esc")+"    Back"
	timer=3.
	bar.show()

func _process(delta:float)->void:
	if closing:return
	timer-=delta
	bar.visible=movie.paused or timer>0.
	var at:=movie.stream_position
	# Theora can keep the last image up while the audio buffer drains.
	if at>=LENGTH:
		leave()
		return
	fill.scale.x=clampf(at/LENGTH,.0,1.)
	elapsed.text="%d:%02d  /  2:00"%[floori(at/60.),floori(at)%60]
	while cue<cues.size() and at>=cues[cue].end:cue+=1
	subtitle.text=cues[cue].line if captions and cue<cues.size() and at>=cues[cue].begin else ""

func _input(event:InputEvent)->void:
	if closing:return
	# Own the title shortcuts, navigation and release events while projecting.
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		pad=false
		_hints()
		return
	if not event.is_pressed() or event.is_echo():return
	var toggle:=false
	var cc:=false
	if event is InputEventKey:
		pad=false
		if event.keycode==KEY_ESCAPE:
			leave()
			return
		toggle=event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
		cc=event.keycode==KEY_C
	elif event is InputEventJoypadButton:
		pad=true
		if event.button_index==JOY_BUTTON_B:
			leave()
			return
		toggle=event.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]
		cc=event.button_index==JOY_BUTTON_Y
	elif event is InputEventMouseButton:
		pad=false
		if event.button_index==MOUSE_BUTTON_RIGHT:
			leave()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:return
		if bar.visible and back_hint.get_global_rect().has_point(event.position):
			leave()
			return
		cc=bar.visible and cc_hint.get_global_rect().has_point(event.position)
		toggle=not cc
	else:return
	if toggle:movie.paused=not movie.paused
	if cc:captions=not captions
	_hints()

func leave()->void:
	if closing:return
	closing=true
	movie.stop()
	hide()
	closed.emit()
	queue_free()
