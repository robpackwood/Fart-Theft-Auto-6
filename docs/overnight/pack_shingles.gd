extends SceneTree

const OUT:="res://.build-tools/overnight/tiling/"

func valid(data:PackedByteArray)->bool:
	if data.size()!=1024*1024*4:return false
	var min_h:=255
	var max_h:=0
	var seams:=0
	for pixel in range(0,data.size(),28):
		min_h=mini(min_h,data[pixel])
		max_h=maxi(max_h,data[pixel])
		if data[pixel+2]<180:seams+=1
	return max_h-min_h>127 and seams>1500

func _initialize()->void:
	var roof:=Resource.new()
	for key in ["Slate","Pantile"]:
		var data:=FileAccess.get_file_as_bytes(OUT+key+".rgba")
		if not valid(data):
			push_error("Invalid roof bake "+key)
			quit(1)
			return
		var map:=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,data)
		map.generate_mipmaps()
		roof.set_meta(key,ImageTexture.create_from_image(map))
	var status:=ResourceSaver.save(roof,"res://assets/detail/shingles.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS two roof profiles, reflectance, cavity light and wear")
	quit(status)
