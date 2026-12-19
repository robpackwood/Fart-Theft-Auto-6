extends RefCounted

# The 32-bar master and the chart use the same clock. One cell is a
# quarter-note, including the gaps for the announcer and the horn fills.
const STEP:=.48
const LEAD:=8
const BREAK:=104
const ANSWER:=112
const OUTRO:=120
const LENGTH:=128
const LANES:="FHB"
const DEFAULT:="FFHHFFHF"
const CHART:=[
	"F-F-H-H-","F-F-H-F-","FF--H-H-","F-F-HF--",
	"B-B-F-H-","H-F-B-B-","FB--H-F-","H--BB-F-",
	"F-B-H-B-","HH--F-B-","B-F-FH--","FF-HB---"
]
const COUNT:=48
const GOAL:=27
const WINDOW:=.38
const GREAT:=.161
const SOLO_PITCH:=[0,1,2,3,1,1,0,3]
var notes:=PackedVector2Array()
var results:=PackedInt32Array()
var cursor:=0
var hits:=0
var perfect:=0
var misses:=0
var streak:=0
var longest:=0
var points:=0
var beat:=.0
var assist:=false
var feedback:=""
var feedback_time:=-100.
var phrase:="--------"
var penalty:=-100.

func _init()->void:
	var pos:=LEAD
	for rhythm:String in CHART:
		for symbol in rhythm:
			if symbol!="-":notes.append(Vector2(pos,LANES.find(symbol)))
			pos+=1
	assert(pos==BREAK and notes.size()==COUNT)
	reset()

func reset(help:=false)->void:
	beat=.0
	assist=help
	results.resize(notes.size())
	results.fill(0)
	cursor=0
	hits=0
	perfect=0
	misses=0
	streak=0
	longest=0
	points=0
	feedback=""
	feedback_time=-100.
	penalty=-100.
	phrase="--------"

func window()->float:return .48 if assist else WINDOW
func goal()->int:return 19 if assist else GOAL
func passed()->bool:return hits>=goal()

func _post(note:String,_lane:int)->void:
	feedback=note
	feedback_time=beat

func update(at:float)->void:
	beat=maxf(beat,at)
	while cursor<notes.size() and beat>notes[cursor].x+window():
		_missed()
	if beat>=ANSWER and phrase=="--------":phrase=DEFAULT

func _missed()->void:
	results[cursor]=-1
	streak=0
	misses+=1
	_post("MISSED",int(notes[cursor].y))
	cursor+=1

func hit(lane:int)->bool:
	if lane<0 or lane>2:return false
	if beat>=BREAK-.49 and beat<ANSWER-.49:
		var at:=clampi(roundi(beat)-BREAK,0,7)
		phrase[at]=LANES[lane]
		_post("DUBBED",lane)
		return true
	if beat<LEAD-.5 or beat>BREAK-.5 or cursor>=notes.size():return false
	var error:=beat-notes[cursor].x
	if absf(error)>window():
		if beat-penalty>.34:
			penalty=beat
			streak=0
			_post("EARLY" if error<0. else "LATE",lane)
		return false
	if lane!=int(notes[cursor].y):
		_missed()
		_post("WRONG PAD",lane)
		return false
	var bull:=absf(error)<=GREAT
	hits+=1
	streak+=1
	longest=maxi(longest,streak)
	if bull:perfect+=1
	points+=(130 if bull else 90)+mini(streak-1,8)*5
	results[cursor]=2 if bull else 1
	cursor+=1
	_post("PERFECT" if bull else "ON BEAT",lane)
	return true

func pitch(lane:int)->int:
	if beat>=BREAK-.5:return SOLO_PITCH[posmod(roundi(beat)-BREAK,8)]
	if lane==2:return posmod(roundi(beat*.5),4)
	var group:=maxi(0,floori((beat-LEAD)/4.))
	return [0,1,0,3,0,1,2,3][group%8]

func summary()->Dictionary:
	# Keep each successful performance as 48 bits. Wrong notes and
	# missed beats become rests on the broadcast, just like the solo.
	var pattern:=0
	for i in results.size():
		if results[i]>0:pattern|=(1<<i)
	return {"pattern":pattern,"phrase":phrase if phrase!="--------" else DEFAULT,"hits":hits,"perfect":perfect,
		"points":points,"streak":longest,"assist":assist}

static func valid(raw:Variant)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if not raw.get("phrase") is String or raw.phrase.length()!=8 or raw.phrase=="--------":return false
	for symbol in raw.phrase:
		if symbol not in "FHB-":return false
	for field in ["hits","perfect","points","streak"]:
		if not raw.get(field) is int or raw[field]<0:return false
	if raw.has("pattern"):
		var mask:Variant=raw.pattern
		if not mask is int or mask<0 or mask>=(1<<COUNT):return false
		var total:=0
		for i in COUNT:total+=(mask>>i)&1
		if total!=raw.hits:return false
	if not raw.get("assist") is bool or raw.points>COUNT*170:return false
	return raw.hits<=COUNT and raw.streak<=raw.hits and raw.perfect<=raw.hits and raw.hits>=(19 if raw.assist else GOAL)
