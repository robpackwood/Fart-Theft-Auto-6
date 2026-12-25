extends RefCounted

# Sea oats, coarse dune grass and beach umbrellas. Each sector reuses these
# meshes. Umbrella poles and palm trunks leave a clear strip at the water.
const FERRY_GATES:=[Vector3(218.5,0,-608.5),Vector3(241.5,0,-608.5)]
const COLORS := [Color("e34039"),Color("138387"),Color("27578d"),Color("ec8c29")]
var blade := ArrayMesh.new()
var low_grass := ArrayMesh.new()
var meadow := ShaderMaterial.new()
var shade := PlaneMesh.new()
var parasol := ArrayMesh.new()
var towel := ArrayMesh.new()
var finish := ShaderMaterial.new()
var brush := SurfaceTool.new()

static func boarding(at:Vector2)->bool:
	if at.y< -612.43 or at.y> -606.53:return false
	for gate:Vector3 in FERRY_GATES:
		if absf(at.x-gate.x)<3.906:return true
	return false

func populate(city:Node3D) -> void:
	finish.shader=preload("res://scripts/dunes.gdshader")
	finish.set_shader_parameter("fabric",preload("res://assets/materials/denim_fabric_diff.jpg"))
	var random:=RandomNumberGenerator.new()
	random.seed=69373
	var island=city.island
	meadow.shader = preload("res://scripts/sea_oats.gdshader")
	shade.size = Vector2(1.19,1.19)
	shade.center_offset = Vector3.UP*0.013
	_build_grass(random)
	_seed_verges(city)
	_plant_lawns(city)
	_build_umbrella()
	for i in 1230:
		var angle:=TAU*i/1230.0
		var edge:Vector2=island.shore(angle,random.randf_range(20.0,30.7))
		for j in random.randi_range(2,7):
			var at:=edge+Vector2.from_angle(random.randf()*TAU)*random.randf_range(0.0,1.87)
			island._instance(&"SeaOats",Vector3(at.x,-0.024,at.y),Vector3.ONE*random.randf_range(0.47,1.41), Color.WHITE, angle+j*1.69)
		if i%13==0 and (edge.x>123.0 or edge.y>76.0):
			for step in random.randi_range(1,3):
				var center:Vector2=island.shore(angle+0.0062*step,random.randf_range(8.5,15.9))
				var spot:=Vector3(center.x,0,center.y)
				if not city.clear_at(spot,1.96) or (center.x>723 and absf(center.y)<18): continue
				island._instance(&"Sunshades",spot,Vector3.ONE,COLORS[(i+step)%COLORS.size()],-angle)
				island._instance(&"Towels",spot,Vector3.ONE,COLORS[(i+step)%COLORS.size()],-angle)
				city.street_objects.beach(city,spot,-angle)
	for sector:Vector2i in island.parks:
		if sector.x in [4,5] and sector.y==1:continue
		var center:=Vector2(sector)*46.0
		if island.inland(center)<82.0: continue
		for n in 26:
			var place:=center+Vector2(random.randf_range(-14,14),random.randf_range(-14,14))
			if minf(absf(place.x),absf(place.y))<5.7 or sector in [Vector2i(4,-2),Vector2i(2,7)]: continue
			island._instance(&"SeaOats",Vector3(place.x,-0.024,place.y),Vector3(1.13,0.69,1.21),Color.WHITE,float(n)*0.73)

func _triangle(a:Vector3,b:Vector3,c:Vector3,n:Vector3,color:Color) -> void:
	brush.set_normal(n)
	brush.set_color(color)
	for v:Vector3 in [a,b,c]:
		brush.add_vertex(v)

# Keep cosmetic planting independent from the layout of beach props.
func _seed_verges(city: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1913264
	var island = city.island
	for i in 1170:
		var group: Vector2 = island.shore(TAU*i/1170.0,random.randf_range(19.5,32.3))
		for j in random.randi_range(7,18):
			var patch := group+Vector2.from_angle(random.randf()*TAU)*random.randf_range(0.2,3.0)
			if island.inland(patch)>32.7: continue
			var size := random.randf_range(0.71,1.46)
			island._instance(&"Grass",Vector3(patch.x,-0.024,patch.y),Vector3(size,size*random.randf_range(0.7,1.38),size),Color.WHITE,random.randf()*TAU)
	for cell: Vector2i in city.PLAZAS:
		var center := Vector2(cell)*23.0+Vector2.ONE*11.5
		for a: float in [-4.25,4.25]:
			for b: float in [-4.25,4.25]:
				for i in 48:
					var point := center+Vector2(a,b)+Vector2(random.randf_range(-1.42,1.42),random.randf_range(-1.42,1.42))
					var size := random.randf_range(0.57,1.03)
					island._instance(&"Grass",Vector3(point.x,0.243,point.y),Vector3(size,size*0.65,size),Color.WHITE,random.randf()*TAU)
	for sector: Vector2i in island.parks:
		var center := Vector2(sector)*46.0
		if island.inland(center)<83.0: continue
		for i in 10:
			var cluster := center+Vector2(random.randf_range(-12.5,12.5),random.randf_range(-12.5,12.5))
			for j in 9:
				var spot := cluster+Vector2.from_angle(random.randf()*TAU)*random.randf_range(0.03,1.48)
				if minf(absf(spot.x),absf(spot.y))<7.7: continue
				var scale:=random.randf_range(0.78,1.36)
				var tilt:=random.randf()*TAU
				# Preserve the planting sequence in untouched blocks.
				if sector not in [Vector2i(4,-2),Vector2i(2,7)]:island._instance(&"Grass",Vector3(spot.x,-0.024,spot.y),Vector3.ONE*scale,Color.WHITE,tilt)

# Short turf covers the spaces between the taller verge clumps. Reuse one
# square of blades with quarter turns so adjacent tiles meet without gaps.
const Relief := preload("res://scripts/relief.gd")
const Roads := preload("res://scripts/avenues.gd")
const TILE := 1.5

func _lawn_mesh(rng: RandomNumberGenerator) -> ArrayMesh:
	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 640:
		var root := Vector3(rng.randf() - .5, 0, rng.randf() - .5) * TILE
		var height := rng.randf_range(.056, .125)
		var tint := rng.randf()
		for j in 3:
			var angle := rng.randf() * TAU
			var lean := Vector3(cos(angle), 0, sin(angle))
			var side := lean.cross(Vector3.UP) * rng.randf_range(.003, .0065)
			var base := root + lean * rng.randf_range(.0, .046)
			var tip := base + Vector3.UP * height * rng.randf_range(.68, 1.19) + lean * rng.randf_range(.017, .082)
			blades.set_normal((Vector3.UP - lean * .54).normalized())
			for point: Vector3 in [base - side, base + side, tip]:
				blades.set_uv(Vector2(tint, float(point == tip)))
				blades.add_vertex(point)
	# Scatter a low layer of broader leaves between the blades. Reserve
	# the second UV band for the clover's color and tapered wind response.
	var herbs := preload("res://assets/detail/clover.res").surface_get_arrays(0)
	for index: int in herbs[Mesh.ARRAY_INDEX]:
		var at: Vector3 = herbs[Mesh.ARRAY_VERTEX][index]
		var shade: Color = herbs[Mesh.ARRAY_COLOR][index]
		var normal: Vector3 = herbs[Mesh.ARRAY_NORMAL][index]
		if normal.y<0: normal=-normal
		blades.set_normal((normal+Vector3.UP*.63).normalized())
		blades.set_uv(Vector2(2.+shade.r,smoothstep(.015,.14,at.y)))
		blades.add_vertex(at)
	return blades.commit()

func _plant_lawns(city: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 462172
	var mesh := _lawn_mesh(rng)
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://scripts/park_lawn.gdshader")
	var lawns := Node3D.new()
	lawns.name = "ParkLawns"
	city.get_node("GulfOfGas").add_child(lawns)
	for sector: Vector2i in city.island.parks:
		if sector in [Vector2i(4,-2), Vector2i(2,7)]: continue
		var center := Vector2(sector) * 46.
		if city.island.inland(center) < 83.: continue
		var tiles: Array[Transform3D] = []
		for x in range(-10, 10):
			for z in range(-10, 10):
				var at := center + (Vector2(x,z) + Vector2(.5,.5)) * TILE
				# Match the extra avenues on the two axes and curved connectors.
				if minf(absf(at.x),absf(at.y)) < 8. or Roads.distance_to_road(at) < 8.6: continue
				var grade := Relief.gradient(at)
				var basis := Relief.tangent(0., grade) * Basis(Vector3.UP, rng.randi_range(0,3) * PI * .5)
				tiles.append(Transform3D(basis, Vector3(at.x, Relief.altitude(at) - .03, at.y)))
		if tiles.is_empty(): continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = tiles.size()
		for i in tiles.size(): batch.set_instance_transform(i, tiles[i])
		var lawn := MultiMeshInstance3D.new()
		lawn.name = "Lawn_%d_%d" % [sector.x,sector.y]
		lawn.multimesh = batch
		lawn.material_override = coat
		lawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lawn.visibility_range_end = 56.
		lawns.add_child(lawn)

# A grass blade is a tapered three-segment arc. Seed heads have an
# individual stalk and a succession of alternating oat husks.
func _grass_blade(root: Vector3, reach: Vector3, side: Vector3, height: float,
		color: Color, segments: int, seed_head := false) -> void:
	var outward := reach.normalized()
	for i in segments:
		var u := float(i)/segments
		var v := float(i+1)/segments
		var p := root+reach*u*u+Vector3.UP*height*u*(1.0-0.32*u)
		var q := root+reach*v*v+Vector3.UP*height*v*(1.0-0.32*v)
		var taper := 0.64 if seed_head else 1.0
		var a := side*(1.0-u*u*taper)
		var b := side*(1.0-v*v*taper)
		var normal := (outward+Vector3.UP*(0.51+0.69*v)).normalized()
		brush.set_normal(normal)
		brush.set_color(color)
		var points := [p-a,p+a,q+b,q-b]
		var uv := [Vector2(0,u),Vector2(1,u),Vector2(1,v),Vector2(0,v)]
		for k:int in [0,1,2,2,3,0]:
			brush.set_uv(uv[k])
			brush.add_vertex(points[k])
	if seed_head:
		var top := root+reach+Vector3.UP*height*0.68
		var tangent := (outward*0.64+Vector3.UP).normalized()
		var edge := side.normalized()
		brush.set_uv(Vector2(0.7,0.87))
		for k in 9:
			var start := top+tangent*(k*0.011-0.016)
			var husk := edge*(0.011 if k%2 else -0.011)*(1.0-k*0.067)
			var point := start+husk+tangent*0.028
			var n := (outward+Vector3.UP*0.76).normalized()
			_triangle(start, start+husk+tangent*0.012,point,n,Color("7d6033"))
			_triangle(start, point,start-husk*0.41+tangent*0.013,n,Color("b78645"))

func _build_grass(random: RandomNumberGenerator) -> void:
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Keep the five layout draws per stalk unchanged so beach objects
	# retain their locations, including any with collisions attached.
	for i in 93:
		var angle := i*2.39996
		var outward := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-outward.z,0,outward.x)*random.randf_range(0.005,0.013)
		var root := outward*random.randf_range(0.012,0.32)
		var reach := outward*random.randf_range(0.07,0.38)
		var height := random.randf_range(0.32,0.78)
		var tint := Color("547b2e").lerp(Color("bdac61"),random.randf())
		_grass_blade(root,reach,side,height,tint,3)
		_grass_blade(root+side*1.67,reach.rotated(Vector3.UP,0.55)*0.72,side*0.69,height*0.71,tint.darkened(0.09),2)
		if i%16==0:
			_grass_blade(root,reach*0.64,side.normalized()*0.0045,height*0.72+0.34,Color("9a813f"),3,true)
	brush.index()
	blade=brush.commit()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 36:
		var angle := i*2.39996
		var outward := Vector3(cos(angle),0,sin(angle))
		var side := Vector3(-outward.z,0,outward.x)*0.0087
		var tint := Color("3f701f").lerp(Color("beb54b"),0.37+sin(i*4.51)*0.33)
		_grass_blade(outward*(0.087+0.119*sin(23.99*i)),outward*(0.111+0.055*cos(i*19.19)),side,0.186+sin(i*13.01)*0.077,tint,2)
	brush.index()
	low_grass = brush.commit()

func _build_umbrella() -> void:
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12.0)
		var b:=Vector3.RIGHT.rotated(Vector3.UP,(i+1.0)*TAU/12.0)
		var rib:=(a+b).normalized()
		var accent:=Color(1,1,1,0) if i%2==1 else Color("fff1d1")
		var pole:=Color("905831")
		var tip:=Vector3.UP*2.48
		_triangle(a*0.045,b*0.045,tip+a*0.042,rib,pole)
		_triangle(tip+a*0.042,tip+b*0.042,b*0.045,rib,pole)
		var prev_a:=tip
		var prev_b:=tip
		for step in 5:
			var radius:=float(step+1)*0.29
			var peak:=Vector3.UP*(2.48-radius*radius*0.24)
			var left:=peak+a*radius
			var right:=peak+b*radius
			var normal:=(Vector3.UP+rib*radius*0.54).normalized()
			if step>0: _triangle(prev_a,prev_b,left,normal,accent)
			_triangle(prev_b,right,left,normal,accent)
			prev_a=left
			prev_b=right
		var hem:=(prev_a+prev_b)*0.5-Vector3.UP*0.16
		_triangle(prev_a,prev_b,hem,rib,accent)
	brush.index()
	parasol=brush.commit()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var left:=Vector3(0.36+i*0.137,0.006,-0.39)
		var right:=left+Vector3.RIGHT*0.137
		var tint:=Color("fff1d1") if i%3!=0 else Color(1,1,1,0)
		_triangle(left,right,right+Vector3.BACK*0.78,Vector3.UP,tint)
		_triangle(left,left+Vector3.BACK*0.78,right+Vector3.BACK*0.78,Vector3.UP,tint)
	brush.index()
	towel=brush.commit()
