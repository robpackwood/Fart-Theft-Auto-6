extends SceneTree

# Four west/east projections at midday, then the same four after dark.
# A wide lens covers the oblique angle from the front door. Sample only
# the background, using the jamb, moving viewer and sill in the room.
func _initialize()->void:
	call_deferred("_capture")

func _capture()->void:
	seed(127)
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.pacing.automatic=false
	game.camera.near=.05
	game.camera.fov=112.
	game.camera.keep_aspect=Camera3D.KEEP_HEIGHT
	game.game_interface.title_screen.hide()
	game.player.hide()
	for person in game.people:person.hide()
	var center:Vector3=game.city.island.suburbs.home.lot.position
	var views:Array[Image]=[]
	var verbose:bool="proof" in OS.get_cmdline_user_args()
	for night in 2:
		if game.city.night!=(night==1):game.city.change_time()
		for s:float in [-1.,1.]:
			for bay:float in [-1.,1.]:
				var origin:=center+Vector3(5.56*s,1.715,1.911*bay)
				game.camera.position=origin
				game.camera.look_at(origin+Vector3.RIGHT*s)
				for tick in 14:await RenderingServer.frame_post_draw
				var view:=root.get_texture().get_image()
				if verbose:view.save_png("user://view-yard%d.png"%views.size())
				view.convert(Image.FORMAT_RGB8)
				if view.get_size()!=Vector2i(1280,720) or view.generate_mipmaps()!=OK:
					push_error("Bad backplate "+str(view.get_size()))
					quit(1)
					return
				views.append(view)
	var atlas:=Texture2DArray.new()
	var err:=atlas.create_from_images(views)
	if err==OK:err=ResourceSaver.save(atlas,"res://assets/interiors/yard.res",ResourceSaver.FLAG_COMPRESS)
	print("Garden exposures ",views.size()," ",error_string(err))
	game.sound.suspend()
	game.queue_free()
	await create_timer(.36).timeout
	quit(0 if err==OK else 1)
