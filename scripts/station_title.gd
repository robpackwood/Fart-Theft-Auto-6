extends "res://scripts/title_backdrop.gd"

const Episodes := preload("res://scripts/episodes.gd")
const BEACH_ART := "res://assets/title-beach.png"
var beach:=false
var pending:=""
var wanted:=""
var foil:=ShaderMaterial.new()
var tuned_at:=0.
var cue:Polygon2D
var playhead:=0.
var reel:=0.
var track_markers:Array[Polygon2D]=[]
var strength:=0.
var game:Node3D
var play:Button
var watch:Button
var projection:CanvasLayer
var options:Array[Button]=[]
var captions:Array[Label]=[]
var bands:Array[Polygon2D]=[]
var ink:Array[Polygon2D]=[]
var arrows:Array[Label]=[]
var time:=0.
var selection:=-1
var station:Label
var title:Label
var line:Label
var instructions:Label
var tag:Label
var position_bar:Control
var progress:Array[Polygon2D]=[]
var issue:Label
var rotating:Control
var page:Control
var loading:Control
var pad:=false
var saved:=false
var active_id:=""
var completed:=false

# Keep only the two sides of a dissolve resident. Rendering can continue
# if a slow disk misses a cut. Poll a pending request even if Play was hit.
func _process(_dt:float)->void:
	if pending.is_empty():
		set_process(false)
		return
	var status:=ResourceLoader.load_threaded_get_status(pending)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	var image:=ResourceLoader.load_threaded_get(pending) as Texture2D
	if visible and wanted==pending:next.texture=image
	pending=""
	set_process(false)

# The opaque city photographs, settings and film use only the canvas.
# Cull masks alone leave the sky and full-screen environment passes live.
var suspended_view:Viewport

func suspend_street(suspend:bool)->void:
	if suspend and is_visible_in_tree() and not get_viewport().disable_3d:
		suspended_view=get_viewport()
		suspended_view.disable_3d=true
	elif not suspend and is_instance_valid(suspended_view):
		suspended_view.disable_3d=false
		suspended_view=null

func _exit_tree()->void:
	suspend_street(false)
	restore_frame()
	if not pending.is_empty():
		ResourceLoader.load_threaded_get(pending)
		pending=""

func _frame(now:int,age:float)->void:
	var path:String=VIEWS[now]
	if not scene.texture or scene.texture.resource_path!=path:
		if next.texture and next.texture.resource_path==path:
			scene.texture=next.texture
		else:
			scene.texture=load(path)
		next.texture=null
	wanted=VIEWS[(now+1)%VIEWS.size()]
	if age>1. and pending.is_empty() and not next.texture:
		if ResourceLoader.load_threaded_request(wanted,"Texture2D")==OK:
			pending=wanted
			set_process(true)
		else:
			next.texture=load(wanted)

func setup(g:Node3D)->void:
	game=g
	name="Title"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	var world:int=g.camera.cull_mask
	visibility_changed.connect(func()->void:
		if is_instance_valid(g.camera):g.camera.cull_mask=0 if visible else world
		suspend_street(is_visible_in_tree())
		if not visible and scene:
			beach=false
			scene.texture=null
			next.texture=null
			wanted=""
	)
	g.camera.cull_mask=0
	suspend_street(true)
	backdrop()
	foil.shader=INK_SHADER
	if get_tree().has_meta("opening_shot"):
		scene.texture=get_tree().get_meta("opening_shot")
		get_tree().remove_meta("opening_shot")
	page=Press.card(self,Rect2(0,0,1280,720))
	page.draw.connect(_dial)
	# Slim film counter in the title safe area. The fill shares the
	# dissolve clock and stops if the next texture is still streaming.
	for i in VIEWS.size():
		var px:=1210.-(VIEWS.size()-i)*19.
		Press.strip(page,Rect2(px,38,17,5),Color("061227ab"),2.)
		track_markers.append(Press.strip(page,Rect2(px,38,17,5),Color("fff3da94"),2.))
	play=_action("Play","PLAY STORY",g.game_interface.settings_panel.play_story)
	_action("Tootorial","TOOT-ORIAL",g.start_tootorial)
	_action("NewGame","NEW GAME",g.game_interface.settings_panel.confirm_reset)
	_action("Preferences","SETTINGS",g.game_interface.settings_panel.settings)
	watch=_action("Trailer","WATCH TRAILER",_watch_trailer)
	_action("Quit","QUIT",func()->void:get_tree().quit())
	for idx in options.size():
		var item:=options[idx]
		var before:=item.get_path_to(options[posmod(idx-1,options.size())])
		var after:=item.get_path_to(options[(idx+1)%options.size()])
		item.focus_neighbor_top=before
		item.focus_previous=before
		item.focus_neighbor_bottom=after
		item.focus_next=after
		item.focus_neighbor_left=before
		item.focus_neighbor_right=after
	# Keep captions below the action in the lower part of the frame.
	rotating=Press.card(page,Rect2(445,548,766,87))
	tag=T.label(rotating,"",Rect2(0,0,292,22),16,T.MINT,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.outline(tag,4,Color("061225eb"))
	cue=Press.strip(rotating,Rect2(0,10,28,3),T.MINT,2.)
	title=T.label(rotating,"",Rect2(0,13,292,70),62,T.PAPER,T.HEAD,HORIZONTAL_ALIGNMENT_RIGHT)
	Press.outline(title,3,Color("09092644"))
	title.add_theme_color_override("font_shadow_color",Color("08061bde"))
	title.add_theme_constant_override("shadow_offset_x",-3)
	title.add_theme_constant_override("shadow_offset_y",5)
	line=T.label(rotating,"",Rect2(333,8,433,65),23,T.PAPER,T.BODY,HORIZONTAL_ALIGNMENT_LEFT)
	Press.outline(line,3,Color("04092080"))
	Press.strip(rotating,Rect2(308,5,5,69),T.SUN,12.)
	position_bar=Press.card(rotating,Rect2(333,77,426,7))
	var slot:=position_bar.size.x/Episodes.ORDER.size()
	for index in Episodes.ORDER.size():
		progress.append(Press.strip(position_bar,Rect2(index*slot,0,slot-2.,5),T.MINT,2.))
	issue=T.label(page,"",Rect2(462,477,706,61),16,T.SUN,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	issue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	instructions=T.label(page,"",Rect2(64,655,435,38),17,T.PAPER,T.BODY)
	station=T.label(page,"97.3    THE DRAFT",Rect2(512,655,256,38),18,T.MINT,T.NARROW,HORIZONTAL_ALIGNMENT_CENTER)
	var version:String=ProjectSettings.get_setting("application/config/version","")
	var channel:String=ProjectSettings.get_setting("application/config/release_channel","")
	if not channel.is_empty():version+="    "+channel.to_upper()
	var edition:=T.label(page,"AFTER HOURS    "+version,Rect2(792,655,263,38),17,T.SUN,T.NARROW,HORIZONTAL_ALIGNMENT_RIGHT)
	edition.name="Edition"
	Press.outline(edition,2,Color("061225b9"))
	T.label(page,"Built by Asstra",Rect2(937,655,276,38),18,T.PAPER,T.BOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	loading=Press.card(self,Rect2(66,422,450,64))
	Press.strip(loading,Rect2(0,0,415,58),T.SUN,14)
	T.label(loading,"AIRING OUT THE CITY…",Rect2(25,-1,390,58),31,T.INK,T.HEAD)
	loading.hide()
	frame_title(g.game_interface.settings_panel)

func _action(key:String,words:String,callback:Callable)->Button:
	var i:=options.size()
	var b:=T.inert_button(page,Rect2(64,295+i*57,356,50))
	b.name=key
	b.focus_mode=Control.FOCUS_ALL
	b.accessibility_name=words
	ink.append(Press.strip(b,Rect2(-5,4,360,47),T.CORAL,14.))
	bands.append(Press.strip(b,Rect2(0,0,356,48),T.SUN,14.))
	Press.strip(b,Rect2(17,0,327,1),Color("fff2cf57"),.4)
	Press.strip(b,Rect2(6,47,329,1),Color("030a219e"),.4)
	captions.append(T.label(b,words,Rect2(24,-3,292,52),32,T.INK,T.HEAD))
	var arrow:=T.label(b,"",Rect2(288,0,58,48),34,T.INK,T.HEAD)
	for j in 2:
		var tip:=Press.shape(arrow,PackedVector2Array([Vector2(0,0),Vector2(9,0),Vector2(18,12),Vector2(3,24),Vector2(-6,24),Vector2(9,12)]),T.INK)
		tip.position=Vector2(4.+15.*j,12.)
	arrows.append(arrow)
	options.append(b)
	b.focus_entered.connect(_select.bind(i))
	b.mouse_entered.connect(func()->void:
		if not loading.visible and not game.game_interface.settings_panel.visible:b.grab_focus()
	)
	b.pressed.connect(callback)
	return b

func _select(idx:int)->void:
	if selection!=-1 and selection!=idx:game.sound.select_tick()
	selection=idx
	tuned_at=time
	for i in options.size():
		var hot:=idx==i
		ink[i].visible=hot
		bands[i].material=foil if hot else null
		bands[i].color=T.SUN if hot else Color("0b1022ce")
		captions[i].add_theme_color_override("font_color",T.INK if hot else T.PAPER)
		arrows[i].visible=hot
	var headline:=""
	match idx:
		0:
			if completed and active_id=="":
				tag.text="GAME COMPLETE     /     FREE ROAM"
				headline=game.campaign.logbook.headline()
				line.text="The airwaves are yours. Open your phone\nto replay a job or cut another record."
			elif saved and Episodes.INFO.has(active_id):
				var job:Dictionary=Episodes.INFO[active_id]
				var step:int=game.campaign.logbook.step_for(active_id)
				tag.text="DEAD AIR     /     "+Episodes.ACTS[job.act]
				headline=job.name.to_upper()
				line.text=job.steps[step]+"\n"+job.place
				if game.campaign.logbook.active=="":
					tag.text="FREE ROAM     /     CHOOSE A JOB"
					line.text=job.place+"\nOpen the phone to start or set a route."
			else:
				tag.text="GAS CITY     /     STORY MODE"
				headline="DEAD AIR"
				line.text="Pick any of %d jobs on your phone.\nFinish them all to go live on The Draft."%Episodes.required()
		1:
			tag.text="PRACTICE MISSION"
			headline="HOT DROP"
			line.text="Learn the controls on a lunch delivery.\nNo timer. Your story stays where it is."
		2:
			tag.text="BACK UP AND RESTART"
			headline="NEW GAME"
			line.text="Choose your first job. Existing saves go into\na dated backup folder after you confirm."
		3:
			tag.text="DISPLAY     /     SOUND     /     CONTROLS"
			headline="SETTINGS"
			line.text="Tune the game or play the Toot Booth."
		4:
			tag.text="GAS CITY     /     2 MIN     /     CC"
			headline="THE FINAL CUT"
			line.text="A silent deli. A flying tank.\nTwo minutes in Gas City."
		5:
			tag.text="SIGN OFF"
			headline="QUIT"
			line.text="Your last checkpoint stays on file."
	T.fit(tag,16,252.)
	tag.size.x=292.
	var width:=tag.get_minimum_size().x
	cue.position.x=tag.size.x-width-40.
	# Use the longest line for Continue and restore the type size when
	# returning to a shorter objective.
	var measure:=.0
	for words in line.text.split("\n"):
		measure=maxf(measure,T.BODY.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)
	line.add_theme_font_size_override("font_size",mini(23,floori(23.*425./maxf(1.,measure))))
	title.text=headline
	T.fit(title,62,285.)
	title.size.x=292.
	line.size.x=433.
	position_bar.visible=idx==0 and saved

func _watch_trailer()->void:
	if projection or not page.visible or not visible or game.game_interface.settings_panel.visible:return
	var cinema:=preload("res://scripts/trailer_screen.gd").new()
	if not ResourceLoader.exists(cinema.FILM):
		cinema.free()
		line.text="Trailer unavailable. Check the game files."
		return
	projection=cinema
	page.hide()
	var music=game.game_interface.theme_player
	var deck:AudioStreamPlayer=music.decks[music.TITLE]
	var paused:=deck.stream_paused
	deck.stream_paused=true
	# Append last so the film receives input before the benchmark and title.
	game.add_child(cinema)
	cinema.closed.connect(func()->void:
		projection=null
		deck.stream_paused=paused
		page.show()
		watch.grab_focus()
	)
	cinema.start(game.using_pad)

func present()->void:
	show()
	loading.hide()
	page.show()
	time=0.
	var book:RefCounted=game.campaign.logbook
	saved=book.started
	completed=Episodes.finished(book.done)
	active_id=book.active if book.active!="" else book.tracked
	if active_id=="" and not completed:active_id=Episodes.recommend(book.done)
	captions[0].text="CONTINUE" if saved else "PLAY STORY"
	play.accessibility_name=captions[0].text
	for i in progress.size():
		var id:String=Episodes.ORDER[i]
		progress[i].color=T.MINT if book.done.has(id) and Episodes.unlocked(id,book.done) else T.SUN if id==active_id else Color("ffffff45")
	issue.text=book.issue
	selection=-1
	play.grab_focus()
	_select(0)
	advance(.0)

func wait_for_scene()->void:
	page.hide()
	loading.show()
	show()
	advance(.0)

# The alternate cover is opt-in and stays out of the automatic rotation.
func toggle_beach()->void:
	if not visible or not page.visible or loading.visible:return
	beach=not beach
	time=.0
	tuned_at=.0
	wanted=""
	next.texture=null
	if beach:scene.texture=load(BEACH_ART)
	advance(.0)

func advance(dt:float)->void:
	if not visible or projection:return
	var now:=0
	var t:=.0
	if beach:
		time+=dt
	else:
		var cut:=(floorf(time/BLEND)+1.)*BLEND-DISSOLVE
		if time<cut and not next.texture:time=minf(time+dt,cut)
		elif next.texture:time+=dt
		now=floori(time/BLEND)%VIEWS.size()
		t=fposmod(time,BLEND)
		_frame(now,t)
	reel=t/BLEND
	for i in track_markers.size():
		track_markers[i].color=T.SUN if i==now else Color("fff3dac0" if i<now else "fff3da68")
		track_markers[i].scale.x=.24+.76*reel if i==now else 1.
	# Allow extra clearance around the bottom caption on a 16:10 Mac.
	# Keep the small caption clear and leave space for saved progress.
	rotating.position.y=548.+clampf((get_viewport_rect().size.y-FRAME.y)*.16,.0,10.)
	expose(scene,now,t,time,1.,beach)
	expose(next,(now+1)%VIEWS.size(),t-BLEND,time,smoothstep(BLEND-DISSOLVE,BLEND,t) if next.texture else .0)
	shine.set_shader_parameter("sweep",fposmod(time+.1,7.7)*1.24-.57)
	foil.set_shader_parameter("sweep",(time-tuned_at)*2.17-.3)
	if selection>=0:arrows[selection].position.x=287.+sin(time*5.)*2.4
	_radio(dt)
	for i in options.size():
		options[i].position.x=lerpf(options[i].position.x,78. if selection==i else 64.,1.-exp(-20.*dt))
	if game.using_pad!=pad or instructions.text.is_empty():
		pad=game.using_pad
		instructions.text="D-pad     Choose        /        A / Cross     Select" if pad else "↑  ↓     Choose        /        Enter     Select"
	page.queue_redraw()

func _radio(dt:float)->void:
	var track:Node=game.game_interface.theme_player
	var volume:=.0
	if game.game_interface.theme_on and not track.decks.is_empty():
		var deck:AudioStreamPlayer=track.decks[track.TITLE]
		if deck.playing and deck.stream:
			playhead=deck.get_playback_position()
			volume=clampf((AudioServer.get_bus_peak_volume_left_db(0,0)+45.)/33.,.0,1.)
	strength=lerpf(strength,volume,1.-exp(-dt*(32. if volume>strength else 6.)))

func _dial()->void:
	if not page or not page.visible:return
	page.draw_line(Vector2(65,644),Vector2(1214,644),Color("ebebff55"),1.)
	# The selected station has a luminous edge over a red offset print.
	if selection>=0:
		var item:=options[selection]
		var p:=item.position
		page.draw_line(p+Vector2(10,0),p+Vector2(-4,48),T.MINT,3.,true)
		for i in 3:
			var accent:=p+Vector2(363+i*7,1)
			page.draw_line(accent,accent+Vector2(-13,46),Color(T.SUN,.79-i*.246),4.,true)
	for s in [-1,1]:
		for i in 22:
			var x:float=640.+s*(77.+i*6.)
			var a:=sin(playhead*8.+i*3.57+s)+cos(playhead*4.2-i*.6)
			var h:=1.5+(1.-float(i)/24.)*(absf(a)*6.+2.5)*strength
			page.draw_line(Vector2(x,675.-h),Vector2(x,675.+h),T.MINT,2.)
