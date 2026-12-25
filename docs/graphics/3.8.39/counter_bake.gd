extends SceneTree

# Offline cache of furnished ground floors for the two street windows.
# Use a fresh isolated project to avoid ever reading a campaign save.
const Driver:=preload("res://tests/test_driver.gd")
const Shop:=preload("res://scripts/shopfront_set.gd")
func _initialize()->void:call_deferred("build")

func build()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	var g:=Driver.new()
	root.add_child(g)
	g.set_process(false)
	var folder:="res://assets/detail/counters/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var rooms:Dictionary[Vector3,ArrayMesh]={}
	var bytes:=0
	var vertices:=0
	var worst:=0
	var total:=Time.get_ticks_usec()
	for shop:Dictionary in g.city.shops_open:
		if shop.style<0 or shop.style==17 or not Shop.JOBS.has(shop.style):continue
		var recipe:=Shop.new()
		var start:=Time.get_ticks_usec()
		recipe.interior(shop.style,hash(shop.step))
		var mesh:=recipe.bake()
		worst=maxi(worst,Time.get_ticks_usec()-start)
		vertices+=mesh.surface_get_array_len(0)
		assert(not rooms.has(shop.step))
		mesh.set_meta("footprints",recipe.footprints)
		mesh.set_meta("style",shop.style)
		mesh.set_meta("door",shop.step)
		rooms[shop.step]=mesh
		var path:=recipe.cache_path(shop.step)
		if ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
		bytes+=FileAccess.open(path,FileAccess.READ).get_length()
	print("ROOMS ",rooms.size()," vertices ",vertices," bake ms ",(Time.get_ticks_usec()-total)/1000.," peak ",worst/1000.)
	var ok:=rooms.size()==42
	if ok:print("PASS rooms ",bytes)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	quit(int(not ok))
