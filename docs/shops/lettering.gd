extends SceneTree
# Print the window cards at build time. Signage is baked in the same
# order as ShopDirectory.ISLAND so the whole island uses one sampler.
const COPY := [
	["LET IT BRIE","If you cut it,","you bought it."],
	["FARM TO TOOT","Fresh peas.","Stand upwind."],
	["BEANS TO GO","Please lower","all four windows."],
	["TRUFFLE TROUBLE","May contain nuts.","Will contain gas."],
	["SPLIT SEAM?","No judgement.","We've heard worse."],
	["WINDPROOF","From the outside,","anyway."],
	["GAS RECEIPTS","You dealt it.","We'll deduct it."],
	["SHHH...","Our pastrami","is cured. You're not."],
	["HOT AIR","What gives our","croissants lift?"],
	["DUVET SALE","Buy one.","Trap a loved one."],
	["FRESH BATCH","Hear that?","The oven's ready."],
	["SELF SERVE","You pump it.","We deny it."],
	["FREE LESSON","Already play","the trouser tuba?"],
	["POKER NIGHT","Keep a straight face.","Blame the dealer."],
	["WINE PAIRING","May we suggest","a nice Pinot Phew?"],
	["TANGO FOR TWO","It takes two.","It only takes one."],
	["EAU DE NO","For when the dog","has an alibi."],
	["RUNNING SHOES","For a quick exit","after a slow leak."],
	["EXTRA BEANS","Our apologies","to the carpool."],
	["VINTAGE DENIM","Every pair has","a story. Some linger."],
	["FREE AIR","We know a guy.","Bring a balloon."],
	["SOUP OF THE DAY","Pea soup now.","Pea-you later."],
	["SOFA SALE","Find a cushion","that can keep a secret."],
	["FAMILY RECIPE","Passed down","through generations."]
]
var page := Control.new()
var target := SubViewport.new()
var heavy := SystemFont.new()
var plain := SystemFont.new()

func _initialize():
	call_deferred("print_cards")

func line(words:String, center:Vector2, width:float, size:int, bold:bool, ink:float) -> void:
	var font:=heavy if bold else plain
	var measure:=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	if measure.x>width:
		size=floori(size*width/measure.x)
		measure=font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var at:=center-Vector2(round(measure.x*.5),0)
	page.draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(ink,ink,ink))

func cards():
	page.draw_rect(Rect2(0,0,2048,2304),Color.BLACK)
	for i in COPY.size():
		var pos:=Vector2((i%4)*512,(i/4)*384)
		page.draw_rect(Rect2(pos+Vector2(12,12),Vector2(488,360)),Color(.82,.82,.82),false,4)
		page.draw_rect(Rect2(pos+Vector2(21,21),Vector2(470,342)),Color(.47,.47,.47),false,2)
		var mid:=pos+Vector2(256,0)
		line("•   GAS CITY   •",mid+Vector2(0,78),320,29,false,.72)
		line(COPY[i][0],mid+Vector2(0,163),425,78,true,1.)
		for side:float in [-1.,1.]:
			page.draw_line(mid+Vector2(side*19,192),mid+Vector2(side*174,192),Color(.8,.8,.8),3)
		page.draw_circle(mid+Vector2(0,192),6.,Color.WHITE)
		line(COPY[i][1],mid+Vector2(0,255),434,43,false,.94)
		line(COPY[i][2],mid+Vector2(0,312),434,43,false,.94)

func logo():
	page.draw_rect(Rect2(0,0,640,320),Color.BLACK)
	for i in [0,1]:
		page.draw_rect(Rect2(13+8*i,13+8*i,614-16*i,294-16*i),Color.WHITE,false,4-2*i)
	var ink:=Color.WHITE
	var center:=Vector2(320,103)
	page.draw_rect(Rect2(273,86,94,32),ink)
	page.draw_line(Vector2(262,89),Vector2(378,89),ink,10)
	page.draw_line(Vector2(271,78),Vector2(369,78),ink,6)
	page.draw_line(Vector2(311,70),Vector2(329,70),ink,7)
	for offset in [-21,1,23]:
		var fan:=PackedVector2Array()
		for point in 15:
			fan.append(Vector2(320+offset+3.7*sin(.306*point),61.-1.83*point))
		page.draw_polyline(fan,ink,4.5,true)
	line("THE DUTCH OVEN",Vector2(320,206),541,94,true,1.)
	line("OPEN ALL NIGHT  •  SO ARE THE WINDOWS",Vector2(320,264),546,29,false,1.)

func capture(label:String):
	for i in 3:await RenderingServer.frame_post_draw
	var image:=target.get_texture().get_image()
	image.save_png("res://.build-tools/displays/"+label+".png")
	image.convert(Image.FORMAT_L8)
	image.generate_mipmaps()
	var status:=ResourceSaver.save(ImageTexture.create_from_image(image),"res://assets/"+label+".res",ResourceSaver.FLAG_COMPRESS)
	if status!=OK:push_error("Could not save "+label)
	print("Baked ",label," ",image.get_size())

func print_cards():
	assert(COPY.size()==preload("res://scripts/shop_directory.gd").ISLAND.size())
	heavy.font_names=PackedStringArray(["Impact","Arial Black","Arial"])
	heavy.font_weight=900
	plain.font_names=PackedStringArray(["Georgia","Arial"])
	plain.font_weight=700
	target.size=Vector2i(2048,2304)
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	target.add_child(page)
	page.size=target.size
	page.draw.connect(cards)
	await capture("market_cards")
	page.draw.disconnect(cards)
	target.size=Vector2i(640,320)
	page.size=target.size
	page.draw.connect(logo)
	page.queue_redraw()
	await capture("dutch_stamp")
	target.queue_free()
	await process_frame
	await process_frame
	quit()
