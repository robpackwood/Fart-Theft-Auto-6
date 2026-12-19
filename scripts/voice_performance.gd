extends RefCounted

# One character per 25 ms of the take. Uppercase vowels carry stress.
# These are the timings of the recorded sounds, including breathing room
# and stops. They stay aligned even when the caption uses different spelling.
const ROOT := "res://assets/speech/locals/"
const SHAPES := {
	"-": Vector4.ZERO, "a": Vector4(.56,.08,.23,.28),
	"e": Vector4(.28,.05,.22,.14), "i": Vector4(.25,.01,.74,.2),
	"o": Vector4(.43,.9,.01,.36), "u": Vector4(.21,.95,.0,.2),
	"r": Vector4(.132,.64,.01,.12), "n": Vector4(.13,.05,.17,.11),
	"s": Vector4(.093,.07,.46,.08), "v": Vector4(.056,.0,.36,.11)
}
var frames := PackedVector4Array()
var sheets:Dictionary[String,Resource]={}

func _cue(role:String, key:String) -> String:
	if not sheets.has(role):
		var path := ROOT + role + ".tres"
		if not ResourceLoader.exists(path):return ""
		sheets[role]=load(path)
	var sheet:Resource=sheets[role]
	return sheet.get_meta("cues").get(key,"") if sheet else ""

func read(role:String, key:String) -> void:
	decode(_cue(role,key))

# Check a forthcoming line without loading audio or replacing a live pose.
func seconds(role:String, words:String) -> float:
	var timing:=_cue(role,words.md5_text().left(12))
	return maxi(0,timing.length()-1)/40.

func decode(timing:String)->void:
	frames.clear()
	for symbol in timing:
		var shape:String = symbol.to_lower()
		var pose:Vector4 = SHAPES.get(shape,Vector4.ZERO)
		if shape!=symbol:
			pose.x*=1.19
			pose.w*=1.8
		frames.append(pose)

func sample(seconds:float) -> Vector4:
	var at:=maxf(0.,seconds*40.)
	var i:=floori(at)
	if i+1>=frames.size():return Vector4.ZERO
	var a:=frames[maxi(i-1,0)]
	var b:=frames[i]
	var c:=frames[i+1]
	var d:=frames[mini(i+2,frames.size()-1)]
	return (.19*a+.62*b+.19*c).lerp(.19*b+.62*c+.19*d,at-i)
