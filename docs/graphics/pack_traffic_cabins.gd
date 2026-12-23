extends "res://docs/graphics/vehicle_pack.gd"

const WAGON := preload("res://scripts/vehicle_wagon.gd")
const MATERIALS := ["hide","suede","worn","cloth","work"]
const PANELS := ["dual","rally","radio","utility","wide","pod"]

func _initialize() -> void:
	source = "res://.build-tools/graphics/traffic_cabins/"
	var styles := FileAccess.get_file_as_string(source+"finishes.txt").strip_edges().split("\n")
	if styles.size()!=11:
		quit(1)
		return
	var fleet := Resource.new()
	for id in styles.size():
		var description := styles[id].split(" ")
		if description.size()!=4 or not cabin(fleet,id,description):
			quit(1)
			return
	# Recut the lowered floor, the glazing and the revised parcel shelf.
	var estate := WAGON.new()
	var shells := [estate.shell,estate.windows,preload("res://scripts/vehicle_trim.gd").new().estate]
	for side: float in [-1.,1.]:
		for k in shells.size():
			var cut := Door.generate(shells[k],Transform3D.IDENTITY,10,side)
			if cut.get_meta("count") < 2 or not save(cut,Door.path_for(10,side,k)):
				quit(1)
				return
	if not save(fleet,"res://assets/detail/traffic_cabins.res"):
		quit(1)
		return
	print("PASS Traffic cabins")
	quit()

func cabin(fleet: Resource, id: int, description: PackedStringArray) -> bool:
	var label := description[0]
	if description[2] not in MATERIALS or description[3] not in PANELS:
		return false
	var trim := Resource.new()
	trim.resource_name = label
	trim.set_meta("fabric",MATERIALS.find(description[2]))
	trim.set_meta("deck",PANELS.find(description[3]))
	trim.set_meta("light",Color(description[1]))
	var triangles := 0
	for key: String in ["Cabin","Instruments","Steering"]:
		var draw := ArrayMesh.new()
		draw.resource_name = label+" "+key
		append(draw,label+key,false,false,label+"Mid" if key=="Cabin" else "")
		if draw.get_surface_count()!=1 or draw.get_aabb().size.length()>5.:
			return false
		triangles += floori(draw.surface_get_array_index_len(0)/3.)
		trim.set_meta(key,draw)
	if triangles < 10000 or triangles > 28000:return false
	fleet.set_meta("design_%d"%id,trim)
	print(id," ",label," ",triangles," triangles")
	return true
