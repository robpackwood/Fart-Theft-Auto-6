extends "res://docs/portraits/compile.gd"

func _initialize() -> void:
	var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json")).cast
	for actor in ["finger","singer"]:
		var preset: Dictionary = cast.lead if actor=="finger" else cast.singer
		var path := "res://.build-tools/detail/players/"
		build(actor,preset,true,path)
		build(actor+"_groom",preset,false,path)
	quit()
