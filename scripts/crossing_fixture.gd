extends RefCounted

# A single indexed surface for both sides of each signal, the pole and
# the pedestrian display. UV2.x assigns a fixture function to each face.
const STEEL := Color("596566")
const GRAPHITE := Color("292e33")
const INK := Color("11181b")
const BRASS := Color("e1a832")
const EDGE := Color("969b96")
const GLASS := [Color("32f390"), Color("ffbb30"), Color("ff372d")]
const UV := [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT]
const QUAD := [0,1,2,2,3,0]

var _mesh: SurfaceTool
var _index := 0
var _turn := Basis.IDENTITY

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, channel := 0) -> void:
	var corners := [a,b,c,d]
	_mesh.set_normal(_turn * (c-a).cross(b-a).normalized())
	_mesh.set_color(tint)
	_mesh.set_uv2(Vector2(channel,0))
	for i in 4:
		_mesh.set_uv(UV[i])
		_mesh.add_vertex(_turn * corners[i])
	for i in QUAD:
		_mesh.add_index(_index + i)
	_index += 4

func _box(at: Vector3, size: Vector3, tint: Color, channel := 0) -> void:
	var x := Vector3.RIGHT * size.x * 0.5
	var y := Vector3.UP * size.y * 0.5
	var z := Vector3.BACK * size.z * 0.5
	for s: float in [-1.0,1.0]:
		var p := at + z*s
		_face(p-x*s-y, p-x*s+y, p+x*s+y, p+x*s-y, tint, channel)
		p = at + x*s
		_face(p+z*s-y, p+z*s+y, p-z*s+y, p-z*s-y, tint, channel)
		p = at + y*s
		_face(p-x-z*s, p-x+z*s, p+x+z*s, p+x-z*s, tint, channel)

func _pole(lower: float, upper: float, bottom: float, top: float, color: Color) -> void:
	for i in 12:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU*i/12.0)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU*(i+1)/12.0)
		_face(Vector3.UP*lower+a*bottom,Vector3.UP*upper+a*top,
			Vector3.UP*upper+b*top,Vector3.UP*lower+b*bottom,color)

func _hood(y: float, row: int) -> void:
	var center := Vector3(0,y,0.119)
	var x := Vector3.RIGHT*0.103
	var h := Vector3.UP*0.103
	_face(center-x-h,center-x+h,center+x+h,center+x-h,GLASS[row],row+1)
	for i in range(-1,9):
		var a := Vector3.RIGHT.rotated(Vector3.BACK, PI*i/8.0)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, PI*(i+1)/8.0)
		var u := center + a*0.103
		var v := center + b*0.103
		var lip_a := Vector3.BACK*(0.070+0.056*a.y)
		var lip_b := Vector3.BACK*(0.070+0.056*b.y)
		_face(u,v,v+lip_b,u+lip_a,GRAPHITE)
		_face(u+lip_a,v+lip_b,v+lip_b+b*0.006,u+lip_a+a*0.006,EDGE)
		_face(u+a*0.006,u+lip_a+a*0.006,v+lip_b+b*0.006,v+b*0.006,INK)

func build(axis: int) -> Mesh:
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_index = 0
	_turn = Basis.IDENTITY
	_pole(0.17,0.31,0.097,0.075,GRAPHITE)
	_pole(0.31,0.35,0.075,0.059,EDGE)
	_pole(0.35,2.44,0.059,0.051,STEEL)
	_pole(2.27,2.36,0.064,0.064,EDGE)
	_box(Vector3(0,0.168,0),Vector3(0.31,0.034,0.31),Color.WHITE,4)
	if axis == 0:
		_box(Vector3(0,3.26,0),Vector3(0.092,0.25,0.092),STEEL)
		_box(Vector3(-0.43,3.36,0),Vector3(0.91,0.073,0.082),STEEL)
		_box(Vector3(-0.89,3.33,0),Vector3(0.36,0.082,0.215),GRAPHITE)
		_box(Vector3(-0.89,3.28,0),Vector3(0.32,0.025,0.18),Color("ffdc91"),5)
	# The signal head faces along the lanes. The walking display faces
	# the inside corner and remains on the original angled label frame.
	_turn = Basis(Vector3.UP, -PI*0.25 if axis == 0 else PI*0.75)
	_box(Vector3(0,2.02,0.02),Vector3(0.57,0.40,0.21),BRASS)
	_box(Vector3(0,2.02,0.11),Vector3(0.535,0.37,0.04),GRAPHITE)
	_box(Vector3(0,2.02,0.13),Vector3(0.51,0.34,0.016),INK,6)
	_box(Vector3(0,2.211,0.163),Vector3(0.563,0.012,0.115),GRAPHITE)
	_turn = Basis(Vector3.UP, PI*0.5)
	_box(Vector3(0,2.77,0),Vector3(0.312,0.79,0.196),STEEL)
	for s: float in [-1.,1.]:
		_turn = Basis(Vector3.UP, s*PI*0.5)
		_box(Vector3(0,2.77,0.102),Vector3(0.302,0.78,0.014),BRASS)
		_box(Vector3(0,2.77,0.113),Vector3(0.269,0.75,0.010),GRAPHITE)
		for row in 3:
			_hood(2.53+row*0.24,row)
	return _mesh.commit()
