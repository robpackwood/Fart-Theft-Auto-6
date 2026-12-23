extends "res://scripts/city_atlas.gd"

# Show the real atlas, street planner and pin controls with one practice job.
# Nothing on this page can switch jobs or write a route to the story log.
signal confirmed
signal cancelled

func display(stop:Vector3)->void:
	here=g.current_car.position
	here.y=0.
	pad=g.using_pad
	pages=[[],[],[]]
	_offer(0,"Hot Drop",stop,"Lunch delivery")
	_select(0,0)
	_plan()
	dragging=false
	over=-1
	show()
	set_process(true)

func _back()->void:
	hide()
	cancelled.emit()

func _accept()->void:
	hide()
	confirmed.emit()

func _click(p:Vector2,double:bool)->void:
	if SET.has_point(p):_accept()
	elif CLOSE.has_point(p):_back()
	elif IN.has_point(p) or OUT.has_point(p) or CENTER.has_point(p) or OVERVIEW.has_point(p):
		super._click(p,double)
	elif FIELD.has_point(p) and _hit(p)>=0:_fit()

func handle(e:InputEvent)->void:
	# Let the atlas handle pan, zoom, fit, close and confirmation. Other
	# destinations and the directory unlock when the player starts a story.
	if e is InputEventKey and e.keycode not in [KEY_ESCAPE,KEY_M,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_MINUS,KEY_EQUAL,KEY_HOME,KEY_END]:return
	if e is InputEventJoypadButton and e.button_index not in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START,JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK]:return
	super.handle(e)

func _side()->void:
	draw_rect(PANEL,INK)
	_word(887,54,315,"TOOT-ORIAL    /    CITY MAP",18,MINT,T.BOLD)
	_box(CLOSE,Color("273449"),10)
	_center(CLOSE.get_center()+Vector2(0,8),42,"×",30,PAPER)
	_word(887,148,355,"HOT DROP",64,PAPER,T.HEAD)
	_word(887,185,355,"01     /     LUNCH DELIVERY",19,GOLD,T.BOLD)
	_word(887,261,355,"The arrow is your car.",24,PAPER)
	_word(887,293,355,"The gold pin is your stop.",24,PAPER)
	_word(887,353,355,"Pan the map",20,SOFT)
	_word(887,381,355,"Left stick" if pad else "W A S D   or   drag",22,MINT,T.BOLD)
	_word(887,429,355,"Zoom in or out",20,SOFT)
	_word(887,457,355,"Right stick" if pad else "Mouse wheel   or   + / −",22,MINT,T.BOLD)
	_box(SET,GOLD,7)
	_center(SET.get_center()+Vector2(0,8),225,"SET ROUTE",26,INK,T.HEAD)
	_word(1139,580,128,"A / Cross" if pad else "Enter",19,PAPER,T.BOLD)
	_word(887,652,350,"Follow the pink line on your GPS.",19,SOFT)
