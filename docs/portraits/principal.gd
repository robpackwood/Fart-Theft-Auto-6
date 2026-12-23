extends "res://docs/portraits/compile.gd"

func _initialize():
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RAW+"data.json"))
	build("finger",data.cast.lead,true)
	build("finger_groom",data.cast.lead,false)
	if "detail" in OS.get_cmdline_user_args():
		build("singer",data.cast.singer,true)
	quit()
