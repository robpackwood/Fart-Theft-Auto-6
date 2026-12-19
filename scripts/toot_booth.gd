extends Control

# Play the same takes used by the street, missions and boosts. The four booth
# voices never hold a reference to a character, car or mission playback slot.
const Press := preload("res://scripts/press.gd")
const Library := preload("res://scripts/raspberries.gd")
const TITLES := ["Street", "Second wind", "Motor mouth", "Showtime"]
const COLORS := [Press.MINT, Color("ff8faa"), Press.MANGO, Color("bbabff")]
const TEMPOS := [90,120,150]
const MUTED := Color("9ab3cd")
const FAINT := Color("30465f")
const BED := Color("12243b")
const DARK := Color("071224")
const KEYS := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0]
const CENTER := HORIZONTAL_ALIGNMENT_CENTER

class Waveform extends Control:
	var bars := PackedFloat32Array()
	var ink := Press.INK
	func set_clip(clip: AudioStreamWAV) -> void:
		var pcm := clip.data
		var n := pcm.size() / 2
		const WIDTH := 55
		bars.resize(WIDTH)
		for i in WIDTH:
			var peak := 0
			for j in range(i*n/WIDTH, (i+1)*n/WIDTH, 6):
				peak = maxi(peak, absi(pcm.decode_s16(j*2)))
			bars[i] = maxf(1.3, 17.0 * peak / 32768.)
		queue_redraw()

	func _draw() -> void:
		for i in bars.size():
			draw_rect(Rect2(i*3, 9-bars[i]*.5, 2, bars[i]), ink)

var library: Library
var home: Control
var ui: Control
var ids: Array
var bank := 0
var selected: StringName
var tabs: Array[Button] = []
var pads: Array[Button] = []
var glyphs: Array[Waveform] = []
var names: Array[Label] = []
var steps: Array[Button] = []
var voices: Array[AudioStreamPlayer] = []
var write_head := 0
var recording := false
var loop := false
var play_head := -1
var next_beat := 0.0
var dirty := false
var tail := 0.0
var now: StringName
var signature: Label
var favorite: Button
var capture: Button
var play: Button
var speed: Button
var status: Label
var help: Label

func build(settings: Control, stock: Library) -> void:
	name = "TootBooth"
	home = settings
	ui = home.ui
	library = stock
	ids = Library.NAMES.keys()
	selected = stock.signature if stock.signature != &"" else ids[0]
	bank = ids.find(selected)/10
	mouse_filter = MOUSE_FILTER_IGNORE
	home.panel.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 4:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -7.5
		add_child(voice)
		voices.append(voice)
	Press.text(self,"ON FOOT",Rect2(340,24,200,21),13,MUTED,false)
	signature = Press.text(self,"",Rect2(340,44,226,29),23,Press.PAPER)
	favorite = _button("Use on foot",Rect2(574,24,170,49),pin,18)
	var reset := _button("Shuffle",Rect2(756,24,139,49),shuffle,18)
	var close := _button("Back",Rect2(909,24,153,49),home.back,18)
	for i in 4:
		tabs.append(_button(TITLES[i].to_upper(),Rect2(34+259*i,94,251,46),change_bank.bind(i),18))
	for i in 10:
		var pad := _button("",Rect2(34+208*(i%5),160+107*(i/5),196,94),hit.bind(i),14)
		pads.append(pad)
		var id := Press.text(pad,str((i+1)%10),Rect2(11,6,24,22),15,Press.INK,false,CENTER)
		id.modulate.a=.76
		var name_label := Press.text(pad,"",Rect2(11,21,174,37),22,Press.INK,true,CENTER)
		names.append(name_label)
		var bar := Waveform.new()
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.position=Vector2(16,63)
		bar.size=Vector2(165,19)
		glyphs.append(bar)
		pad.add_child(bar)
	Press.text(self,"YOUR LOOP",Rect2(35,379,136,34),22,Press.PAPER)
	status = Press.text(self,"",Rect2(175,379,883,34),16,Press.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 8:
		var btn := _button("",Rect2(34+i*130,419,118,54),step_hit.bind(i),15)
		steps.append(btn)
	capture=_button("Build loop",Rect2(34,491,198,52),arm,19)
	play=_button("Play",Rect2(246,491,199,52),toggle,19)
	speed=_button("",Rect2(459,491,189,52),tempo,19)
	var undo_button := _button("Undo",Rect2(662,491,178,52),undo,19)
	var clear_button := _button("Clear",Rect2(854,491,208,52),clear,19)
	Press.strip(self, Rect2(34,564,1028,1), FAINT, 0)
	help = Press.text(self,"",Rect2(34,576,1028,29),16,Press.PAPER,false,CENTER)
	Press.text(self,"Use on foot sets your regular fart. Jumps, boosts and duels keep their own sounds.",Rect2(34,606,1028,24),15,MUTED,false,CENTER)
	_navigation([[favorite,reset,close],tabs,pads.slice(0,5),pads.slice(5),steps,[capture,play,speed,undo_button,clear_button]])
	change_bank(bank)
	pads[ids.find(selected)%10].grab_focus()
	_hint()

func _button(words: String, area: Rect2, fn: Callable, points: int) -> Button:
	var b := Button.new()
	b.position = area.position
	b.size = area.size
	b.text = words
	b.add_theme_font_override("font", Press.typeface(false))
	b.add_theme_font_size_override("font_size",points)
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	var ring: StyleBoxFlat=ui.style(Color.TRANSPARENT,Press.PAPER,7,2)
	ring.set_expand_margin_all(4)
	b.add_theme_stylebox_override("focus",ring)
	_skin(b,BED,Press.PAPER)
	b.pressed.connect(fn)
	add_child(b)
	return b

func _skin(b: Button, tint: Color, text_color: Color) -> void:
	if b.get_meta("paint",Color.TRANSPARENT) == tint:
		return
	b.set_meta("paint",tint)
	for mode in ["normal","hover","pressed","hover_pressed"]:
		var base := tint if mode=="normal" else tint.lightened(.14 if mode=="hover" else .22)
		var style: StyleBoxFlat=ui.style(base, base.lightened(.12),5,1)
		style.border_width_bottom = 4
		style.border_color = base.darkened(.22)
		style.shadow_color = Color("000819")
		style.shadow_size = 2
		style.shadow_offset = Vector2(0,2)
		b.add_theme_stylebox_override(mode,style)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,text_color)

func _navigation(rows: Array) -> void:
	for r in rows.size():
		var row: Array=rows[r]
		for i in row.size():
			var b: Button=row[i]
			var above: Array=rows[r-1]
			var below: Array=rows[(r+1)%rows.size()]
			b.focus_neighbor_top=b.get_path_to(_nearest(above,b))
			b.focus_neighbor_bottom=b.get_path_to(_nearest(below,b))
			b.focus_neighbor_left=b.get_path_to(row[i-1])
			b.focus_neighbor_right=b.get_path_to(row[(i+1)%row.size()])
			b.focus_previous=b.get_path_to(row[i-1] if i else above[-1])
			b.focus_next=b.get_path_to(row[i+1] if i+1<row.size() else below[0])

func _nearest(row: Array, b: Button) -> Button:
	var match_button: Button=row[0]
	var best:=INF
	for other:Button in row:
		var dx:=absf(other.get_rect().get_center().x-b.get_rect().get_center().x)
		if dx<best:
			match_button=other
			best=dx
	return match_button

func change_bank(index: int) -> void:
	bank=posmod(index,4)
	for i in 10:
		var id: StringName=ids[bank*10+i]
		names[i].text=Library.NAMES[id]
		pads[i].tooltip_text=Library.Index.CAPTIONS[id]
		pads[i].accessibility_name=names[i].text
		glyphs[i].set_clip(library.clips[id])
	_refresh()

func _refresh() -> void:
	var fixed:=library.signature!=&""
	signature.text=Library.NAMES[library.signature] if fixed else "Shuffle"
	signature.add_theme_color_override("font_color",Press.MINT if fixed else Press.PAPER)
	favorite.text="Selected" if library.signature==selected else "Use on foot"
	_skin(favorite,Press.MINT,Press.INK)
	_skin(play,Press.MANGO if not loop else Press.ACID,Press.INK)
	_skin(capture,Color("ff8faa") if recording else BED,Press.INK if recording else Press.PAPER)
	capture.text="Finish" if recording else "Build loop"
	play.text="Stop" if loop else "Play"
	speed.text="%d BPM" % library.tempo
	for i in tabs.size():
		_skin(tabs[i],COLORS[i] if i==bank else BED,Press.INK if i==bank else MUTED)
	for i in pads.size():
		var id: StringName=ids[bank*10+i]
		var tint: Color=COLORS[bank]
		if selected==id:
			tint=Press.PAPER
		if id==now and tail>0.:
			tint=Press.ACID
		_skin(pads[i],tint,Press.INK)
	_refresh_steps()

func _refresh_steps() -> void:
	var n:=library.pattern.size()
	for i in 8:
		var filled:=i<n
		var highlight:=loop and i==play_head
		var add_next:=recording and i==n
		var id: StringName=library.pattern[i] if filled else &""
		steps[i].text=Library.NAMES[id] if filled else "+" if add_next else "·"
		steps[i].tooltip_text="Audition beat %d" % (i+1) if filled else "Add selected sound"
		var fill:=Press.ACID if highlight else Color("ff8faa") if add_next else FAINT if filled else DARK
		_skin(steps[i],fill,Press.INK if highlight or add_next else Press.PAPER if filled else MUTED)
	if recording:
		status.text="Tap pads to add beats    •    %d / 8" % n
	elif loop:
		status.text="Playing    •    %d / %d" % [play_head+1,n]
	elif n:
		status.text="%d / 8    •    Press Play to hear it" % n
	else:
		status.text="Try the pads, or choose Build loop to make a beat"
func _fire(id: StringName) -> void:
	var voice:=voices[write_head]
	write_head=(write_head+1)%voices.size()
	voice.stream=library.clips[id]
	voice.volume_db=-9.5 if loop else -6.5
	voice.play()
	now=id
	tail=.16

func hit(i: int) -> void:
	selected=ids[bank*10+i]
	_fire(selected)
	if recording and library.pattern.size()<8:
		library.pattern.append(selected)
		dirty=true
		if library.pattern.size()>=8:
			recording=false
	_refresh()

func step_hit(i: int) -> void:
	if i<library.pattern.size():
		selected=library.pattern[i]
		_fire(selected)
		change_bank(ids.find(selected)/10)
	elif library.pattern.size()<8:
		_stop()
		library.pattern.append(selected)
		_fire(selected)
		dirty=true
		if library.pattern.size()>=8:
			recording=false
		_refresh()

func pin() -> void:
	library.signature=selected
	dirty=true
	_refresh()
	_commit()

func shuffle() -> void:
	library.signature=&""
	dirty=true
	_refresh()
	_commit()

func arm() -> void:
	_stop()
	if library.pattern.size()>=8:
		_refresh()
		status.text="Loop full    •    Undo a beat or clear to start again"
		return
	recording=not recording
	_refresh()

func toggle() -> void:
	if loop:
		_stop()
		_refresh()
		return
	if library.pattern.is_empty():
		recording=true
		_refresh()
		return
	_stop()
	recording=false
	loop=true
	play_head=0
	next_beat=60.0/library.tempo
	_fire(library.pattern[0])
	_refresh()

func tempo() -> void:
	library.tempo=TEMPOS[(TEMPOS.find(library.tempo)+1)%TEMPOS.size()]
	dirty=true
	_refresh()

func _stop() -> void:
	loop=false
	for voice in voices:
		voice.stop()
	play_head=-1
	tail=0.

func undo() -> void:
	_stop()
	if not library.pattern.is_empty():
		library.pattern.pop_back()
		dirty=true
	_refresh()

func clear() -> void:
	_stop()
	recording=false
	library.pattern.clear()
	dirty=true
	_refresh()

func _commit() -> void:
	if not dirty:
		return
	if library.save():
		dirty=false
	else:
		status.text="Could not save. Changes will last this session."

func finish() -> void:
	_stop()
	set_process(false)
	_commit()

func _hint() -> void:
	var words: String
	if home.game.using_pad:
		words="D-pad   Move     •     Cross   Select     •     L1 / R1   Bank     •     Square   Build     •     Triangle   Play     •     Circle   Back"
	else:
		words="1–0   Pads     •     Q / E   Bank     •     R   Build     •     P   Play     •     Backspace   Undo     •     Esc   Back"
	if help.text!=words:
		help.text=words

func handle(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.meta_pressed or event.alt_pressed:
			return false
		var slot:=KEYS.find(event.keycode)
		if slot>=0:
			pads[slot].grab_focus()
			hit(slot)
			return true
		match event.keycode:
			KEY_Q: change_bank(bank-1)
			KEY_E: change_bank(bank+1)
			KEY_R: arm()
			KEY_P: toggle()
			KEY_BACKSPACE: undo()
			_: return false
		return true
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER: change_bank(bank-1)
			JOY_BUTTON_RIGHT_SHOULDER: change_bank(bank+1)
			JOY_BUTTON_X: arm()
			JOY_BUTTON_Y: toggle()
			_: return false
		return true
	return false

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		finish()
		return
	_hint()
	if tail>0.:
		tail-=delta
		if tail<=0.:
			_refresh()
	if loop:
		next_beat-=delta
		if next_beat<=0.:
			# If rendering was interrupted, resume on the current beat.
			var interval:=60.0/library.tempo
			var skip:=1+floori(-next_beat/interval)
			play_head=(play_head+skip)%library.pattern.size()
			next_beat+=skip*interval
			_fire(library.pattern[play_head])
			_refresh()
