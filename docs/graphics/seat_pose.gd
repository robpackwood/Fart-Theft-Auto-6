extends SceneTree

const Riders := preload("res://scripts/rider_clothes.gd")
const ROOT := "res://.build-tools/graphics/forearms/"

func array(p:Vector3)->Array:
	return [p.x,p.y,p.z]

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var out:={}
	var driver:=Riders.new()
	for s:float in [-1.,1.]:
		var hand:=driver.wrist_point(s)
		for style in ["finger","singer","jacket"]:
			var shoulder:=Vector3(s*(.148 if style=="singer" else .169),-.097,.008)
			var elbow:=Riders.joint(shoulder,hand,s)
			var name:String=style+("_left" if s<0. else "_right")
			out[name]=[array(shoulder),array(elbow),array(hand)]
			print(name," ",out[name])
	var file:=FileAccess.open(ROOT+"driver.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	file.close()
	print("PASS driver poses")
	quit()
