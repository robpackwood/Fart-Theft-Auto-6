extends RefCounted

# Coachwork lofted along Z. Each wheel opening is a true half circle
# concentric with the axle. All four wagons share the same meshes.
const HERITAGE := preload("res://assets/detail/heritage.res")
const AXLE := 1.29
const WHEEL_Y := 0.37
const RADIUS := 0.418
var shell: ArrayMesh
var windows := glazing()
var rubber: ArrayMesh

func _init() -> void:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := [-2.068,-2.043,-1.98,-1.872]
	for direction: float in [-1,1]:
		for i in 29:
			stations.append(direction*AXLE-RADIUS*cos(i*PI/28.0))
		if direction < 0.0:
			stations.append_array([-0.79,-0.58,-0.18,0.38,0.72,0.79])
	stations.append_array([1.872,1.98,2.043,2.069])
	var previous: Array[Vector3]
	for z: float in stations:
		var row := _profile(z)
		if previous.is_empty():
			for i in range(1,row.size()-1):
				_tri(body,row[0],row[i+1],row[i])
		else:
			for i in row.size():
				var j := (i+1)%row.size()
				_tri(body,previous[i],row[j],row[i])
				_tri(body,previous[i],previous[j],row[j])
		previous = row
	for i in range(1,previous.size()-1):
		_tri(body,previous[0],previous[i],previous[i+1])
	body.generate_normals()
	body.index()
	shell = body.commit()
	rubber = _tire()

# Fit separate panes between the roof, weatherstrips and window sill.
# A closed hull here would also put a horizontal glass panel across the
# instruments and both rows of seats. Bake the same panes into the doors.
static func glazing() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for side: float in [-1.,1.]:
		var edges := [
			[Vector3(side*.859,.922,-.947),Vector3(side*.851,.922,1.759)],
			[Vector3(side*.812,1.034,-.814),Vector3(side*.812,1.034,1.612)],
			[Vector3(side*.776,1.311,-.531),Vector3(side*.776,1.311,1.225)],
			[Vector3(side*.564,1.427,-.416),Vector3(side*.564,1.427,1.077)]]
		for i in range(1,edges.size()):
			var low: Array = edges[i-1]
			var high: Array = edges[i]
			_pane(surface,low[0],low[1],high[1],high[0],Vector3.RIGHT*side)
			for end in 2:
				var lower: Vector3 = low[end]
				var upper: Vector3 = high[end]
				_pane(surface,lower,Vector3(0.,lower.y,lower.z),
					Vector3(0.,upper.y,upper.z),upper,Vector3.FORWARD if not end else Vector3.BACK)
	surface.generate_normals()
	surface.index()
	return surface.commit()

static func _pane(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outside: Vector3) -> void:
	if (b-a).cross(c-a).dot(outside)>0.:
		var swap := b
		b = d
		d = swap
	for p: Vector3 in [a,b,c,a,c,d]:
		surface.add_vertex(p)

func _profile(z: float) -> Array[Vector3]:
	var end := smoothstep(1.72,2.18,absf(z))
	var edge := smoothstep(1.94,2.08,absf(z))
	var width := 1.016-0.035*end-0.038*edge
	var deck := 0.938-0.035*smoothstep(0.78,1.87,absf(z))-0.077*end
	var gap := absf(absf(z)-AXLE)
	var floor_y := WHEEL_Y+sqrt(maxf(0.0,RADIUS*RADIUS-gap*gap))
	var lip := 1.0-smoothstep(0.39,0.50,gap)
	var half := [
		Vector2(0.683,0.302),Vector2(0.689,floor_y),
		Vector2(width+0.027*lip,floor_y),Vector2(width+0.035*lip,floor_y+0.015),
		Vector2(width+0.024*lip,floor_y+0.042),
		Vector2(width,lerpf(floor_y+0.042,deck,0.39)),
		Vector2(width-0.004,lerpf(floor_y+0.042,deck,0.68)),
		Vector2(width-0.015,lerpf(floor_y+0.042,deck,0.79)),
		Vector2(width-0.031,lerpf(floor_y+0.042,deck,0.90)),
		Vector2(width-0.055,deck-0.015),Vector2(width-0.084,deck-0.004),
		Vector2(width-0.123,deck),Vector2(0.67,deck+0.008),Vector2(0.621,deck+0.002),
		Vector2(0.565,deck+0.009),Vector2(0.3,deck+0.014)]
	# Drop the inner deck behind the door inserts on both sides.
	# Preserve the outside lip, wheel arches and load deck. Classify the
	# row by topology to avoid an equality test on float32 coordinates.
	var cabin := smoothstep(-.971,-.689,z)*(1.0-smoothstep(1.033,1.624,z))
	half[11].x += .168*cabin
	half[12].x += .197*cabin
	for i in range(11,half.size()):
		half[i].y -= cabin*.554
	# Keep the dropped interior over the rear tires. The centre aisle
	# stays low while the two outer rows follow the raised wheel tubs.
	for i in [11,12,13]:
		half[i].y=maxf(half[i].y,floor_y+.012)
	var row: Array[Vector3] = []
	for point: Vector2 in half:
		row.append(Vector3(-point.x,point.y,z))
	for i in range(half.size()-1,-1,-1):
		var point: Vector2 = half[i]
		row.append(Vector3(point.x,point.y,z))
	return row

func _tri(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	t.add_vertex(a)
	t.add_vertex(b)
	t.add_vertex(c)

func _tire() -> ArrayMesh:
	var tire := SurfaceTool.new()
	tire.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lateral coordinate and radius run from one bead over both
	# rounded shoulders. Use a split seam for continuous tread UVs.
	var rows := [Vector2(-0.153,0.189),Vector2(-0.162,0.212),Vector2(-0.165,0.232),
		Vector2(-0.174,0.286),Vector2(-0.165,0.329),Vector2(-0.149,0.355),
		Vector2(-0.126,0.37),Vector2(-0.101,0.378),Vector2(-0.075,0.38)]
	for i in range(rows.size()-1,-1,-1):
		rows.append(Vector2(-rows[i].x,rows[i].y))
	for i in 49:
		var angle := TAU*i/48.0
		var radial := Vector3(cos(angle),0,sin(angle))
		for j in rows.size():
			var p: Vector2 = rows[j]
			var tangent: Vector2 = rows[mini(rows.size()-1,j+1)]-rows[maxi(j-1,0)]
			tire.set_normal((radial*tangent.x-Vector3.UP*tangent.y).normalized())
			tire.set_uv(Vector2(i/48.0,p.x))
			tire.add_vertex(radial*p.y+Vector3.UP*p.x)
			if i < 48 and j < rows.size()-1:
				var k: int = i*rows.size()+j
				var across: int = k+rows.size()
				for index: int in [k,across,k+1,across,across+1,k+1]:
					tire.add_index(index)
	return tire.commit()

func fitting(parent: Node3D, key: String, at: Vector3, finish: ShaderMaterial) -> MeshInstance3D:
	var unit := MeshInstance3D.new()
	unit.mesh = HERITAGE.get_meta("estate_"+key)
	unit.position = at
	unit.material_override = finish
	if key in ["front","stop"]:
		unit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(unit)
	return unit

func fit(car: Node3D) -> void:
	var lamp: ShaderMaterial = car.get_meta("front_lens")
	lamp.shader = preload("res://scripts/vehicle_wagon_lamp.gdshader")
	for hub: Node3D in car.get_meta("axles"):
		var wheel := hub.get_child(0) as MeshInstance3D
		wheel.mesh = rubber
		wheel.position.x = -signf(hub.position.x)*0.106
