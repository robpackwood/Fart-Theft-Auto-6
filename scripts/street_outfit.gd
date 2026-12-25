extends RefCounted

# One fitting per ambient walker. None of these choices consume the game's
# random stream or reroll when the island crowd pool reuses a skeleton.
const PALETTE := [
	"3a5460","873f36","ae9071","457165","744f54","e3ceb1","584739","454f72",
	"be7345","5a6848","407588","533e49","855244","87a49e","283d4d","c08789",
	"8f846c","6b727a","8b6e44","424440","9c4249","5c788c","877295"
]
# Three patterns per size. Share the fitted geometry while varying the
# cloth and print independently. The six cuts follow CitizenTailor.pattern.
const RACK := [Vector3i(3,1,0),Vector3i(2,3,4),Vector3i(0,3,5),Vector3i(1,2,4),Vector3i(5,1,2)]

static func body(id:int)->int:
	return posmod(id*3+id/7,5)-2

var kind:int
var fabric:int
var trousers:int
var swatch:Color
var transfer:int

func _init(id:int)->void:
	var pick:=RandomNumberGenerator.new()
	pick.seed=19611+7919*id
	kind=RACK[body(id)+2][posmod(id*431,997)%3]
	fabric=pick.randi_range(0,3)
	trousers=pick.randi_range(0,3)
	swatch=Color(PALETTE[pick.randi_range(0,PALETTE.size()-1)])
	transfer=maxi(-1,pick.randi_range(-6,11))

func cloth(district:Color)->Color:
	return swatch.lerp(district,.127)
