extends Node3D

const DESCRIPTIONS := [
	"8 PM    Council votes to ban farts in the park. Mr. Flores objects. Twice.",
	"8:05 PM    Mr. Flores insists both farts were ducks. Council asks him to empty his pockets.",
	"8:10 PM    Mr. Flores produces two ducks. One farts. Council adjourns."
]
const COLOR := Color("e1af7e")
const HEADINGS := ["THE FART BAN", "THE DUCK DEFENSE", "A SURPRISE WITNESS"]
var notices: Array[Label3D] = []
var points: Array[Vector3] = []
var filed: Dictionary = {}

func add_notice(city: Node3D, plaza: Node3D, at: Vector3) -> void:
	var stand := Node3D.new()
	stand.position = at
	plaza.add_child(stand)
	var metal := Color("475052")
	var frame := Color("5c5449")
	city.block(stand, Vector3(0, 0.038, 0), Vector3(0.24, 0.076, 0.25), metal).material_override = city._street_enamel(metal)
	city.block(stand, Vector3(0, 0.47, 0), Vector3(0.15, 0.94, 0.15), metal).material_override = city._street_enamel(metal)
	city.block(stand, Vector3(0, 0.96, 0), Vector3(0.88, 0.43, 0.13), frame).material_override = city.timber(frame)
	city.block(stand, Vector3(0, 0.96, 0.071), Vector3(0.78, 0.34, 0.025), Color("c3b59a")).material_override = city.newsprint
	var heading: Label3D = city._sign(stand, "COUNCIL MINUTES\n" + HEADINGS[points.size()], Vector3(0, 0.97, 0.088), 24, Color("312925"))
	heading.pixel_size = 0.0024
	heading.outline_size = 0
	var footer: Label3D = city._sign(stand, "RECORDED BY MR. FLORES", Vector3(0, 0.828, 0.088), 18, Color("47382d"))
	footer.pixel_size = 0.0018
	footer.outline_size = 0
	for x: float in [-0.365, 0.365]:
		for y: float in [0.815, 1.105]:
			city.block(stand, Vector3(x, y, 0.088), Vector3(0.018, 0.018, 0.011), metal).material_override = city._street_enamel(metal)
	city.obstacle(stand, Vector3.ZERO, Vector2(0.88, 0.25))
	var label := Label3D.new()
	label.position.y = 1.62
	label.text = "COUNCIL MINUTES  [G]"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 31
	label.pixel_size = 0.006
	label.outline_size = 8
	label.modulate = COLOR
	label.visibility_range_end = 22.0
	stand.add_child(label)
	points.append(stand.global_position)
	notices.append(label)

func read(game: Node3D, at: Vector3) -> bool:
	for i in points.size():
		if at.distance_squared_to(points[i]) > 6.25 or not game._street_visible(at, points[i].move_toward(at, 0.29)):
			continue
		var report: String = DESCRIPTIONS[i]
		if not filed.has(i):
			filed[i] = true
			notices[i].text = "MINUTES FILED  [G]"
			game.destination_map.sync_notices()
			game.score += 200
			game.sound.cue(true)
			report += "\nMINUTES    %d/%d  +200" % [filed.size(), DESCRIPTIONS.size()]
			if filed.size() == DESCRIPTIONS.size():
				game.score += 850
				game.wallet.award("Parks dept.",187,"park_notices-850")
				report += "    •    ALL MINUTES FILED +850"
			game._save_side_progress()
		game.message(report, 5.0)
		return true
	return false

