extends SceneTree

const Pot := preload("res://scripts/casserole.gd")
var camera := Camera3D.new()
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,what:String) -> void:
	if ok:
		print("OK ",what)
	else:
		errors += 1
		push_error(what)

func picture(title:String) -> Image:
	for i in 3:await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if im.get_size()!=Vector2i(432,270):check(false,"Restaurant capture size "+str(im.get_size()))
	if "--save" in OS.get_cmdline_user_args():im.save_png("user://face-"+title+".png")
	return im

func compare(a:Image,b:Image,rect:Rect2i) -> float:
	var sum := .0
	for x in range(rect.position.x,rect.end.x,2):
		for y in range(rect.position.y,rect.end.y,2):
			var c := a.get_pixel(x,y)-b.get_pixel(x,y)
			sum += absf(c.r)+absf(c.g)+absf(c.b)
	return 4.*sum/rect.get_area()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	# Pixel probes use this exact grid even while the OS is completing
	# the transition from fullscreen or the display uses Retina scaling.
	root.content_scale_size = Vector2i(432,270)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size = root.content_scale_size
	root.msaa_3d = Viewport.MSAA_DISABLED
	var scene := Node3D.new()
	root.add_child(scene)
	scene.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0,.55,3.)
	camera.size = 1.46
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32,35,0)
	scene.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("242e39")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = .6
	world.environment.ambient_light_color = Color.WHITE
	scene.add_child(world)
	var pot := Pot.new().pot(1.)
	scene.add_child(pot)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.0)
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	var still := await picture("simmer")
	RenderingServer.global_shader_parameter_set("gas_portrait_time",1.57)
	var loud := await picture("bubble")
	var body := compare(still,loud,Rect2i(148,174,134,48))
	var lid := compare(still,loud,Rect2i(142,97,148,54))
	print("Crock and lid ",[body,lid])
	check(still.get_pixel(214,175).r>still.get_pixel(214,175).b+.16 and body<.004 and lid>.16,"Lid pops without moving the pot")
	pot.hide()
	var window := MeshInstance3D.new()
	window.mesh = BoxMesh.new()
	window.scale = Vector3(1.86,1.075,.05)
	window.position.y = .55
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://scripts/shop_window.gdshader")
	preload("res://scripts/surface_library.gd").rooms(surface)
	preload("res://scripts/surface_library.gd").glass(surface)
	surface.set_shader_parameter("stock_layout",11.)
	surface.set_shader_parameter("open_at_night",true)
	surface.set_shader_parameter("night",true)
	window.material_override = surface
	scene.add_child(window)
	var dinner := await picture("kitchen")
	var brands:Array[Image]=[dinner]
	for style in [14,15,18]:
		var set_id:int=preload("res://scripts/shopfront_set.gd").STOCK[style]
		surface.set_shader_parameter("stock_layout",float(set_id))
		var image:=await picture("restaurant"+str(style))
		for other in brands:
			check(compare(image,other,Rect2i(66,61,296,158))>.019,"Distinct display at trade "+str(style))
		brands.append(image)
		var second:int=preload("res://scripts/shopfront_set.gd").SECOND_BAY[set_id]
		surface.set_shader_parameter("stock_layout",float(second))
		var counter:=await picture("second-bay"+str(style))
		check(compare(counter,image,Rect2i(66,61,296,158))>.019,"Different views on either side of the restaurant door")
	surface.set_shader_parameter("stock_layout",9.)
	surface.set_shader_parameter("open_at_night",false)
	var shop := await picture("shelves")
	var difference := compare(dinner,shop,Rect2i(63,63,304,156))
	print("Dining window vs grocer ",difference)
	check(difference>.153,"Dinner service replaces stock behind the windows")
	surface.set_shader_parameter("stock_layout",11.)
	surface.set_shader_parameter("open_at_night",true)
	surface.set_shader_parameter("wet",true)
	var wet := await picture("wet")
	var rain := compare(dinner,wet,Rect2i(64,205,304,27))
	print("Wet glass ",rain)
	check(rain>.001,"Rain reaches the restaurant windows")
	window.hide()
	await counters(scene)
	await kitchen(scene)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",-1.)
	scene.queue_free()
	await process_frame
	await process_frame
	if not errors:print("PASS restaurant_render")
	quit(errors)

func counters(scene: Node3D) -> void:
	var stock := preload("res://assets/market_stock.res") as Texture2D
	var cards := preload("res://assets/market_cards.res") as Texture2D
	for atlas in [stock,cards]:
		var scan:Image=atlas.get_image()
		var marks:={}
		var count:=0
		var area:=scan.get_size()/Vector2i(4,6)
		for i in 24:
			var corner:=Vector2i(i%4,i/4)*area
			var tile:=scan.get_region(Rect2i(corner,area))
			marks[hash(tile.get_data())]=true
			for y in range(0,area.y,4):
				for x in range(0,area.x,4):
					var color:=tile.get_pixel(x,y)
					if color.a>.4 and color.r>.1:
						count+=1
		check(marks.size()==24 and count>area.x*area.y*.14 and scan.has_mipmaps(),"Each counter and card has independent artwork and mipmaps")
	var wall:=MultiMeshInstance3D.new()
	var m:=MultiMesh.new()
	m.mesh=BoxMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.use_custom_data=true
	m.instance_count=1
	m.set_instance_color(0,Color.WHITE)
	m.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(11.5,3.22,11.5)),Vector3(0,1.61,-5.695)))
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://scripts/island_trim.gdshader")
	finish.set_shader_parameter("stores",true)
	finish.set_shader_parameter("stock_sheet",stock)
	finish.set_shader_parameter("card_sheet",cards)
	finish.set_shader_parameter("stone",preload("res://assets/materials/white_stucco_02_diff.jpg"))
	wall.material_override=finish
	wall.multimesh=m
	scene.add_child(wall)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.fov=33.
	camera.position=Vector3(-3.275,1.31,2.42)
	var swatch:=Rect2i(46,58,340,169)
	m.set_instance_custom_data(0,Color(.65,.45,.29,4./383.))
	var cheese:=await picture("cheese")
	m.set_instance_custom_data(0,Color(.65,.45,.29,(7.*16.+4.)/383.))
	var sliced:=await picture("sandwich")
	m.set_instance_custom_data(0,Color(.65,.45,.29,(7.*16.+1.)/383.))
	var empty:=await picture("plain")
	m.set_instance_custom_data(0,Color(.65,.45,.29,(23.*16.+8.)/383.))
	var other:=await picture("blank")
	var stock_delta:=compare(cheese,sliced,swatch)
	var active_delta:=compare(sliced,empty,swatch)
	var empty_delta:=compare(other,empty,swatch)
	print("Two delis, unsigned wall, hidden storefront ",[stock_delta,active_delta,empty_delta])
	check(stock_delta>.08 and active_delta>.08 and empty_delta<.005,"Window stock follows both the brand and the street-facing sign")
	# An unsigned apartment or office gets the window treatments from its
	# own directory tile. A signed business keeps its original display.
	const Finishes=preload("res://scripts/surface_library.gd")
	Finishes.rooms(finish)
	Finishes.glass(finish)
	finish.set_shader_parameter("drapery",preload("res://assets/detail/drapery.res"))
	m.set_instance_custom_data(0,Color(.65,.45,.29,0.))
	var usage:=Image.create(96,96,false,Image.FORMAT_R8)
	usage.fill(Color.BLACK)
	var occupancy:=ImageTexture.create_from_image(usage)
	finish.set_shader_parameter("occupancy",occupancy)
	var retail:=await picture("retail")
	var variants:Array[Image]=[retail]
	var smallest:=1.
	for i in 8:
		usage.set_pixel(48,47,Color(float(i+1)/255.,0.,0.))
		occupancy.update(usage)
		var pane:=await picture("interior%d"%i)
		for prior:Image in variants:
			smallest=minf(smallest,compare(prior,pane,swatch))
		variants.append(pane)
	print("Minimum room difference ",smallest)
	check(smallest>.008,"All four curtain and four blind treatments differ from each other and retail")
	m.set_instance_custom_data(0,Color(.65,.45,.29,4./383.))
	var labelled:=await picture("signed")
	usage.fill(Color.BLACK)
	occupancy.update(usage)
	var restored:=await picture("restored")
	check(compare(labelled,restored,swatch)<.005,"A signed deli keeps its own stock")
	m.set_instance_custom_data(0,Color(.65,.45,.29,0.))
	var unassigned:=await picture("unassigned")
	check(compare(unassigned,retail,swatch)<.005,"An unassigned tile restores the generic display")
	wall.hide()
	var carton:=preload("res://scripts/takeout.gd").new().carton()
	scene.add_child(carton)
	camera.position=Vector3(0.,.017,.774)
	var marked:=await picture("marked")
	var plain:=Image.create(16,16,false,Image.FORMAT_L8)
	plain.fill(Color.BLACK)
	carton.material_override.set_shader_parameter("stamp",ImageTexture.create_from_image(plain))
	var blank:=await picture("unmarked")
	var result:=compare(marked,blank,Rect2i(117,91,198,85))
	print("Restaurant stamp ",result)
	check(result>.12,"The delivery carton shows the restaurant stamp")

func kitchen(scene:Node3D)->void:
	var room:=preload("res://scripts/kitchen_set.gd").new()
	scene.add_child(room)
	room.build()
	room.eye.make_current()
	for i in 3:room.cook(i,1.44,.0,.0,.0)
	var warm:=await picture("kitchen-range")
	room.cook(1,1.44,.0,.5,1.)
	var spill:=await picture("kitchen-pop")
	var row:=PackedColorArray()
	for n in 3:
		var screen:=room.eye.unproject_position(Vector3((n-1)*.52,1.03,.14))
		var at:=Vector2i(screen*Vector2(warm.get_size())/root.get_visible_rect().size)
		row.append(warm.get_pixelv(at))
	print("Burner colors ",row)
	check(row[0].r>row[0].g*1.25 and row[1].g>row[1].r*1.2 and row[2].r>row[2].b*1.4,"Red, teal and yellow pans are distinct")
	var middle:=compare(warm,spill,Rect2i(168,61,96,78))
	var left:=compare(warm,spill,Rect2i(24,61,84,78))
	print("Lid lift middle and left ",[middle,left])
	check(middle>.082 and left<.012,"One vent animates its own lid and leaves the other pans alone")
