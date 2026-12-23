extends "res://docs/overnight/pod_fit.gd"

func run()->void:
	if not setup():return
	# The shared street setup hides the player. Ring admission checks visibility.
	g.player.show()
	g._start_club()
	if not g.club.active:
		failed=true
		finish()
		return
	g.game_interface.hide()
	g.game_interface.title_screen.hide()
	g.city.weather.hold=180.
	g.stores.wardrobe.cast_lead(2)
	var ring=g.club.show
	ring.present(g,0)
	for i in 6:await process_frame
	RenderingServer.render_loop_enabled=false
	var glove:MeshInstance3D=ring.gloves[0]
	var aim:=glove.to_global(glove.mesh.get_aabb().get_center())
	await shot("mitt",aim+Vector3(.28,.16,.56),aim,31.)
	var stage:Node3D=g.city.comedy_club
	aim=stage.to_global(Vector3(0.,1.08,-5.54))
	await shot("curtain",aim+Vector3(.81,.13,4.56),aim,44.)
	var course:=preload("res://scripts/race_line.gd").new()
	course.set_event("express")
	var markers:=preload("res://scripts/race_furniture.gd").new()
	g.add_child(markers)
	markers.load_course(course)
	var flag:MeshInstance3D=markers.flags[0]
	aim=flag.global_position
	await shot("banner",aim+flag.global_basis*Vector3(-.92,-.46,3.82),aim,48.)
	for pair in [[glove,"mitt"],[flag,"ripstop"]]:
		var mat:ShaderMaterial=pair[0].get_active_material(0)
		if not (mat.get_shader_parameter(pair[1]) is Texture2D):failed=true
	print("VIEW Rooftop ring, comedy stage and race gate")
	finish()
