extends Control

const Press:=preload("res://scripts/press.gd")
const Shift:=preload("res://scripts/pressure_cooker.gd")
const Room:=preload("res://scripts/kitchen_set.gd")
const INK:=Color("14192c")
const PAPER:=Color("fff1ce")
const MINT:=Color("62fbd1")
const RED:=Color("e53139")
const GOLD:=Color("ffc33d")
const HOT:=Color("ff6b4d")
const RIM:=Color("b4956b")
const CENTRE:=HORIZONTAL_ALIGNMENT_CENTER
const KEYS:=[KEY_A,KEY_S,KEY_D]
const PAD:=[JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_A,JOY_BUTTON_RIGHT_SHOULDER]
const BELL:=preload("res://assets/kitchen-bell.wav")
const SIMMER:=preload("res://assets/kitchen-simmer.wav")
const CLANK:=preload("res://assets/kitchen-clank.wav")
const SPILL:=preload("res://assets/kitchen-spill.wav")
var foley:Array[AudioStreamPlayer]=[]
var simmer:=[-1,-1,-1]
const ORDER:=["BREAKFAST","LUNCH","DINNER"]
var chef:=Shift.new()
var kitchen:=Room.new()
var game:Node3D
var info:Label
var status:Label
var rush:Label
var action:Label
var prompt:Label
var leave:Label
var letter_color:=[Color.BLACK,Color.BLACK,Color.BLACK]
var launch:Polygon2D
var text:Array[Label]=[]
var key:Array[Label]=[]
var ink:Array[Polygon2D]=[]
var needles:Array[Polygon2D]=[]
var markers:Array[Polygon2D]=[]
var tokens:Array[Polygon2D]=[]
var toast:Label
var note:Label
var result:Control
var slips:Label
var receipt:Label
var title:Label
var review:Label
var stopped:=false
var credited:=false
var local_only:=false
var exit_area:=Rect2(1091,656,181,56)
var start_area:=Rect2(866,661,217,47)

func _line(parent:Control,words:String,x:float,y:float,w:float,h:float,sz:int,color:Color,big:=true)->Label:
	return Press.text(parent,words,Rect2(x,y,w,h),sz,color,big,CENTRE)

func build(g:Node3D)->void:
	name="KitchenShift"
	game=g
	for i in 4:
		var player:=AudioStreamPlayer.new()
		add_child(player)
		foley.append(player)
	position=Vector2.ZERO
	size=Vector2(1280,720)
	g.add_child(kitchen)
	kitchen.build()
	g.game_interface.add_child(self)
	Press.strip(self,Rect2(23,21,289,91),GOLD,12)
	Press.strip(self,Rect2(26,24,283,85),INK,11)
	info=_line(self,"",30,30,267,28,16,GOLD,false)
	status=_line(self,"",33,55,258,48,29,PAPER)
	Press.strip(self,Rect2(966,21,290,91),GOLD,12)
	Press.strip(self,Rect2(969,24,284,85),INK,11)
	rush=_line(self,"",979,29,266,27,17,PAPER,false)
	for j in 3:
		var x:=1008+j*69
		Press.strip(self,Rect2(x,66,64,21),Color("59394c"),6)
		tokens.append(Press.strip(self,Rect2(x+2,68,60,17),MINT,5))
	for j in 3:_panel(252+j*388)
	Press.strip(self,Rect2(0,649,1280,71),INK,0.)
	Press.strip(self,Rect2(0,649,1280,3),RIM,0.)
	prompt=_line(self,"",11,657,846,54,20,PAPER,false)
	launch=Press.strip(self,start_area,GOLD,10)
	action=_line(self,"",866,661,217,47,23,INK)
	leave=_line(self,"",1091,656,181,56,17,GOLD,false)
	toast=Press.outline(_line(self,"",125,305,1030,83,64,PAPER),8,INK)
	note=Press.outline(_line(self,"",130,392,1020,52,26,GOLD,false),5,INK)
	result=Press.card(self,Rect2(312,147,656,381))
	Press.strip(result,Rect2(7,7,656,381),Color("0d081da3"),.0)
	Press.strip(result,Rect2(0,0,656,381),PAPER,.0)
	Press.strip(result,Rect2(0,0,656,72),RED,.0)
	_line(result,"THE DUTCH OVEN     /     TIME CARD",0,7,656,55,29,PAPER)
	for i in 32:
		Press.strip(result,Rect2(i*20.5,72,10.25,10.25),RED,.0)
	title=_line(result,"",3,96,650,79,61,INK)
	slips=_line(result,"",0,173,656,48,23,INK,false)
	for i in 22:Press.strip(result,Rect2(34+i*27,232,16,2),RIM,.0)
	review=_line(result,"",2,244,652,52,20,Color("aa2432"),false)
	Press.strip(result,Rect2(17,307,622,55),INK,0.)
	receipt=_line(result,"",17,305,622,55,21,GOLD,false)

func _panel(x:int)->void:
	Press.strip(self,Rect2(x-179,529,358,110),INK,11)
	Press.strip(self,Rect2(x-171,535,344,2),RIM,0.)
	ink.append(Press.strip(self,Rect2(x-161,547,80,68),PAPER,7))
	key.append(_line(self,"",x-161,547,80,68,32,INK))
	text.append(_line(self,"",x-82,540,238,42,25,PAPER))
	var a:=x-67
	var w:=210.
	Press.strip(self,Rect2(a,586,w,19),Color("664754"),0.)
	Press.strip(self,Rect2(a+w*Shift.OPEN,586,w*(1.-Shift.OPEN),19),Color("13bf96"),0.)
	Press.strip(self,Rect2(a+w*(Shift.PERFECT-Shift.WIDTH),586,w*Shift.WIDTH*2,19),GOLD,0.)
	Press.strip(self,Rect2(a+w,586,5,19),RED,0.)
	needles.append(Press.strip(self,Rect2(a-3,582,6,27),PAPER,0.))
	markers.append(Press.shape(self,PackedVector2Array([Vector2(-6,7),Vector2(0,0),Vector2(6,7)]),PAPER))

func _play(i:int,clip:AudioStreamWAV,gain:float,pitch:=1.)->void:
	foley[i].stream=clip
	foley[i].volume_db=gain
	foley[i].pitch_scale=pitch
	foley[i].play()

func _bell()->void:
	simmer.fill(-1)
	_play(3,BELL,-15.,1.+chef.level*.08)

func open()->void:
	chef.reset()
	stopped=false
	game.game_interface.gameplay.hide()
	kitchen.show()
	kitchen.eye.make_current()
	show()
	step(.0)

func close(back_to_counter:=true)->void:
	for player in foley:
		player.stream_paused=false
		player.stop()
	hide()
	kitchen.hide()
	game.camera.make_current()
	game.game_interface.gameplay.show()
	if not back_to_counter:return
	if game.campaign.live and (game.campaign.logbook.active=="shift" or game.campaign.pending_return):
		game.campaign.left("shift")
		return
	game.lunch._open()
	game.lunch.board.slips[4].grab_focus()

func _save()->void:
	if credited or chef.state!=Shift.FINISH:return
	credited=true
	var g:=game
	var before:int=g.wallet.balance
	var job:RefCounted=g.lunch
	if not chef.won and g.campaign.live:g.campaign.logbook.loss("shift")
	if chef.won:
		g.campaign.finish("shift")
		g.wallet.award("Kitchen shift",300,"stove")
		if chef.misses==0 and chef.early==0:g.wallet.award("Spotless shift",200,"stove-clean")
	chef.paid=g.wallet.balance-before
	chef.fresh=chef.points>job.top
	if chef.fresh:
		job.top=chef.points
		local_only=not job._save()
	if g.wallet.error!="":local_only=true

func _serve(i:int)->void:
	if chef.voice[i]!=&"":
		game.sound._riff(chef.voice[i])
		if chef.power[i]>0.:
			var burst:bool=chef.power[i]>.88
			_play(i,SPILL if burst else CLANK,-7.6 if burst else -12.2,.945+i*.06)
		chef.voice[i]=&""

func _tap(i:int)->void:
	chef.strike(i)
	_serve(i)
	_save()
	_draw_hud()

func _go()->void:
	if stopped:
		stopped=false
	elif chef.state==Shift.READY or (chef.state==Shift.FINISH and chef.wait<=0.):
		credited=false
		local_only=false
		if chef.state==Shift.FINISH and chef.won and game.campaign.live and game.campaign.pending_return:
			close()
			return
		if game.campaign.live and game.campaign.logbook.active=="shift":
			var book:RefCounted=game.campaign.logbook
			chef.start(book.step_for("shift"),book.service)
		else:chef.start()
		_bell()
	elif chef.state==Shift.WORK or chef.state==Shift.BREAK:
		stopped=true
	for player in foley:player.stream_paused=stopped
	_draw_hud()

func handle(event:InputEvent)->void:
	if not visible:return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		game.using_pad=false
		var at:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if exit_area.has_point(at):close()
		elif start_area.has_point(at):_go()
		elif at.y>205. and at.y<643. and at.x>56. and at.x<1224. and not stopped:
			if chef.state==Shift.READY:_go()
			elif chef.state==Shift.WORK:_tap(clampi(floori((at.x-58.)/388.),0,2))
		return
	var index:=-1
	if event is InputEventKey and event.pressed and not event.echo:
		if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
		if event.keycode==KEY_ESCAPE:close();return
		if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_go();return
		index=KEYS.find(event.keycode)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_B:close();return
		if event.button_index==JOY_BUTTON_START:_go();return
		if event.button_index==JOY_BUTTON_A and (stopped or chef.state in [Shift.FINISH,Shift.READY]):
			_go()
			return
		index=PAD.find(event.button_index)
	if index>=0 and not stopped:_tap(index)

func step(dt:float)->void:
	if not stopped:
		# Limit a single lost frame, including first-time shader compilation.
		var pending:=chef.wait>0.
		var level:=chef.level
		chef.step(minf(.1,dt))
		for i in 3:
			_serve(i)
			var heat:float=.0 if chef.state==Shift.FINISH else chef.heat[i]
			if chef.state==Shift.WORK and chef.course[i]>=0 and chef.course[i]!=simmer[i] and heat>=Shift.OPEN-.257/chef.WARMUP[chef.level]:
				simmer[i]=chef.course[i]
				_play(i,SIMMER,-16.5,.81+i*.181)
			if chef.state==Shift.READY:heat=.42+.17*sin(chef.time*4.+i*2.)
			kitchen.cook(i,chef.time,heat,1.-chef.timeout[i]/chef.TRAIL,chef.power[i])
		if chef.state==Shift.FINISH:
			_save()
			if pending and chef.wait<=.0:game.sound.race_chime(7 if chef.won else 1)
		if chef.level!=level:
			if game.campaign.live:game.campaign.logbook.next_service(chef)
			_bell()
	_draw_hud()

func _draw_hud()->void:
	var pad:bool=game.using_pad
	var waiting:=chef.state==Shift.READY
	var done:=chef.state==Shift.FINISH and chef.wait<=0.
	info.text="KITCHEN SHIFT    /    BEST  %d"%game.lunch.top if waiting else "SERVED  %d / %d     •     BEST  %d"%[chef.solved,chef.HITS,game.lunch.top]
	status.text="PASS THE GAS" if waiting else "%05d   /   %d STREAK"%[chef.points,chef.combo]
	rush.text="3 LIDS TO LOSE" if waiting else ORDER[chef.level]+"     /     "+str(chef.level+1)+" OF 3"
	leave.text="Circle    Leave" if pad else "Esc    Leave"
	var go:="Cross" if pad else "Space"
	launch.visible=true
	launch.color=GOLD
	action.text=go+"    START"
	prompt.text="Press the button under each pot on green. Lose three lids and you’re fired."
	var story:bool=game.campaign.live and game.campaign.logbook.active=="shift"
	var checkpoint:int=game.campaign.logbook.step_for("shift") if story else 0
	if waiting and checkpoint>0:
		rush.text=ORDER[checkpoint]+"   /   CHECKPOINT"
		action.text=go+"   RESUME"
	result.visible=done and not stopped
	toast.visible=stopped or chef.state==Shift.BREAK
	note.visible=toast.visible
	if stopped:
		toast.text="ON A BREAK"
		note.text="The beans can wait."
		action.text=go+"   RESUME"
		prompt.text="Shift paused    •    Resume to keep your score or leave to clock out."
	elif done:
		title.text="SHIFT COMPLETE" if chef.won else "YOU’RE FIRED"
		slips.text="%d points    /    %d perfect    /    %d best streak"%[chef.points,chef.perfect,chef.longest]
		review.text="“I asked you to pass the salt.”" if chef.won else "“The ceiling fan is serving chili to table six.”"
		receipt.text=("New best    %d" if chef.fresh else "Best    %d")%game.lunch.top+("     /     +$%d"%chef.paid if chef.paid>0 else "")
		action.text=go+"   RETRY"
		prompt.text="Session only. The restaurant could not save." if local_only else "Clock out or try another shift. Your pots are still warm."
		if chef.won and game.campaign.live and game.campaign.pending_return:
			action.text=go+"   FINISH"
			prompt.text="Three regulars left orders. Check your phone to pick a delivery."
		elif checkpoint>0:
			prompt.text="Dot saved your place. Try the "+ORDER[checkpoint].to_lower()+" service again."
	elif not waiting:
		if chef.state==Shift.BREAK:
			toast.text=ORDER[chef.level+1]+" RUSH"
			note.text="Who put beans on the kids’ menu?" if chef.level==0 else "Table four wants the soup to go. It already went."
		prompt.text="Wait for VENT. Gold earns extra points. An early tap breaks your streak."
		launch.color=PAPER
		action.text=("Options" if pad else "Space")+"    PAUSE"
		if chef.state==Shift.FINISH:
			prompt.text="Checking the ceiling for beans…"
			action.text=""
			launch.visible=false
	for i in 3:
		tokens[i].visible=i<3-chef.misses
		var t:float=chef.heat[i]
		var caption:String=["PINTO","LIMA","CHILI"][i]
		var color:=PAPER
		if done:
			t=.0
			caption="OFF"
		elif not waiting:
			if chef.label[i]!="":
				caption=chef.label[i]
				color=HOT if chef.power[i]>.88 or chef.power[i]<=.0 else GOLD
			elif chef.ready(i):
				var sweet:=absf(t-Shift.PERFECT)<=Shift.WIDTH
				caption="VENT!"
				color=GOLD if sweet else MINT
			elif chef.course[i]>=0:
				caption="HEATING"
			else:caption="WAIT"
		key[i].text=["L1","×","R1"][i] if pad else ["A","S","D"][i]
		text[i].text=caption
		if letter_color[i]!=color:
			letter_color[i]=color
			text[i].add_theme_color_override("font_color",color)
			ink[i].color=color
		needles[i].position.x=182.+388.*i+t*210.
		markers[i].position=needles[i].position+Vector2(3,29)
