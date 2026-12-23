extends SceneTree

# Shoot the off-screen light for the mirrors on Puff Street. Use a throwaway
# test profile. Only the two saved Cubemaps belong in assets/materials.
const LOOK:=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
const FROM:=Vector3(-.48,1.58,1.67)
const SIZE:=512
var city:Node3D

func _initialize()->void:call_deferred("run")

func run()->void:
	var folder:=ProjectSettings.globalize_path("res://.build-tools/test-runs").simplify_path()
	if DisplayServer.get_name()=="headless" or not ProjectSettings.globalize_path("user://").simplify_path().begins_with(folder+"/"):
		quit(2)
		return
	seed(127)
	root.mode=Window.MODE_WINDOWED
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(SIZE*2,SIZE*2)
	city=load("res://main.tscn").instantiate()
	root.add_child(city)
	city.set_process(false)
	city.pacing.automatic=false
	city.game_interface.title_screen.hide()
	city.game_interface.gameplay.hide()
	city.player.hide()
	for person in city.people:person.hide()
	for car in city.cars:car.hide()
	for car in city.traffic:car.hide()
	city.camera.cull_mask=0xfffff
	city.camera.position=FROM
	city.camera.fov=90.
	city.camera.attributes=null
	print("Film size ",root.size)
	var day:bool=await expose("puff_day")
	city.city.change_time()
	var night:bool=await expose("puff_night")
	city.queue_free()
	await process_frame
	if day and night:print("PASS puff_cubes")
	quit(0 if day and night else 1)

func expose(label:String)->bool:
	var film:Array[Image]=[]
	for i in LOOK.size():
		var axis:Vector3=LOOK[i]
		var top:=Vector3.FORWARD if i==2 else Vector3.BACK if i==3 else Vector3.UP
		city.camera.look_at(FROM+axis,top)
		for j in 12:await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		print("Direction ",label,i," ",img.get_size())
		if img.get_width()!=img.get_height():return false
		img.convert(Image.FORMAT_RGB8)
		img.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
		if "--proofs" in OS.get_cmdline_user_args():img.save_png("user://view-"+label+str(i)+".png")
		# The texture sampler uses the outside of each plane.
		img.flip_x()
		img.generate_mipmaps()
		film.append(img)
	var tape:=Cubemap.new()
	if tape.create_from_images(film)!=OK:return false
	if ResourceSaver.save(tape,"user://"+label+".res",ResourceSaver.FLAG_COMPRESS)!=OK:return false
	var copy:=ResourceLoader.load("user://"+label+".res","Cubemap",ResourceLoader.CACHE_MODE_IGNORE) as Cubemap
	if not copy or copy.get_layers()!=6 or not copy.has_mipmaps():return false
	for i in 6:
		if copy.get_layer_data(i).get_data()!=film[i].get_data():return false
	return true
