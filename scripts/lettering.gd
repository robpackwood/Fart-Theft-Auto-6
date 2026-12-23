extends RefCounted

# Physical letters stay in the world when the player walks away. Keep
# interaction hints and changing HUD text on their own, shorter ranges.
var typeface: Font
var _street_fonts := {}
var _boards: Array[Label3D] = []
var _last_view := Vector3.INF
var _last_direction := Vector3.ZERO
var _native_fade := RenderingServer.get_current_rendering_method() == "forward_plus"

func _init() -> void:
	typeface = _street_font(ThemeDB.fallback_font)

func prepare_world(game: Node) -> void:
	if not _native_fade: return
	# Many labels are restyled after creation, including billboards,
	# crossings and mission hints. Bind their final faces only once.
	for label: Label3D in game.find_children("*", "Label3D", true, false):
		filter_label(label)

func filter_label(label: Label3D) -> void:
	label.font = _street_font(label.font)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

# Venue signs share the UI's slanted headings and imported typefaces.
# Keep the slant and size, but filter the glyphs as they shrink in the
# distance. One copy per face keeps the original UI atlas untouched.
func _street_font(source: Font) -> Font:
	if not source:
		return typeface
	if _street_fonts.has(source):
		return _street_fonts[source]
	var face := source
	if source is FontVariation and source.base_font:
		face = source.duplicate()
		face.base_font = _street_font(source.base_font)
	elif (source is FontFile or source is SystemFont) and (_native_fade or not source.generate_mipmaps):
		face = source.duplicate()
		face.generate_mipmaps = true
		if _native_fade:
			# A distance field retains the inside corners of letters even
			# at a shop door. Keep a generous border for outlined captions.
			face.multichannel_signed_distance_field = true
			face.msdf_pixel_range = 32
			face.msdf_size = 96
	_street_fonts[source] = face
	_street_fonts[face] = face
	return face

func mount(label: Label3D, reach: float) -> void:
	filter_label(label)
	label.visibility_range_end = reach
	if _native_fade:
		label.visibility_range_end_margin = reach * 0.28
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	else:
		_boards.append(label)

func update(camera: Camera3D) -> void:
	if _boards.is_empty() or not camera:
		return
	# Compatibility has no instance fades. Only touch label meshes whose
	# opacity changes. The advance is much smaller than a single fade step.
	var eye := camera.global_position
	var direction := -camera.global_basis.z
	if eye.distance_squared_to(_last_view) < 0.01 and direction.dot(_last_direction) > 0.9999:
		return
	_last_view = eye
	_last_direction = direction
	for board in _boards:
		var to_sign := board.global_position - eye
		var reach := board.visibility_range_end
		var distance_sq := to_sign.length_squared()
		if distance_sq > reach * reach or direction.dot(to_sign) < -3.0:
			continue
		if board.billboard == BaseMaterial3D.BILLBOARD_DISABLED and to_sign.dot(board.global_basis.z) > 0.0:
			continue
		var opacity := 1.0 - smoothstep(reach * 0.72, reach, sqrt(distance_sq))
		if absf(opacity - board.modulate.a) < 0.012:
			continue
		board.modulate.a = opacity
		if board.outline_size > 0:
			board.outline_modulate.a = opacity
