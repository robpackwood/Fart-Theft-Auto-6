extends SceneTree
# Run like lettering.gd. A single mask holds the municipal door lettering,
# a hand-drawn police shield, three fleet numbers and the department motto.
var target:=SubViewport.new()
var page:=Control.new()
var face:=SystemFont.new()

func _initialize()->void:
	call_deferred("bake")

func text(s:String,r:Rect2,ink:=Color.WHITE,slant:=.0)->void:
	var size:=222
	var words:=face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var aspect:=Vector2(r.size.x/words.x,r.size.y/size)
	var x:=Vector2(aspect.x,0.)
	var y:=Vector2(-slant*aspect.y,aspect.y)
	page.draw_set_transform_matrix(Transform2D(x,y,r.position+Vector2(-r.size.y*slant*.39,.86*r.size.y)))
	page.draw_string(face,Vector2.ZERO,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink)
	page.draw_set_transform_matrix(Transform2D.IDENTITY)

func star(center:Vector2,r:float,ink:Color)->void:
	var pts:=PackedVector2Array()
	for j in 10:pts.append(center+Vector2.UP.rotated(j*PI/5.)*r*(1. if j%2==0 else .475))
	page.draw_colored_polygon(pts,ink)

func draw()->void:
	page.draw_rect(Rect2(0,0,1536,1024),Color.BLACK)
	text("POLICE",Rect2(51,16,1425,281),Color.WHITE,.2)
	var center:=Vector2(288,607)
	var rim:=PackedVector2Array()
	for sign_dir:float in [1.,-1.]:
		var side:=PackedVector2Array([Vector2(0,-243),Vector2(53,-219),Vector2(99,-212),Vector2(143,-220),Vector2(178,-233),Vector2(224,-158),Vector2(198,-106),Vector2(196,-23),Vector2(199,38),Vector2(185,86),Vector2(153,132),Vector2(98,181),Vector2(59,203),Vector2(0,242)])
		if sign_dir<0.:side.reverse()
		for p in side:rim.append(Vector2(p.x*sign_dir,p.y))
	for step in 5:
		var pts:=PackedVector2Array()
		for p in rim:pts.append(center+p*[1.,.963,.91,.89,.82][step])
		page.draw_colored_polygon(pts,Color.WHITE if step%2==0 else Color.BLACK)
	page.draw_circle(center+Vector2(0,25),126.,Color.BLACK)
	page.draw_circle(center+Vector2(0,25),111.,Color.WHITE,false,4.,true)
	for x:float in [-128.,128.]:star(center+Vector2(x,-147.),22.,Color.BLACK)
	text("GAS CITY",Rect2(189,436,198,69),Color.BLACK)
	star(center+Vector2(0,24),101.,Color.WHITE)
	for k in [-1,0,1]:
		var trail:=PackedVector2Array()
		for j in 26:
			trail.append(center+Vector2(k*22.+sin(.271*j+1.3*k)*5.,54.-2.56*j-7.*(1.-absf(k))))
		page.draw_polyline(trail,Color.BLACK,9.,true)
	for i in 3:
		text("%02d"%(i+1),Rect2(674+i*286,340,213,189),Color.WHITE,.14)
	text("G A S   C I T Y",Rect2(648,565,852,130))
	text("TO SERVE AND DETECT",Rect2(651,770,854,94))
	text("AIR QUALITY DIVISION",Rect2(617,894,873,92),Color.WHITE,.15)

func bake()->void:
	face.font_names=PackedStringArray(["Impact","Arial Black","Arial"])
	face.font_weight=900
	target.size=Vector2i(1536,1024)
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	target.add_child(page)
	page.size=target.size
	page.draw.connect(draw)
	for i in 4:await RenderingServer.frame_post_draw
	var img:=target.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://.build-tools/displays")
	img.save_png("res://.build-tools/displays/fleet.png")
	img.convert(Image.FORMAT_L8)
	img.generate_mipmaps()
	var status:=ResourceSaver.save(ImageTexture.create_from_image(img),"res://assets/department.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("Baked department ",img.get_size())
	quit(status)
