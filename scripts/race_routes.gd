extends RefCounted

# The coordinates are physical intersections on the island. Bridge decks
# and sweeping connectors share the same centre line as the road renderer.
const Streets:=preload("res://scripts/avenues.gd")
const EVENTS:={
	"express":{
		"grid":"DELI ROW", "end":"THE DUTCH OVEN", "player":8, "opponents":[5],
		"rivals":["PIP"], "driver":"PIP PRINT", "cap":[17.5],
		"paint":["13ae9c","ff5935"], "lights":"day",
		"intro":"First to the kitchen gets the printer’s carbon copy.",
		"win":"The print shop gave us the invoice. Three signatures. Dot knows all three.",
		"fail":"Pip got there first. Good thing the printer does reprints."
	},
	"dock":{
		"grid":"PIER NINE", "end":"PU PAY", "player":5, "opponents":[6,8],
		"rivals":["SID","PIP"], "driver":"SID P. HONK", "cap":[20.4,19.6],
		"paint":["ffc637","e3464d","0da68c"], "lights":"rain",
		"intro":"Beat Sid to the meter before he feeds the invoice to the shredder.",
		"win":"Your next fart is already on Thursday’s invoice.",
		"fail":"Sid shredded the evidence. His glove box is full of duplicates."
	},
	"final":{
		"grid":"PORT PUFF", "end":"THE DRAFT", "player":1, "opponents":[2,5],
		"rivals":["SID","PIP"], "driver":"THE REPO CREW", "cap":[24.5,22.6],
		"paint":["bb54ff","fa462a","ffd957"], "lights":"sunset",
		"intro":"Get to the studio before the repo crew to keep the generator.",
		"win":"The studio has power. The microphone is all yours.",
		"fail":"They took the generator. Len’s pedalling a bike to keep us on air."
	}
}

static func course(id:String)->PackedVector2Array:
	var path:=PackedVector2Array()
	match id:
		"express":
			path.append(Vector2(108.,115.))
			_curve(path,0)
			path.append_array(PackedVector2Array([Vector2(437,207),Vector2(437,69),Vector2(69,69),Vector2(69,-23),Vector2(34,-23)]))
		"dock":
			path.append_array(PackedVector2Array([Vector2(-415,-69),Vector2(-529,-69),Vector2(-529,-207)]))
			_curve(path,3,true)
			path.append_array(PackedVector2Array([Vector2(-115,-115),Vector2(-115,0),Vector2(38,0)]))
		"final":
			path.append_array(PackedVector2Array([Vector2(-415,-69),Vector2(-529,-69),Vector2(-529,299)]))
			_curve(path,2,true)
			path.append_array(PackedVector2Array([Vector2(-115,161),Vector2(-115,115)]))
			_curve(path,0)
			path.append_array(PackedVector2Array([Vector2(437,207),Vector2(437,-299)]))
			_curve(path,1,true)
			path.append_array(PackedVector2Array([Vector2(161,-115),Vector2(0,-115),Vector2(0,-89)]))
	return path

static func _curve(path:PackedVector2Array,id:int,reverse:=false)->void:
	for j in 41:
		path.append(Streets.at(id,(40-j if reverse else j)/40.))
