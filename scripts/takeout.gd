extends "res://scripts/character_mesh.gd"

# The printed check, folded seams, rolled lid and tag share one surface.
const RED := Color("d8312e")
const FOIL := Color("ffd190")
const CREAM := Color("fff3d9")
const EDGE := Color("dcba8c")
const SEAL := Color("ab2430")
var stamped:=true

func _panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color) -> void:
	var n := (b-a).cross(d-a).normalized()
	var offset := positions.size()
	for at:Vector3 in [a,b,c,d]:
		positions.append(at)
		normals.append(n)
		colors.append(tint)
		styles.append(Vector2.ZERO)
		radial.append(Vector2.ZERO)
	if stamped and d.y-a.y>.14 and a.distance_to(b)>.17:
		# One upright stamp per broad panel. The offset excludes handles.
		var uv := [Vector2(2.,1.),Vector2(3.,1.),Vector2(3.,0.),Vector2(2.,0.)]
		for j in 4:styles[offset+j]=uv[j]
	triangles.append_array(PackedInt32Array([offset,offset+2,offset+1,offset,offset+3,offset+2]))

func _edge(y:float,w:float,d:float) -> Array[Vector3]:
	const R := .009
	return [Vector3(-w+R,y,d),Vector3(w-R,y,d),Vector3(w,y,d-R),Vector3(w,y,-d+R),
		Vector3(w-R,y,-d),Vector3(-w+R,y,-d),Vector3(-w,y,-d+R),Vector3(-w,y,d-R)]

func _band(bottom:Array[Vector3],top:Array[Vector3],paint:Color,check:=0) -> Array[Vector3]:
	for i in 8:
		var a := bottom[i]
		var b := bottom[(i+1)%8]
		var c := top[(i+1)%8]
		var d := top[i]
		var count := (14 if i%4==0 else 10) if check and not i%2 else 1
		for j in count:
			var t := float(j)/count
			var u := float(j+1)/count
			var tint := paint if not check or (j+check)%2 else RED
			_panel(a.lerp(b,t),a.lerp(b,u),d.lerp(c,u),d.lerp(c,t),tint)
	return top

func _top(edge:Array[Vector3],paint:Color,invert:=false) -> void:
	if invert:edge.reverse()
	_panel(edge[0],edge[1],edge[4],edge[5],paint)
	_panel(edge[1],edge[2],edge[3],edge[4],paint)
	_panel(edge[5],edge[6],edge[7],edge[0],paint)

func carton(restaurant:=true) -> MeshInstance3D:
	stamped=restaurant
	var lip := _edge(-.131,.149,.10)
	_top(lip,EDGE,true)
	lip = _band(lip,_edge(-.126,.154,.106),SEAL)
	lip = _band(lip,_edge(-.109,.155,.107),RED)
	lip = _band(lip,_edge(-.089,.156,.108),CREAM,1)
	lip = _band(lip,_edge(-.069,.157,.109),CREAM,2)
	lip = _band(lip,_edge(-.064,.158,.11),SEAL)
	lip = _band(lip,_edge(.1,.171,.123),CREAM)
	lip = _band(lip,_edge(.109,.172,.124),EDGE)
	lip = _band(lip,_edge(.111,.179,.131),SEAL)
	lip = _band(lip,_edge(.137,.179,.131),RED)
	lip = _band(lip,_edge(.139,.176,.128),FOIL)
	lip = _band(lip,_edge(.144,.161,.113),RED)
	_top(lip,SEAL)
	for direction:float in [-1.,1.]:
		var ribbon := []
		var radii := []
		for i in 25:
			var t := PI*float(i)/24.
			ribbon.append(Vector3(-cos(t)*.103,.14+.096*pow(sin(t),.52),direction*(.054-.043*sin(t))))
			radii.append(.007+.004*smoothstep(.86,.95,sin(t)))
		sweep(ribbon,radii,FOIL,0.,0,9)
		for x:float in [-.103,.103]:
			oval(Vector3(x,.145,.054*direction),Vector3(.022,.005,.019),EDGE)
	for z:float in [-.079,.079]:
		_panel(Vector3(-.16,.145,z+.012),Vector3(.16,.145,z+.012),Vector3(.16,.145,z-.012),Vector3(-.16,.145,z-.012),RED)
	var material := ShaderMaterial.new()
	material.shader=preload("res://scripts/carton.gdshader")
	if stamped:material.set_shader_parameter("stamp",preload("res://assets/dutch_stamp.res"))
	material.set_shader_parameter("paper",preload("res://scripts/material_grain.gd").grain())
	var model := MeshInstance3D.new()
	model.name = "CurbsideSpecial"
	model.mesh = bake()
	model.material_override = material
	return model
