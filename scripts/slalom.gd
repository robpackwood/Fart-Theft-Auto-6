extends Node3D

const TILE := Vector2i(-4, 1)
const CENTER := Vector3(-80.5, 0, 34.5)
const CHECKPOINTS := [
	Vector3(-80.5, 0, 25.0), Vector3(-75.4, 0, 30.1),
	Vector3(-85.6, 0, 35.0), Vector3(-75.4, 0, 40.0), Vector3(-80.5, 0, 44.5)
]
const QUIPS := ["Mirror intact. Ego pending.", "Please keep all complaints inside the vehicle.",
	"Your insurer has switched to airplane mode.", "You passed. The cones have requested a recount."]

var city: Node3D
var game: Node3D
var marker: Node3D
var label: Label3D
var remaining := 0.0
var gate := 0
var best := 0.0
var wet_best := 0.0
var wet_run := false
var rest := 0.0

func build() -> void:
	var grit := Color("474948")
	var stripe := Color("d39044")
	var steel := Color("565e63")
	city.block(self, Vector3(0, 0.084, 0), Vector3(16, 0.04, 22.2), grit, false).material_override = city.lot_asphalt
	for side: float in [-1.0, 1.0]:
		city.block(self, Vector3(side * 7.16, 0.11, 0), Vector3(0.11, 0.015, 20.3), stripe, false)
		for z: float in [-6.5, 0.0, 6.5]:
			var at := Vector3(side * 7.7, 0.42, z)
			city.block(self, at, Vector3(0.22, 0.85, 2.4), steel)
			city.obstacle(self, at, Vector2(0.22, 2.4))
	for i in 3:
		var side := -1.0 if i % 2 == 0 else 1.0
		var barrier := Vector3(side * 2.14, 0.40, -4.45 + i * 4.95)
		city.block(self, barrier, Vector3(6.6, 0.69, 0.7), steel).material_override = city._street_enamel(steel)
		city.obstacle(self, barrier, Vector2(6.6, 0.7))
		for stripe_index in 9:
			city.block(self, barrier + Vector3((stripe_index - 4) * 0.71, 0.09, 0.357), Vector3(0.33, 0.25, 0.02), stripe, false)
	marker = Node3D.new()
	add_child(marker)
	var hoop := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.48
	ring.outer_radius = 1.64
	hoop.mesh = ring
	hoop.position.y = 0.19
	hoop.material_override = city.material(Color("ffc476"), true)
	marker.add_child(hoop)
	label = Label3D.new()
	label.position.y = 2.1
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 35
	label.pixel_size = 0.007
	label.outline_size = 8
	label.modulate = Color("ffc476")
	label.visibility_range_end = 40.0
	marker.add_child(label)
	reset()

func reset() -> void:
	remaining = 0.0
	gate = 0
	marker.global_position = CHECKPOINTS[0]
	label.text = "EXHAUSTED AUTO SLALOM\nSTOP AND PRESS G"

func try_start(car: Node3D) -> bool:
	if car.position.distance_squared_to(CHECKPOINTS[0]) > 11.0 or remaining > 0.0:
		return false
	if rest > 0.0 or absf(float(car.get_meta("speed", 0.0))) > 2.0:
		game.message("Stop at the line. Our insurance only covers stationary optimism.", 3.0)
		return true
	remaining = 36.0
	wet_run = city.wet
	gate = 1
	marker.global_position = CHECKPOINTS[gate]
	label.text = "GATE 1 / 4"
	game.message("WET SLALOM — any resemblance to steering is purely coincidental." if wet_run else "SLALOM START — all cones are on a first-name basis with your insurer.", 4.0)
	return true

func update(delta: float, car: Node3D) -> void:
	rest = maxf(0.0, rest - delta)
	if remaining <= 0.0:
		return
	if city.wet != wet_run:
		reset()
		game.message("RUN VOID — the cones insist on consistent weather.", 3.0)
		return
	remaining -= delta
	if remaining <= 0.0:
		reset()
		game.message("TIME EXPIRED — the course is keeping your deposit.", 3.0)
		return
	label.text = "GATE %d / 4  •  %.1fs" % [gate, remaining]
	if car == null or car.position.distance_squared_to(CHECKPOINTS[gate]) > 4.84:
		return
	game.sound.cue(true)
	game.message(QUIPS[gate - 1], 3.0)
	gate += 1
	if gate == CHECKPOINTS.size():
		var elapsed := 36.0 - remaining
		var record := wet_best if wet_run else best
		if record == 0.0 or elapsed < record:
			record = elapsed
			if wet_run:
				wet_best = record
			else:
				best = record
			game.score += 1100
		game.wallet.award("Slalom",250)
		reset()
		rest = 4.0
		game.message("%s  %.1fs / %s BEST %.1fs" % [QUIPS[-1], elapsed, "WET" if wet_run else "DRY", record], 4.0)
	else:
		marker.global_position = CHECKPOINTS[gate]

