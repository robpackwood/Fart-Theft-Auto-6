extends "res://docs/shops/fleet.gd"

const NAMES:=[
	"BREAKING WIND","KNOT ME","PULL MY FIN","GAS AHOY","GUST IN TIME",
	"WHO DEALT IT","RIP TIDE","TOOT SUITE","BOTTOMS UP","POOP DECK","SILENT RUNNING",
	"FERRY GASSY","WINDY PASSAGE","CAPTAIN'S LOG","BOWEL MOVEMENT","REAR ADMIRAL","PASSING GAS","LET 'ER RIP"
]

func draw()->void:
	page.draw_rect(Rect2(0,0,1024,128*20),Color.BLACK)
	for i in NAMES.size():
		text(NAMES[i],Rect2(51,128*i-3,932,132),Color.WHITE,.104)
	text("G A S    C I T Y",Rect2(132,128*18-2,760,127))
	text("ISLAND   FERRIES",Rect2(69,128*19-3,881,127))

func bake()->void:
	face.font_names=PackedStringArray(["Arial Black","Impact","Arial"])
	face.font_weight=900
	target.size=Vector2i(1024,128*20)
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	target.add_child(page)
	page.size=target.size
	page.draw.connect(draw)
	for i in 4:await RenderingServer.frame_post_draw
	var img:=target.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://.build-tools/displays")
	img.save_png("res://.build-tools/displays/boats.png")
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	var status:=ResourceSaver.save(ImageTexture.create_from_image(img),"res://assets/vessel_names.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("Baked vessel names ",img.get_size())
	quit(status)
