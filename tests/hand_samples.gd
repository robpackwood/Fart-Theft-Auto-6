extends RefCounted

# Use the same interpolated fingers and mirrored mesh as rendering.
static func held_points(hand: MeshInstance3D, grip: float) -> PackedVector3Array:
	var a := hand.mesh.surface_get_arrays(0)
	var open: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var mid: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var closed: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
	var points := PackedVector3Array()
	for i in open.size():
		var k := i*4
		var halfway := Vector3(mid[k],mid[k+1],mid[k+2])
		var full := Vector3(closed[k],closed[k+1],closed[k+2])
		var point := open[i].lerp(halfway,minf(1.,grip*2.))
		points.append(hand.transform*point.lerp(full,maxf(0.,grip*2.-1.)))
	return points
