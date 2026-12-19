extends Node

const SKYLINE_TITLE := "Rain Reserve Skyline"
const MEMORIAL_TITLE := "Unknown Muffler Panorama"
const STICKER_STOP_COUNT := 8
var shots: Array[Vector3] = [
	Vector3(34.5, 1.4, 12.5), Vector3(11.5, 2.0, 34.5), Vector3(-80.5, 1.0, -34.5),
	Vector3(64.53, 1.73, -18.542), Vector3(-73.47, 1.73, 27.458),
	Vector3(-34.5, 2.42, -16.97),
	Vector3(51.45, 1.59, -83.6), Vector3(28.37, 2.18, 30.05)
]
const TITLES := ["Museum of Bad Science", "Municipal Breeze", "Suspicious Freight", "Downtown street plaque", "Freight District street plaque", "Silent But Deadly marquee", "North Forecast Office", "Public Clothesline", SKYLINE_TITLE, MEMORIAL_TITLE]
# The two roadside boards face the street along the X axis.
const BOARD_HALF_WIDTH := {6: 0.545, 7: 0.91}
var index := 0
var game: Node3D

func caption() -> String:
	return "PHOTO TOUR COMPLETE" if index == shots.size() else "PHOTO TOUR %d/%d · %s" % [index + 1, shots.size(), TITLES[index]]

func framing_hint(camera: Camera3D) -> String:
	if index >= shots.size():
		return ""
	var target := shots[index]
	if index == STICKER_STOP_COUNT and camera.global_position.y < target.y + 0.42:
		return "Raise the camera to frame the rooftop [UP]"
	if camera.global_position.distance_to(target) > 26.0:
		return "Move closer to the landmark"
	if camera.is_position_behind(target):
		return "Bring the landmark into frame"
	var pixel := camera.unproject_position(target)
	var frame := camera.get_viewport().get_visible_rect().grow(-32.0)
	if not frame.has_point(pixel):
		return "Bring the landmark into frame"
	if TITLES[index] == MEMORIAL_TITLE:
		if camera.global_position.z >= target.z - 1.35:
			return "Frame the memorial from the north path"
		var skyline := Vector3(103.5, 14.0, 152.0)
		if camera.is_position_behind(skyline) or not frame.has_point(camera.unproject_position(skyline)):
			return "Keep the skyline above the memorial in frame"
	if BOARD_HALF_WIDTH.has(index):
		var edge := Vector3.BACK * float(BOARD_HALF_WIDTH[index])
		for endpoint: Vector3 in [target - edge, target + edge]:
			if camera.is_position_behind(endpoint) or not frame.has_point(camera.unproject_position(endpoint)):
				return "Fit the whole sign inside the frame"
	var clear: Vector3 = game.city.camera_clearance(camera.global_position, target, game.vehicle_obstacles)
	if clear.distance_squared_to(target) > 0.25:
		return "Find a clear view of the landmark"
	return ""

func accept(camera: Camera3D) -> void:
	if index >= shots.size() or not framing_hint(camera).is_empty():
		return
	index += 1
	game.wallet.award("Photo tour",95,"photo-%d"%index)
	if index == 3:
		game.score += 1200
	elif index == 5:
		game.score += 650
	elif index == 6 or index == STICKER_STOP_COUNT:
		game.score += 450
	if TITLES[index - 1] == SKYLINE_TITLE:
		game.score += 600
		game.radio.queue_bulletin("TOURISM DESK: The new skyline photo has been approved. The rain tank asks that its soup warning remain in the picture.")
	elif TITLES[index - 1] == MEMORIAL_TITLE:
		game.score += 350
		game.radio.queue_bulletin("TOURISM DESK: The Unknown Muffler portrait is in. For once, the subject held still and didn't rattle.")
	game._save_side_progress()
