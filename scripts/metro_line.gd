extends RefCounted

# Each train shuttles on its own right of way. Route coordinates run
# from north to south or west to east and are always measured in metres.
const ROWS:=[
	[-460.,-276.,-69.,69.,230.,391.],
	[-138.,-23.,92.,230.]
]
const PLACES:=[
	["North Beach","Draft Hill","Junction","Buns Square","Sunset Park","Breezy Pines"],
	["West End","Junction","City Hall","Riverfront"]
]
const TITLES:=["A   /   WINDWARD","B   /   CROSSTOWN"]
const HUB:=[2,1]
const PAINT:=[Color("05938d"),Color("e25526")]
const TRIM:=[Color("58f3d3"),Color("ffce63")]
const HEIGHT:=[9.463,15.834]
const DWELL:=8.48
const LEAF_X:=1.504
const OPEN_TIME:=.736
const CLOSE_TIME:=1.08
const CRUISE:=15.43
const PULL:=3.151
const LENGTH:=10.81
var id:=0
var base:=Transform3D.IDENTITY
var car:Node3D
var stations:Array[Dictionary]=[]
var doors:Array[Node3D]=[]
var displays:Array[Label3D]=[]
var ends:Array[MeshInstance3D]=[]
var lamps:Array[SpotLight3D]=[]
var head:Material
var tail:Material
var last:=0
var direction:=1
var target:=1
var at:=.0
var speed:=.0
var running:=false
var elapsed:=.0
var opening:=.0
var duration:=.0
var limit:=.0
var ramp:=.0
var dwell_time:=DWELL
var hold:=.0

func _init(route:int)->void:
	id=route
	base=Transform3D(Basis.IDENTITY,Vector3(-23.,HEIGHT[0],0)) if route==0 else Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0.,HEIGHT[1],-69.))
	reset(HUB[id],1)

func reset(index:int,way:int)->void:
	last=index
	direction=way
	at=ROWS[id][index]
	speed=.0
	running=false
	elapsed=.0
	dwell_time=DWELL
	hold=.0
	opening=.0
	if last==0:direction=1
	elif last==ROWS[id].size()-1:direction=-1
	target=last+direction
	var gap:=absf(ROWS[id][target]-at)
	limit=minf(CRUISE,sqrt(gap*PULL))
	update_displays()
	ramp=limit/PULL
	duration=gap/limit+ramp
	_pose()

func update_displays()->void:
	for j in ends.size():
		var forward:=direction==2*j-1
		ends[j].material_override=head if forward else tail
		lamps[j].visible=forward
	var destination:=("A   " if id==0 else "B   ")+terminal().to_upper()
	for display in displays:
		if display.text!=destination:display.text=destination

func terminal()->String:
	return PLACES[id][-1 if direction>0 else 0]

func current()->String:
	return PLACES[id][target if running else last]

func time_left()->float:
	return maxf(.0,(duration if running else dwell_time)-elapsed)

func docked(stop:int)->bool:
	return not running and last==stop and opening>.91

func _pose()->void:
	frame_train(at,opening)

# The radio premiere stages the train on its real line without consuming
# service time or changing arrival boards, door state or ticket progress.
func frame_train(distance:float,doors_open:float)->void:
	if not car:return
	car.transform=base.translated_local(Vector3.BACK*distance)
	var edge:float=stations[last].side if stations.size()>last else .0
	for i in doors.size():
		var door:=doors[i]
		var slide:=doors_open if door.position.x*edge>.0 else .0
		# Plug doors lift clear of the stainless trim before travelling
		# along the body. Keep both phases within the existing dwell time.
		door.position.x=signf(door.position.x)*(LEAF_X+.074*smoothstep(.0,.139,slide))
		var travel:=maxf(.0,(slide-.139)/.861)
		door.position.z=door.get_meta("closed")+travel*(.829 if i%2 else -.829)

func _travel()->void:
	var e:=minf(ramp,minf(duration-elapsed,elapsed))
	speed=PULL*e
	if elapsed<ramp:at=ROWS[id][last]+direction*.5*speed*e
	elif elapsed>duration-ramp:at=ROWS[id][target]-direction*.5*speed*e
	else:at=ROWS[id][last]+direction*limit*(elapsed-ramp*.5)

func advance(dt:float)->void:
	while dt>.000001:
		if running:
			var delta:=minf(dt,duration-elapsed)
			elapsed+=delta
			dt-=delta
			if elapsed>=duration-.00001:reset(target,direction)
			else:_travel()
		else:
			var delta:=minf(dt,dwell_time-elapsed)
			elapsed+=delta
			dt-=delta
			if hold>.0 and elapsed>=dwell_time-CLOSE_TIME-.18:
				var extend:=minf(hold,delta)
				hold-=extend
				elapsed-=extend
			opening=smoothstep(.073,OPEN_TIME,elapsed)*smoothstep(.11,CLOSE_TIME,dwell_time-elapsed)
			if elapsed>=dwell_time-.00001:
				elapsed=.0
				running=true
				opening=.0
	_pose()

func board_time(stop:int)->float:
	if docked(stop):return .0
	var ghost:=get_script().new(id) as RefCounted
	ghost.reset(last,direction)
	ghost.dwell_time=dwell_time
	ghost.hold=hold
	ghost.running=running
	ghost.elapsed=elapsed
	var wait:=.0
	for i in 4*ROWS[id].size()+2:
		if not ghost.running and ghost.last==stop and ghost.elapsed<=OPEN_TIME:return wait+OPEN_TIME-ghost.elapsed
		var t:float=ghost.time_left()
		wait+=t
		ghost.advance(t+.00001)
	return wait

# Only used below the black lift transition when someone explicitly
# skips a wait. The approaching train still brakes normally at the stop.
func arrive_shortly(stop:int,way:int)->void:
	if stop==0:way=-1
	if stop==ROWS[id].size()-1:way=1
	reset(stop-way,way)
	advance(DWELL+duration-3.205)
