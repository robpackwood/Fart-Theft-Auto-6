extends RefCounted

# Share the live clerk between the streamed room behind the window and
# the walkable one. Both spaces use the same lot transform and counter.
const Shop:=preload("res://scripts/shopfront_set.gd")
const ShiftProps:=preload("res://scripts/shift_props.gd")
const REGISTER:=Vector3(.07,.16,-1.065)
const STAFF:={"laundry":7,"coffee":9,"tower":2,"deli":5,"bell":4,"castle":3,
	"pizza":5,"tailor":1,"pranks":6,"oven":10,"tickets":8}
var g:Node3D
var cast:Dictionary={}
var clerk:Node3D
var tumble:Node3D
var branch:=Vector3.INF
var phase:=.0
var time:=-1.
var displayed:=false

func setup(game:Node3D,room:Node3D)->void:
	g=game
	# Pre-fit all twelve during loading. Driving past a window must not
	# assemble a new outfit, skeleton or gait on the rendering frame.
	for id in 12:
		var member:=Node3D.new()
		room.add_child(member)
		member.hide()
		g.art.person(member,Color.WHITE,id)
		g.art.pause_when_hidden(member)
		cast[id]=member
	tumble=ShiftProps.moving_loads(room,g.city.counter_windows.wood)
	tumble.hide()

func assign(room:Node3D,shop:Dictionary,finish:Material,window:bool)->Node3D:
	var avatar:int=STAFF[shop.kind]
	if shop.kind in ["bell","castle","pizza"]:avatar=posmod(hash(shop.step),cast.size())
	if clerk and clerk!=cast[avatar]:clerk.hide()
	clerk=cast[avatar]
	if clerk.get_parent()!=room:clerk.reparent(room,false)
	if branch!=shop.step:
		branch=shop.step
		clerk.position=REGISTER
		clerk.rotation.y=PI
		var face:MeshInstance3D=clerk.get_meta("portrait")
		face.listener.reset(face)
		g.art.animate(clerk,.0)
		phase=fposmod(hash(branch)*.00000027,14.)
		if window:_stage(.0,true)
	clerk.get_meta("clothing").set_shader_parameter("jacket",Shop.PAINT[shop.style])
	clerk.show()
	clerk.reset_physics_interpolation()
	displayed=window
	time=g.game_time
	tumble.visible=shop.kind=="laundry"
	if tumble.visible:
		if tumble.get_parent()!=room:tumble.reparent(room,false)
		for drum:MeshInstance3D in tumble.get_children():drum.material_override=finish
	return clerk

func _stage(dt:float,snap:bool)->void:
	# A trip from the register to one end of the service line, across
	# to the other side, then back to the register. Anticipate each turn.
	var goal:=REGISTER.x
	var heading:=PI
	if phase<4.8:
		goal=lerpf(REGISTER.x,-1.24,smoothstep(.56,2.18,phase))
		heading+=1.57*(smoothstep(.0,.71,phase)-smoothstep(1.97,2.66,phase))-.32*smoothstep(2.,3.,phase)
	elif phase<10.07:
		goal=lerpf(-1.24,1.01,smoothstep(5.47,7.95,phase))
		heading-=1.57*(smoothstep(4.8,5.63,phase)-smoothstep(7.79,8.57,phase))
	else:
		goal=lerpf(1.01,REGISTER.x,smoothstep(10.57,11.93,phase))
		heading+=1.57*(smoothstep(10.07,10.74,phase)-smoothstep(11.79,12.54,phase))
	if snap:
		clerk.position.x=goal
		clerk.rotation.y=heading
	else:_walk(dt,goal,heading)

func _walk(dt:float,goal:float,heading:float)->void:
	var before:=clerk.position.x
	clerk.position.x=move_toward(before,goal,dt*1.49)
	var speed:=absf(clerk.position.x-before)/maxf(.0001,dt)
	clerk.rotation.y=rotate_toward(clerk.rotation.y,heading,dt*4.8)
	g.art.animate(clerk,.41 if speed>.148 else .0,speed)

func window_step(city:Node3D)->void:
	if not displayed:return
	var dt:=clampf(g.game_time-time,.0,.12)
	time=g.game_time
	if dt<=.0:return
	var minutes:=int(city.clock_minutes)
	var busy:=minutes>=423 and minutes<582 or minutes>=682 and minutes<856 or minutes>=1045 and minutes<1235
	phase=fposmod(phase+dt*(1.09 if busy else .71),14.)
	_stage(dt,false)
	if tumble.visible and city.window_spill.supply.y>.1 and (minutes>=325 and minutes<1380):
		loads(dt)

func serve(dt:float)->void:
	if displayed or not clerk or not clerk.is_visible_in_tree() or dt<=.0:return
	var offset:=clerk.position.x-REGISTER.x
	var heading:=PI+signf(offset)*smoothstep(.051,.54,absf(offset))*1.57
	_walk(dt,REGISTER.x,heading)
	if tumble.visible and g.city.window_spill.supply.y>.1:loads(dt)

func loads(dt:float)->void:
	var i:=0
	for drum:Node3D in tumble.get_children():
		drum.rotate_object_local(Vector3.BACK,dt*(2.18+.49*(i%3))*(1. if i%2 else -1.))
		i+=1
