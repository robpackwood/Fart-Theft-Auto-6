extends RefCounted

# Keep the tire, rotating ventilated disc, hat and vents. Replace only the
# wheel casting. Each variant shares one mesh per side, front and rear.
const LIP:=Color("b4bfce")
const BLACK:=Color("1b2130")
const DARK:=Color("373e48")
const GUN:=Color("666d7a")
const SATIN:=Color("828e9d")
const BRONZE:=Color("aa8260")
const SLATE:=Color("454d58")
var cache:Dictionary={}
var casting:=ShaderMaterial.new()
var mesh:SurfaceTool
var dir:=1.

func _init()->void:
	casting.shader=preload("res://scripts/rim.gdshader")
	casting.resource_name="casting"

func build(donor:Mesh,id:int,side:float)->Mesh:
	if id in [0,3,4]:return donor
	var key:=id+(10 if side>0. else 0)
	if cache.has(key):return cache[key]
	dir=signf(side)
	mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var utility:bool=id in [6,9]
	var vane:bool=id in [7,8]
	var black:bool=id in [1,6,8,9]
	var color:Color=[LIP,GUN,BRONZE,DARK,DARK,LIP,SLATE,SATIN,LIP,GUN][id]
	var reach:=.176 if utility else .201
	var count:int=[5,5,10,0,0,5,6,5,4,8][id]
	# Bead seat, barrel, lathed chamfer and a conical centre cap.
	_ring(-.085,.196,.087,.196,DARK)
	_ring(.088,.222,.104,.212,SLATE if utility else SATIN)
	_ring(.104,.212,.106,.205,BLACK if black else LIP)
	_ring(.106,.205,.096,reach,BLACK if black else GUN)
	_ring(.096,reach,.085,reach-.006,SLATE)
	_ring(.061,.052,.098,.067,DARK)
	_ring(.098,.067,.112,.043,color)
	_ring(.112,.043,.116,.031,LIP if not utility else SATIN)
	_ring(.116,.031,.117,0.,BLACK)
	for i in count:
		var r:=TAU*i/count
		var stride:=TAU/count
		if vane:
			_spoke(r,.061,reach,.337,stride*.426,.225,DARK)
			_spoke(r-.19,.082,reach,.095,stride*.24,.205,color,.005)
		elif utility:
			_spoke(r,.061,reach,.222,.178,.0,color)
			_spoke(r,.083,reach,.088,.058,.0,BLACK,.003)
			_spoke(r,.191,.211,.035,.033,.0,LIP,.005)
		elif id==2:
			_spoke(r,.059,reach,.173,.062,.116,color)
		else:
			for s:float in [-1.,1.]:
				_spoke(r+s*.09,.059,reach,.123,.052,s*(.09 if id==1 else .188),color)
	for i in 6 if utility else 5:
		var center:=_point(.113,.054,TAU*i/(6 if utility else 5))
		for j in 6:
			_triangle(center,center+_point(0.,.008,TAU*j/6.),center+_point(0.,.008,TAU*(j+1)/6.),LIP)
	mesh.index()
	mesh.set_material(casting)
	var result:=mesh.commit()
	for i in donor.get_surface_count():
		var mat:=donor.surface_get_material(i)
		if mat.resource_name=="chrome":continue
		var slot:=result.get_surface_count()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,donor.surface_get_arrays(i))
		result.surface_set_material(slot,mat)
	cache[key]=result
	mesh=null
	return result

func _point(depth:float,r:float,phi:float)->Vector3:
	return Vector3(dir*depth,r*cos(phi),r*sin(phi))

func _triangle(a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	var n:=(c-a).cross(b-a)
	if n.length_squared()<1e-15:return
	mesh.set_color(color)
	if n.x*dir<0.:
		mesh.set_normal(-n.normalized())
		mesh.add_vertex(c)
		mesh.add_vertex(b)
		mesh.add_vertex(a)
	else:
		mesh.set_normal(n.normalized())
		mesh.add_vertex(a)
		mesh.add_vertex(b)
		mesh.add_vertex(c)

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color)->void:
	_triangle(a,b,c,color)
	_triangle(c,d,a,color)

func _ring(x:float,r:float,y:float,s:float,col:Color)->void:
	for i in 40:
		var a:=TAU*i/40.
		var b:=TAU*(i+1)/40.
		_quad(_point(x,r,a),_point(x,r,b),_point(y,s,b),_point(y,s,a),col)

func _spoke(phi:float,a:float,b:float,wa:float,wb:float,sweep:float,color:Color,offset:=0.)->void:
	var flank:=Vector3.RIGHT*dir*.006
	var inset:=flank*4.
	var root:=.102+offset
	var tip:=.106+offset
	var c:=_point(root,a,phi-wa)
	var d:=_point(root,a,phi+wa)
	var e:=_point(tip,b,phi+sweep+wb)
	var f:=_point(tip,b,phi+sweep-wb)
	var p:=_point(root+.007,a,phi)
	var q:=_point(tip+.003,b,phi+sweep)
	_quad(c,p,q,f,color)
	_quad(p,d,e,q,color.darkened(.22))
	_quad(c,c-inset,f-inset,f,BLACK)
	_quad(d,d-inset,e-inset,e,BLACK)
	_quad(e,e-inset,f-inset,f,DARK)
