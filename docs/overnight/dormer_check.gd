extends "res://docs/overnight/entrance_check.gd"

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var scene:=booth()
	var attic:=preload("res://scripts/roof_windows.gd").new()
	finish=attic.material
	lamp=MeshInstance3D.new()
	lamp.material_override=finish
	scene.add_child(lamp)
	for key:StringName in [&"Flue",&"Dormer"]:
		lamp.name=key
		lamp.mesh=attic.PIECES.get_meta(key)
		lamp.position=Vector3.RIGHT
		var center:=lamp.position+Vector3.UP*.698
		await ranges(center)
		camera.look_at_from_position(center+Vector3(.14,.24,1.98),center)
		for i in 17:await RenderingServer.frame_post_draw
		var wet:=await capture(true,true,1.)
		var dry:=await capture(false,true,1.)
		var lit:=await capture(false,true,.0)
		var out:=await capture(false,false,.0)
		var restored:=await capture(false,true,.0)
		var pane_center:=lamp.position+Vector3(0,.675,.0045)
		var box:=Rect2(camera.unproject_position(pane_center),Vector2.ZERO)
		for corner in 4:
			var x:=.429 if corner%2 else -.429
			var y:=.384 if corner<2 else -.384
			box=box.expand(camera.unproject_position(pane_center+Vector3(x,y,0)))
		box=box.grow(3.)
		var lamps:=difference(lit,out,box)
		var cycle:=difference(lit,restored,box)
		var storm:=difference(wet,dry,box)
		print("DATA ",key," light inside / outside ",lamps," rain ",storm," restore ",cycle)
		if storm.y<141 or cycle!=Vector2i.ZERO or lamps.y!=0:failures+=1
		if key==&"Dormer" and lamps.x<1000:failures+=1
		if key==&"Flue" and lamps.x!=0:failures+=1
		if "--save" in OS.get_cmdline_user_args():
			lit.save_png("user://"+key+"Night.png")
			dry.save_png("user://"+key+"Day.png")
			out.save_png("user://"+key+"Off.png")
	if failures:push_error("Dormer checks failed %d"%failures)
	else:print("PASS roofs, three LODs, rain, room lighting and restoration")
	quit(int(failures>0))
