extends Node3D

const TILE := Vector2i(0, 1)
const PLAQUE := Vector3(11.5, 0, 38.5)
const VIEWS := [Vector3(11.5, 0, 38.5), Vector3(7.5, 0, 34.5), Vector3(11.5, 0, 30.5)]
const COMMENTS := [
	"FRONT VIEW — Local critics describe it as a bold statement about air.",
	"SIDE VIEW — The sculptor insists the visible bend was always intentional.",
	"REAR VIEW — The city has asked you to stop calling it the exhaust port. It prefers 'municipal outlet.'"
]
var index := 0
var credited := false
var sign: Label3D

func build(city: Node3D) -> void:
	var stone := Color("9b9386")
	var trim := Color("575748")
	city.block(self, Vector3(0, 0.25, 0), Vector3(14, 0.18, 14), stone)
	for i in range(-6, 7):
		city.block(self, Vector3(i, 0.345, 0), Vector3(0.03, 0.01, 13.6), trim, false)
	city.block(self, Vector3(0, 0.62, 0), Vector3(3.8, 0.56, 3.8), stone)
	city.block(self, Vector3(0, 0.96, 0), Vector3(3.1, 0.15, 3.1), trim)
	city.obstacle(self, Vector3.ZERO, Vector2(3.8, 3.8))
	_build_casting()
	city._sign(self, "THE MUNICIPAL BREEZE", Vector3(0, 0.72, 1.93), 24, Color("e9cf9f"))
	sign = Label3D.new()
	sign.font_size = 34
	sign.pixel_size = 0.007
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.modulate = Color("addcca")
	sign.outline_size = 8
	sign.visibility_range_end = 29.0
	add_child(sign)
	refresh()

func _build_casting() -> void:
	const SIDES := 24
	const RINGS := 52
	var anchors := PackedVector3Array([
		Vector3(-0.85, 0.99, -0.36), Vector3(-1.08, 1.84, -0.31),
		Vector3(-0.56, 2.57, 0.02), Vector3(0.55, 3.12, 0.13),
		Vector3(1.09, 3.83, 0.22), Vector3(0.81, 4.49, 0.63)
	])
	var spine := Curve3D.new()
	for i in anchors.size():
		var tangent := (anchors[mini(i + 1, anchors.size() - 1)] - anchors[maxi(i - 1, 0)]) / 6.0
		spine.add_point(anchors[i], -tangent, tangent)
	var length := spine.get_baked_length()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(RINGS + 3):
		var fraction := minf(float(ring) / RINGS, 1.0)
		var distance := fraction * length
		var center := spine.sample_baked(distance, true)
		var axis := (spine.sample_baked(minf(length, distance + 0.04), true) - spine.sample_baked(maxf(0.0, distance - 0.04), true)).normalized()
		var right := axis.cross(Vector3.FORWARD).normalized()
		var up := axis.cross(right)
		var radius := lerpf(0.30, 0.185, fraction) + smoothstep(0.88, 1.0, fraction) * 0.14
		if ring > RINGS:
			center -= axis * (ring - RINGS - 1) * 0.09
			radius *= 0.83
		for side in SIDES:
			var angle := TAU * side / SIDES
			surface.add_vertex(center + (right * cos(angle) + up * sin(angle)) * radius)
	var tip := spine.sample_baked(length, true)
	var tip_axis := tip.direction_to(spine.sample_baked(length - 0.04, true))
	surface.add_vertex(tip + tip_axis * 0.18)
	for ring in range(RINGS + 2):
		for side in SIDES:
			var a := ring * SIDES + side
			var b := ring * SIDES + (side + 1) % SIDES
			for index_at: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				surface.add_index(index_at)
	var lip := (RINGS + 2) * SIDES
	for side in SIDES:
		surface.add_index(lip + side)
		surface.add_index(lip + SIDES)
		surface.add_index(lip + (side + 1) % SIDES)
	surface.generate_normals()
	var bronze := ShaderMaterial.new()
	bronze.shader = preload("res://scripts/cast_bronze.gdshader")
	var casting := MeshInstance3D.new()
	casting.name = "BronzeCasting"
	casting.mesh = surface.commit()
	casting.material_override = bronze
	add_child(casting)

func refresh() -> void:
	sign.global_position = VIEWS[index] + Vector3.UP * 1.7
	sign.text = "MUNICIPAL BREEZE [G]" if index == 0 else "VIEW %d / 3 [G]" % (index + 1)

func visit(game: Node3D, at: Vector3) -> bool:
	if at.distance_squared_to(VIEWS[index]) > 4.0 or not game._street_visible(at, VIEWS[index]):
		return false
	var caption: String = COMMENTS[index]
	index = (index + 1) % VIEWS.size()
	if index == 0 and not credited:
		credited = true
		game.score += 650
		game.wallet.award("Public art",143,"public_art-650")
		game.sound.cue(true)
		caption += "  +650"
	game.message(caption, 4.2)
	refresh()
	return true

