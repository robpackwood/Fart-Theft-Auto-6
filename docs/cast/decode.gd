extends SceneTree
# Read the displacement as data, before any material colour interpretation.
func _initialize() -> void:
	var dir := ProjectSettings.globalize_path("res://.build-tools/cast/scan/")
	var img := Image.load_from_file(dir+"Infinite-Level_02_Disp_NoSmoothUV-4096.jpg")
	if not img or img.get_size()!=Vector2i(4096,4096):
		quit(1)
		return
	img.convert(Image.FORMAT_L8)
	var out := FileAccess.open(dir+"displacement.raw",FileAccess.WRITE)
	out.store_buffer(img.get_data())
	out.close()
	quit()
