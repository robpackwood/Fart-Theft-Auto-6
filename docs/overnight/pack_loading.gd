extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/loading/"
const LIMITS:={
	"Shipment":AABB(Vector3(-.606,-.003,-.254),Vector3(1.212,.698,.508)),
	"RainStop":AABB(Vector3(-.815,.064,-.005),Vector3(1.63,2.091,.118)),
	"Arcade":AABB(Vector3(-4.083,.484,.02),Vector3(8.166,1.555,.36))
}

func _initialize()->void:
	var library:=Resource.new()
	for key:String in LIMITS:
		var mesh:=Kit.part(DIR,key,LIMITS[key],0,Vector2(.006,.024))
		if not mesh or mesh.get_meta("indices")[0]>18200 or mesh.get_meta("indices")[2]>600:
			push_error("Bad geometry "+key)
			quit(1)
			return
		# Wood is reserved for the shipment. Check the bevels as well.
		for file in 3:
			var raw:=FileAccess.get_file_as_bytes(DIR+key+str(file)+".office").to_float32_array()
			for k in range(9,raw.size(),Kit.FIELDS):
				if key!="Shipment" and raw[k] in [2.,3.]:
					push_error("Wood in the metalwork "+key)
					quit(1)
					return
		library.set_meta(key,mesh)
	for i in 24:
		var nameplate:="shelf%02d"%i
		var shot:=Image.load_from_file(DIR+nameplate+".png")
		if not shot or shot.get_size()!=Vector2i(1024,320) or shot.get_used_rect().size.y<100:
			push_error("Missing display "+nameplate)
			quit(1)
			return
		shot.convert(Image.FORMAT_RGBA8)
		shot.fix_alpha_edges()
		shot.generate_mipmaps()
		var image:=ImageTexture.create_from_image(shot)
		image.resource_name=nameplate
		library.set_meta(nameplate,image)
	var code:=ResourceSaver.save(library,"res://assets/detail/loading.res",ResourceSaver.FLAG_COMPRESS)
	if code==OK:print("PASS 24 Cycles shelf pairs and 3 warehouse assemblies")
	quit(code)
