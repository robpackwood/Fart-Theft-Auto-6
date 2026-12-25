extends "res://docs/overnight/fleet.gd"

# Capture the real leads at the exact 380 × 454 menu aspect ratio.
# Keep all source poses in the isolated profile until one pair is chosen.
const Duo:=preload("res://scripts/double_exposure.gd")
func run()->void:
	if not setup():return
	g._start_run(true)
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	g.city.weather.hold=220.
	g.camera.far=3600.
	root.size=Vector2i(760,908)
	root.content_scale_size=Vector2i(1140,1362)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	g.player.position=Vector3(.2,0,7.6)
	g.player.rotation.y=PI
	g.player.show()
	var pair:=Duo.new()
	if not pair.open(g):
		quit(1)
		return
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	pair.cloud=false
	pair.pose(0)
	g.game_interface.hide()
	g.camera.near=.04
	var base:=Vector3(.2,0,7.6)
	for n in 3:
		for i in 2:
			pair.marks[1-i].hide()
			var mark:=pair.marks[i]
			mark.show()
			mark.position=base
			mark.rotation.y=PI+(-1. if i==0 else 1.)*[.42,.565,.292][n]
			var a=pair.actors[i]
			a.head.rotation.y=(1. if i==0 else -1.)*[.32,.475,.197][n]
			a.head.rotation.z=(1. if i==0 else -1.)*(.055 if i==0 else .107)
			a.performer.sync()
			for k in 3:
				pair.lamps[k].global_position=base+Vector3(0,1.3,0)+[Vector3(-1.22,.44,-.65),Vector3(1.29,.72,-.72),Vector3(.57,.88,1.24)][k]
				pair.lamps[k].light_energy=[[3.4,2.1,1.18],[4.4,1.92,1.5],[3.61,1.51,1.34]][n][k]
			var aim=base+Vector3(0,1.28-(.029 if i else .0),0)
			var eye:Vector3=aim+Vector3(.02,.074,2.07)
			g.camera.position=eye
			g.camera.look_at(aim)
			g.camera.fov=[29.,27.5,26.][n]
			g.view_lens.set_shader_parameter("focus_distance",1.99)
			g.view_lens.set_shader_parameter("aperture",.48)
			g.city.update_weather(g.camera,g.wind)
			g.camera.reset_physics_interpolation()
			for k in 7:
				await process_frame
				RenderingServer.force_draw(false)
			var pic=root.get_texture().get_image()
			if pic.get_size()!=Vector2i(1140,1362) or pic.save_png("user://card%d-%d.png"%[n,i+1])!=OK:
				push_error("Unexpected size or failed player card capture")
				quit(1)
				return
			print("VIEW ",n," ",i+1," ",pic.get_size())
	pair.finish()
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("PASS cards")
	quit()
