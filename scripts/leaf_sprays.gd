extends RefCounted

# Three local crown meshes are reused everywhere, including in the miniature
# display trees. Atlas coordinates are in 512ths of each 2K Poly Haven scan.
# The first species grows individual leaves, the other two compound leaves.
const PHOTOS := [
	preload("res://assets/materials/island_tree_01_leaves_diff.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_diff.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_diff.jpg"),
]
const CUTOUTS := [
	preload("res://assets/materials/island_tree_01_leaves_alpha.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_alpha.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_alpha.jpg"),
]
const NORMALS := [
	preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_nor_gl.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_nor_gl.jpg"),
]
const ISLAND_LEAVES := [
	Rect2(1,2,80,214), Rect2(83,3,95,199), Rect2(182,10,70,180),
	Rect2(261,21,77,172), Rect2(347,2,79,214), Rect2(107,293,83,219)
]

var crowns: Array[ArrayMesh] = []
var finishes: Array[ShaderMaterial] = []
var _mesh := SurfaceTool.new()
var _random := RandomNumberGenerator.new()

func build() -> void:
	for species in 3:
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://scripts/foliage.gdshader")
		finish.set_shader_parameter("photo", PHOTOS[species])
		finish.set_shader_parameter("cutout", CUTOUTS[species])
		finish.set_shader_parameter("relief", NORMALS[species])
		finish.set_shader_parameter("fern", species == 2)
		finishes.append(finish)
		crowns.append(_spray(species))

func _spray(species: int) -> ArrayMesh:
	_random.seed = 130751 + species * 783
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22 if species == 0 else 26
	for i in n:
		var angle := float(i)*2.399963
		var h := -0.83+1.76*(i+0.5)/n
		var radial := Vector3(cos(angle),0,sin(angle))
		var across := radial.cross(Vector3.UP)
		var axis := radial*sqrt(1.0-h*h)+Vector3.UP*h
		var base := Vector3(0,-0.17,0)
		var fork := axis*_random.randf_range(0.15,0.28)-Vector3.UP*0.047
		_stem(base,fork,0.013)
		for j in 3:
			var direction := (axis+across*(j-1.0)*0.58+Vector3.UP*_random.randf_range(-0.28,0.38)).normalized()
			var twig := fork+direction*_random.randf_range(0.13,0.30)
			_stem(fork,twig,0.0067)
			var tilt := _random.randf_range(-0.88,0.88)
			var side := across.rotated(direction,tilt)
			var lift := side.cross(direction).normalized()
			if lift.y<0: lift = -lift
			var tone := _random.randf_range(0.62,0.99)
			if species == 0:
				for k in 6:
					var sign_side := 1.0 if k%2==0 else -1.0
					var at := fork.lerp(twig,0.19+0.162*k)
					var path := (direction*(0.31+0.12*k)+side*sign_side*0.91).normalized()
					var width := lift.cross(path).normalized()
					var bounds: Rect2 = ISLAND_LEAVES[_random.randi_range(0,ISLAND_LEAVES.size()-1)]
					var size := _random.randf_range(0.13,0.216)
					_card(at,path*size,width*size*0.436,lift,direction,bounds,0.97,tone)
			elif species == 1:
				var size := _random.randf_range(0.30,0.48)
				_card(twig,direction*size,side*size*0.91,lift,direction,Rect2(6,233,237,275),0.68,tone)
			else:
				var size := _random.randf_range(0.39,0.69)
				_card(fork,direction*size,side*size*0.619,lift,direction,Rect2(119,7,391,238),0.97,tone,true)
	_mesh.index()
	var data:=_mesh.commit_to_arrays()
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var stride:=indices.size()/n
	# The golden-angle distribution keeps every retained whorl spread
	# around the canopy. Never tear a leaf card in half.
	var coarse:Dictionary={}
	for step in [2,4]:
		var compact:=PackedInt32Array()
		for i in range(0,n,step):compact.append_array(indices.slice(i*stride,(i+1)*stride))
		coarse[.044 if step==2 else .095]=compact
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],coarse)
	return result

func _stem(base: Vector3, tip: Vector3, radius: float) -> void:
	var axis := base.direction_to(tip)
	var edge := axis.cross(Vector3.UP).normalized() * radius
	_mesh.set_color(Color(0.32,0.23,0.12,0.0))
	_mesh.set_normal(Vector3.UP)
	_mesh.set_tangent(Plane(axis,1.0))
	_mesh.set_uv(Vector2.ZERO)
	_mesh.set_uv2(Vector2.ZERO)
	for side: Vector3 in [edge,axis.cross(edge)]:
		for p: Vector3 in [base-side,base+side,tip+side*0.42,tip+side*0.42,tip-side*0.42,base-side]:
			_mesh.add_vertex(p)

# Fold each leaf along its vein. Vertex alpha separates stems from leaves.
# UV2 carries distance from the attachment and the bend of the midrib.
func _card(at: Vector3, path: Vector3, width: Vector3, lift: Vector3, axis: Vector3,
		bounds: Rect2, anchor: float, tone: float, sideways := false) -> void:
	var origin := at-path*(1.0-anchor)
	var crease := lift*width.length()*0.107
	var base_normal := (lift*0.67+axis*0.51+Vector3.UP*0.42).normalized()
	var color := Color(tone,tone,_random.randf_range(0.7,1.0))
	for wing: float in [-1.0,1.0]:
		var tip := origin+path-Vector3.UP*(0.093*path.length())
		var edge: Vector3 = width*0.5*wing-crease
		var normal := (base_normal+edge.normalized()*0.29).normalized()
		_mesh.set_normal(normal)
		_mesh.set_tangent(Plane(path.normalized() if sideways else width.normalized(),1.0))
		_mesh.set_color(color)
		var points := [origin,origin+edge,tip+edge,tip]
		for k:int in [0,1,2,2,3,0]:
			var v := 1.0 if k>=2 else 0.0
			var u := 0.5 if k==0 or k==3 else 0.5+0.5*wing
			var uv := Vector2(v,u) if sideways else Vector2(u,1.0-v)
			_mesh.set_uv((bounds.position+uv*bounds.size)/512.0)
			_mesh.set_uv2(Vector2(v,u))
			_mesh.add_vertex(points[k])
