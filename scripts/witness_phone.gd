extends "res://scripts/character_mesh.gd"

# One shared surface. +Z is the back of the case. Design dimensions in mm.
static var phone:ArrayMesh

func _ring(at:Vector3, half:Vector2, radius:float, tint:Color, bevel:float)->void:
	for corner in 4:
		var center:=(half-Vector2.ONE*radius)*Vector2(1. if corner in [0,3] else -1.,1. if corner<2 else -1.)
		for step in 4:
			var out:=Vector2.from_angle((corner+step/3.)*PI*.5)
			var p:=center+radius*out
			positions.append((at+Vector3(p.x,p.y,0.))*.001)
			normals.append(Vector3(out.x,out.y,bevel).normalized())
			colors.append(tint)
			styles.append(Vector2.ZERO)
			radial.append(out)

func _panel(at:Vector3, half:Vector2, radius:float, tint:Color, depth:=.0)->void:
	var start:=positions.size()
	var front:=at.z>0.
	if depth>0.:
		_ring(at-Vector3.BACK*depth,half,radius,tint,-.48)
		_ring(at,half,radius,tint,.48)
		for i in 16:
			var a:=start+i
			var b:=start+(i+1)%16
			triangles.append_array(PackedInt32Array([a,a+16,b,b,a+16,b+16]))
		start+=32
	_ring(at,half,radius,tint,1000. if front else -1000.)
	for i in range(1,15):
		triangles.append_array(PackedInt32Array([start,start+i+int(front),start+i+int(not front)]))

func _build()->ArrayMesh:
	_panel(Vector3(0,0,4.9),Vector2(38,78),10.,Color("75a8b4"),9.8)
	# Two small polished volume keys on the exposed rail.
	for y in [13.,34.]:
		sweep([Vector3(.0379,(y-8.)*.001,.0),Vector3(.038,(y-7.)*.001,.0),
			Vector3(.038,(y+7.)*.001,.0),Vector3(.0379,(y+8.)*.001,.0)],
			[.0001,.00145,.00145,.0001],Color("4b6473"),.0,METAL,8)
	_panel(Vector3(0,0,5.),Vector2(36.7,76.7),9.,Color("137180"))
	_panel(Vector3(0,0,-5.),Vector2(37.4,77.4),9.4,Color("0c141d"))
	_panel(Vector3(0,0,-5.1),Vector2(35,75),7.4,Color("14546f"))
	_panel(Vector3(0,69,-5.2),Vector2(10,2.2),2.,Color("081521"))
	_panel(Vector3(0,-52,-5.2),Vector2.ONE*9.,9.,Color("ef7155"))
	for x in 7:
		var h:=2.+sin(.6+x*1.23)*2.+float(x%2)*3.
		_panel(Vector3(x*5.-15.,26,-5.2),Vector2(1.22,h),1.2,Color("9fe6ed"))
	_panel(Vector3(15,54,6.5),Vector2(18,19),7.,Color("095264"),1.6)
	for point:Vector2 in [Vector2(23,64),Vector2(23,45),Vector2(7,54)]:
		var lens:=Vector3(point.x,point.y,7.8)
		_panel(lens,Vector2.ONE*8.,8.,Color("b2cbdb"),1.3)
		_panel(lens+Vector3.BACK*.1,Vector2.ONE*6.9,6.9,Color("0a121e"))
		_panel(lens+Vector3.BACK*.19,Vector2.ONE*4.3,4.3,Color("293152"))
		_panel(lens+Vector3.BACK*.28,Vector2.ONE*2.65,2.65,Color("0b1324"))
		_panel(lens+Vector3(-2,3,.37),Vector2.ONE*1.45,1.45,Color("a1bdde"))
	_panel(Vector3(7.,66.,6.7),Vector2.ONE*3.9,3.9,Color("fff7db"))
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.metallic=.23
	material.roughness=.27
	var mesh:=bake()
	mesh.surface_set_material(0,material)
	return mesh

static func shared()->ArrayMesh:
	if not phone:phone=new()._build()
	return phone
