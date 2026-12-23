extends SceneTree

# Bake one small mipmapped mask for both illuminated title signs.
# Run in a windowed Godot session from the project root.
func _initialize()->void:call_deferred("run")

func run()->void:
	var board:=SubViewport.new()
	board.size=Vector2i(1024,192)
	board.transparent_bg=true
	board.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(board)
	var letters:=Label.new()
	letters.add_theme_font_override("font",preload("res://assets/type/BarlowCondensed-ExtraBold.ttf"))
	letters.add_theme_font_size_override("font_size",144)
	letters.text="SLIDER PALACE"
	board.add_child(letters)
	await RenderingServer.frame_post_draw
	var ink:=board.get_texture().get_image()
	var bounds:=ink.get_used_rect()
	if bounds.end.x>=board.size.x or bounds.end.y>=board.size.y or bounds.size.x<400:
		push_error("Sign outside board %s"%bounds)
		quit(1)
		return
	ink=ink.get_region(bounds)
	ink.generate_mipmaps()
	var error:=ResourceSaver.save(ImageTexture.create_from_image(ink),"res://assets/detail/palace.res",ResourceSaver.FLAG_COMPRESS)
	print("Title mask ",bounds," / ",error_string(error))
	quit(error)
