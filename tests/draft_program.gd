extends SceneTree

const Driver:=preload("res://tests/test_driver.gd")
const Program:=preload("res://scripts/draft_program.gd")
var g:Driver
var r:Node
var p:RefCounted
var ui:Control
var errors:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,message:String)->void:
	if not ok:
		errors+=1
		push_error(message)

func library()->void:
	var reel:Array=Program.Reel.TRACKS
	check(reel.size()==60,"Complete catalog")
	for i in reel.size():
		var stream:AudioStream=load("res://assets/speech/draft/call_%02d.ogg"%i)
		var duration:=stream.get_length()
		check(duration>(2. if i>=40 and i<52 else 6.),"Recording %d"%i)
		for type in [2,3]:
			var last:=.0
			for cue:Array in reel[i][type]:
				check(cue[0]>=last and cue[1]>cue[0] and cue[1]<duration+.05,"Cue bounds in %d"%i)
				last=cue[1]
				if type==2:
					p.current=i
					p._transcript(g,cue[0]+.02,duration)
					check(ui.radio_copy.text==cue[3] and not ui.radio_card.get_rect().intersects(g.banner.get_rect()),"Caption placement in %d"%i)
	var pool:=Program.new()
	var rng:=RandomNumberGenerator.new()
	for n in 18:
		var seen:={}
		for j in 40:
			var id:=pool.choose(g,rng)
			check(id<40 and not seen.has(id),"Wheel %d repeated track %d at %d"%[n,id,j])
			seen[id]=true
		check(seen.size()==40,"Thirty-six regular cuts and four live")
	g.campaign.live=true
	g.campaign.logbook.done.heist=1
	g.campaign.logbook.done.watt=1
	pool=Program.new()
	check(pool.choose(g,rng)==52,"Breezy Pines follow-up")
	check(pool.choose(g,rng)<40,"No back-to-back news")
	check(pool.choose(g,rng)==53,"Power restored")
	g.campaign.live=false
	g.sound.voices.adjust(.0)
	p.start(g,r.talk,2)
	p._transcript(g,4.73,r.talk.stream.get_length())
	check(ui.radio_copy.text=="[Fart rattles the desk]" and r.talk.volume_db< -78.,"Muted Foley caption")
	g.sound.voices.adjust(1.)
	var menu:Control=ui.settings_panel
	menu.music()
	menu.buttons[6].pressed.emit()
	p._transcript(g,3.,r.talk.stream.get_length())
	var settings:=ConfigFile.new()
	check(not ui.radio_card.visible and settings.load(ui.AUDIO_SETTINGS)==OK and settings.get_value("speech","radio_captions")==false,"Save FM captions off")
	menu.buttons[6].pressed.emit()
	menu.close()
	r.next_call()

func _live(id:int)->void:
	p.start(g,r.talk,id)
	g.horn_cooldown=.0
	g.fart_cooldown=.0
	g.gas=100.
	r.talk.stop()
	p.tick(g,r.talk,.1)

func interactions()->void:
	for i in range(36,40):
		for choice in 3:
			await process_frame
			g.sound.voices.cut()
			g.sound.voices.presence=.0
			g.using_pad=i%2==1
			_live(i)
			check(p.waiting and ui.radio_copy.text.contains("[L3]" if g.using_pad else "[H]"),"Microphone prompt")
			var t:float=p.remaining
			g.paused=true
			r.mix_songs(g,true,.1)
			p.tick(g,r.talk,2.)
			r.answer(g,false)
			check(p.response==-1 and t==p.remaining and not ui.live_caption,"No answer while paused")
			g.paused=false
			r.mix_songs(g,true,.1)
			p.tick(g,r.talk,.01)
			if choice==0:g.honk()
			if choice==1:g.toot()
			if choice!=2:r.answer(g,choice!=0)
			p.tick(g,r.talk,5.)
			check(g.gas==(92. if choice==1 else 100.),"Normal game cost")
			check(r.talk.playing and p.current==40+(i-36)*3+choice,"Reply for %d/%d got %d play %s paused %s"%[i,choice,p.current,r.talk.playing,p.suspended])
			r.next_call()
	_live(36)
	g.gas=3.
	g.toot()
	p.tick(g,r.talk,.2)
	check(p.response==-1 and not ui.radio_copy.text.contains("Fart"),"No answer with an empty tank")
	g.honk()
	r.tune(g,1)
	check(not r.on_air() and not ui.live_caption,"Retune cancels the pending reply")
	r.tune(g,-1)
	_live(37)
	r.next_call()
	check(not r.on_air() and not ui.radio_card.visible,"Skip open mic")
	_live(39)
	g.current_car=null
	r.update(g,.2,false,false)
	check(not r.on_air() and not p.waiting and not ui.live_caption,"Exit before reply")

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	create_timer(40.).timeout.connect(func():quit(2))
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.current_car=g.cars[0]
	r=g.radio
	p=r.program
	ui=g.game_interface
	r.board(g)
	library()
	await interactions()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.48).timeout
	if not errors:print("PASS draft_program")
	quit(mini(errors,1))
