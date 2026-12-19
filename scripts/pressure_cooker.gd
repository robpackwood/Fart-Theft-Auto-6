extends RefCounted

# A shift has three services. Openings are scheduled in seconds, so
# the serving order and the width of each window survive frame loss.
enum { READY, WORK, BREAK, FINISH }
const SERVINGS := [6,8,10]
const INTERVAL := [1.23,.926,.647]
const WARMUP := [1.78,1.31,1.067]
const OPEN := .58
const PERFECT := .83
const WIDTH := .081
const CAP := 3
const HITS := 24
const TRAIL := .58
var state:=READY
var level:=0
var solved:=0
var points:=0
var combo:=0
var longest:=0
var misses:=0
var perfect:=0
var time:=0.
var wait:=0.
var issued:=0
var remaining:=0
var won:=false
var fresh:=false
var paid:=0
var rounds:=0
var rng:=RandomNumberGenerator.new()
var recent:=-1
var course:=[-1,-1,-1]
var fire:=[0.,0.,0.]
var heat:=[0.,0.,0.]
var timeout:=[0.,0.,0.]
var power:=[0.,0.,0.]
var label:=["","",""]
var voice:=[&"",&"",&""]
var early:=0
var prep:=0.
var queue:=PackedInt32Array()

func reset()->void:
	state=READY
	level=0
	solved=0
	points=0
	combo=0
	longest=0
	misses=0
	perfect=0
	early=0
	time=0.
	paid=0
	won=false
	fresh=false
	wait=0.
	recent=-1
	issued=0
	remaining=HITS
	_clear()

func _clear()->void:
	course.fill(-1)
	heat.fill(.0)
	timeout.fill(.0)
	power.fill(.0)
	label.fill("")
	voice.fill(&"")

func start(stage:=0,tally:Array=[])->void:
	reset()
	if stage in [1,2] and tally.size()==7:
		level=stage
		solved=tally[0]
		points=tally[1]
		combo=tally[2]
		longest=tally[3]
		misses=tally[4]
		perfect=tally[5]
		early=tally[6]
		remaining=HITS-solved-misses
	rounds+=1
	_next()

func _next()->void:
	_clear()
	state=WORK
	issued=0
	wait=.32
	prep=time
	# Leave enough time for a pot to vent even if it misses. Change
	# direction by alternating the first two pots after a short break.
	var first:=rng.randi_range(0,2)
	var dir:=1 if (rng.randi()&1)!=0 else -1
	queue.resize(SERVINGS[level])
	for j in queue.size():
		if j==0:queue[j]=first
		elif j==1:queue[j]=posmod(first+dir,3)
		elif rng.randf()<.26:queue[j]=queue[j-2]
		else:queue[j]=3-queue[j-1]-queue[j-2]

func ready(i:int)->bool:
	return state==WORK and course[i]>=0 and heat[i]>=OPEN

func strike(i:int)->bool:
	if i<0 or i>2 or state!=WORK or timeout[i]>.0:return false
	if not ready(i):
		if time-prep<.19:return false
		combo=0
		early+=1
		label[i]="TOO SOON"
		timeout[i]=.27
		voice[i]=&"pip"
		return false
	var exact:=absf(heat[i]-PERFECT)<=WIDTH
	combo+=1
	longest=maxi(longest,combo)
	solved+=1
	if exact:perfect+=1
	var value:=(150 if exact else 100)+10*mini(10,combo-1)
	points+=value
	label[i]=("PERFECT  " if exact else "SERVED  ")+"+%d"%value
	power[i]=.56 if exact else .31
	var sounds:=[[&"molar",&"apology",&"sousaphone"],[&"zipper",&"elevator",&"hiccups"],[&"lovebird",&"plumbing",&"chair"]]
	voice[i]=sounds[i][2 if exact else (solved>>1)%2]
	_resolve(i)
	return true

func _spill(i:int)->void:
	combo=0
	misses+=1
	label[i]="LID BLOWN!"
	power[i]=1.
	voice[i]=[&"backfire",&"rocket",&"deflate"][misses-1]
	_resolve(i)

func _resolve(i:int)->void:
	recent=i
	remaining-=1
	timeout[i]=TRAIL
	course[i]=-1
	heat[i]=.0
	if misses==CAP or remaining==0:
		won=misses<CAP
		state=FINISH
		wait=1.14
	elif issued==queue.size() and course.max()<0:
		state=BREAK
		wait=1.68

func step(dt:float)->void:
	time+=dt
	for i in 3:
		timeout[i]=maxf(.0,timeout[i]-dt)
		if timeout[i]<=0.:
			power[i]=.0
			label[i]=""
	wait-=dt
	if state==BREAK and wait<=.0:
		level+=1
		_next()
	if state!=WORK:return
	if issued<queue.size() and wait<=.0:
		var i:=queue[issued]
		if course[i]<0 and power[i]<=.0:
			# Never apply a backlog of heat to a pot still in midair.
			fire[i]=time+maxf(wait,-dt)
			course[i]=issued
			issued+=1
			wait=maxf(wait,-dt)+INTERVAL[level]*rng.randf_range(.914,1.034)
	for i in 3:
		if course[i]<0:continue
		heat[i]=minf(1.,(time-fire[i])*OPEN/WARMUP[level])
		if heat[i]>=1.:
			_spill(i)
			if state!=WORK:break
