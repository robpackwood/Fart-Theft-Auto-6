extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/billboards/"
const LIMITS:=AABB(Vector3(-1.193,.13,-.162),Vector3(2.386,2.242,.447))

func _initialize()->void:
	var cabinet:=Kit.part(DIR,"Board",LIMITS,0,Vector2(.006,.026))
	if not cabinet or cabinet.get_meta("indices")[0]>24000 or cabinet.get_meta("indices")[2]>300:
		push_error("Invalid billboard geometry")
		quit(1)
		return
	var seen:={}
	for i in range(13):
		var file:="print%02d"%i
		var print_image:=Image.load_from_file(DIR+file+".png")
		if not print_image or print_image.get_size()!=Vector2i(640,640):
			push_error("Missing "+file)
			quit(1)
			return
		var used:=print_image.get_used_rect()
		var id:=FileAccess.get_md5(DIR+file+".png")
		if seen.has(id) or used.size.x<260 or used.size.y<260 or used.position.x<4 or used.position.y<4 or used.end.x>636 or used.end.y>636:
			push_error("Check square framing and alpha on "+file+" "+str(used))
			quit(1)
			return
		seen[id]=true
		print_image.convert(Image.FORMAT_RGBA8)
		print_image.fix_alpha_edges()
		print_image.generate_mipmaps()
		var ink:=ImageTexture.create_from_image(print_image)
		ink.resource_name=file
		cabinet.set_meta(file,ink)
	var code:=ResourceSaver.save(cabinet,"res://assets/detail/billboards.res",ResourceSaver.FLAG_COMPRESS)
	if code==OK:print("PASS 13 studio plates and one cabinet")
	quit(code)
