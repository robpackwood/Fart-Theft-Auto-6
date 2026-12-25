extends SceneTree

# Render the small settings previews from this release's own title captures.
# Run with godot --headless --path . --script res://docs/title-prints.gd
const Title:=preload("res://scripts/title_backdrop.gd")
const SIZE:=Vector2i(768,432)

func _initialize()->void:
	var image:=Image.create_empty(SIZE.x*3,SIZE.y*3,false,Image.FORMAT_RGB8)
	for i in Title.VIEWS.size():
		var frame:=Image.load_from_file(ProjectSettings.globalize_path(Title.VIEWS[i]))
		if not frame or frame.get_size()!=Vector2i(3840,2160):
			push_error("Expected a 4K title capture for "+Title.VIEWS[i])
			quit(1)
			return
		frame.convert(Image.FORMAT_RGB8)
		frame.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
		image.blit_rect(frame,Rect2i(Vector2i.ZERO,SIZE),Vector2i(i%3,i/3)*SIZE)
	var path:="res://assets/type/title-prints.res"
	var status:=ResourceSaver.save(ImageTexture.create_from_image(image),path,ResourceSaver.FLAG_COMPRESS)
	print("Title previews ",path," ",error_string(status))
	quit(status)
