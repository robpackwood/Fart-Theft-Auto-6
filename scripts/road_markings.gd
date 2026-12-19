extends RefCounted

# A row and a column span the whole grid. Culling them as one small shop
# fitting loses even the paint under the camera near the edge of downtown.
# Keep two static batches, one per ink, with a single quad per stencil.
var dashes: Array[Transform3D] = []
var crossings: Array[Transform3D] = []

func _init(city: Node3D) -> void:
	var half_city: int = city.HALF_CITY
	var block: float = city.BLOCK
	for i in range(-half_city, half_city + 1):
		var road := i * block
		for j in range(-half_city, half_city):
			for offset: float in [7.0, 11.5, 16.0]:
				var along := j * block + offset
				_pair(dashes, road, along, 0.002, 0.13, 1.75)
			# Both ends of every block, including approaches from the island.
			_crosswalk(road, j * block + city.CROSSING_OFFSET, city.CROSSING_STRIPE)
			_crosswalk(road, (j + 1) * block - city.CROSSING_OFFSET, city.CROSSING_STRIPE)
	for tile: Vector2i in city.signals.junctions:
		var at := Vector3(tile.x * block, 0.016, tile.y * block)
		for direction in 4:
			var lane := Transform3D(Basis(Vector3.UP, direction * PI / 2.0), at)
			crossings.append(lane.translated_local(Vector3(2.12, 0, 5.47)).scaled_local(Vector3(3.55, 1, 0.20)))
			crossings.append(lane.translated_local(Vector3(2.12, 0, 8.16)).scaled_local(Vector3(0.17, 1, 1.13)))
			for side: float in [-1.0, 1.0]:
				var wing := lane.translated_local(Vector3(2.12 + side * 0.20, 0, 7.64))
				crossings.append(wing.rotated_local(Vector3.UP, side * 0.86).scaled_local(Vector3(0.15, 1, 0.56)))

func _crosswalk(road: float, edge: float, stripe_size: Vector3) -> void:
	# The outer stripe ends before the perpendicular crossing starts.
	# Overlapping stencils at the same height flicker at the corners.
	for stripe in range(-4, 5):
		_pair(crossings, road + stripe * 0.80, edge, 0.003, stripe_size.x, stripe_size.z)

func _pair(poses: Array[Transform3D], across: float, along: float, height: float, width: float, length: float) -> void:
	poses.append(Transform3D(Basis.from_scale(Vector3(width, 1, length)), Vector3(across, height, along)))
	poses.append(Transform3D(Basis.from_scale(Vector3(length, 1, width)), Vector3(along, height, across)))

func mount(city: Node3D) -> void:
	var stencil := PlaneMesh.new()
	stencil.size = Vector2.ONE
	_draw(city, "RoadMarkings_Centerlines", stencil, dashes, city.GOLD)
	_draw(city, "RoadMarkings_Crossings", stencil, crossings, city.CREAM)

func _draw(city: Node3D, title: String, stencil: PlaneMesh, poses: Array[Transform3D], color: Color) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = stencil
	batch.instance_count = poses.size()
	var shape := stencil.get_aabb()
	var bounds := poses[0] * shape
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
		bounds = bounds.merge(poses[i] * shape)
	var draw := MultiMeshInstance3D.new()
	draw.name = title
	draw.multimesh = batch
	draw.custom_aabb = bounds.grow(0.02)
	draw.material_override = city._paint_material(color)
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(draw)
