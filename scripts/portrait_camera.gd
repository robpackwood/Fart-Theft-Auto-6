extends RefCounted

# This camera moves around the frozen head, leaving the tour's orbit and
# lens untouched. The portrait material is also shared with the car cabin.
const CAPTIONS := ["Caught in the act", "Wasn't me", "Hold it in", "Yep, that was me", "Never trust a fart"]
const CUES := [Vector4.ZERO, Vector4(0,.32,0,0), Vector4(0,.88,0,1), Vector4(0,0,.9,0), Vector4.ZERO]
const LENSES := [43.,29.,20.]
var hero: Node3D
var face: MeshInstance3D
var yaw := 0.
var elevation := .09
var radius := 1.08
var shift := Vector2.ZERO
var look := 0
var lens := 1

func open(game: Node3D) -> bool:
	if game.current_car or not game.player.visible:
		return false
	hero = game.player.get_meta("cartoon_hero")
	face = hero.face
	var front := face.global_basis.z
	var initial := atan2(front.x,front.z)
	var best := 0.
	# Walking along a wall should never put the lens inside the player.
	for offset: float in [.27,-.27,.62,-.62,1.05,-1.05,1.59,-1.59,PI]:
		var azimuth := initial+offset
		var space := _eye(game,azimuth,elevation,radius).distance_to(_focus())
		if space>best:
			yaw = azimuth
			best = space
		if best>radius*.96: break
	if best<.45:
		finish()
		return false
	update(game,Vector2.ZERO,0.,0.,0.,0.)
	return true

func pose(by: int) -> void:
	look = posmod(look+by,CAPTIONS.size())
	face.pose_alarm = float(look==4)
	face.finish.set_shader_parameter("pose_time",.79 if look>0 else -1.)
	face.finish.set_shader_parameter("effort",CUES[look] if look>0 else hero.mood)
	face.update_expression()

func finish() -> void:
	if is_instance_valid(face):pose(-look)
	hero = null
	face = null

func _focus() -> Vector3:
	return face.to_global(Vector3(.0,.069,.035))

func _eye(game: Node3D, azimuth: float, y: float, distance: float) -> Vector3:
	var at := _focus()
	var offset := Vector3(sin(azimuth),y,cos(azimuth)).normalized()*distance
	return game.city.camera_clearance(at,at+offset,game.vehicle_obstacles,null)

func update(game: Node3D, pan: Vector2, turn: float, tilt: float, zoom: float, dt: float) -> void:
	var camera: Camera3D = game.camera
	var target := _focus()
	var angle := yaw+turn*dt*1.69
	var height := clampf(elevation+tilt*dt,-.65,1.15)
	var distance := clampf(radius-zoom*dt*.92,.59,2.6)
	var eye := _eye(game,angle,height,distance)
	if eye.distance_squared_to(target)<.45*.45:
		eye = _eye(game,yaw,elevation,radius)
	else:
		yaw = angle
		elevation = height
		radius = distance
	shift = (shift+pan*.26*dt).clamp(Vector2(-.42,-.15),Vector2(.42,.55))
	camera.fov = LENSES[lens]
	camera.position = eye
	var right := Vector3(cos(yaw),0,-sin(yaw))
	var up := (eye-target).normalized().cross(right)
	if eye.distance_squared_to(target)>.01:
		camera.look_at(target+right*shift.x-up*shift.y,Vector3.UP)
	game.view_lens.set_shader_parameter("focus_distance",eye.distance_to(face.to_global(Vector3(0,.11,.098))))
	game.view_lens.set_shader_parameter("aperture",.58)
