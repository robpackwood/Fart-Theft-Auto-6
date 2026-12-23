extends "res://docs/overnight/fleet.gd"
var sets:={}
var saved:={}

func sort_draws()->void:
	for instance in g.find_children("*","GeometryInstance3D",true,false):
		if not instance.is_visible_in_tree() or instance.cast_shadow==0:continue
		var draw:=instance as GeometryInstance3D
		var key:=""
		if draw.material_override:
			var mat:=draw.material_override as ShaderMaterial
			if mat and mat.shader:key=mat.shader.resource_path.get_file()
		if key.is_empty() and draw is MeshInstance3D and draw.mesh:key=draw.mesh.resource_path.get_file()
		if key.is_empty() and draw is MultiMeshInstance3D and draw.multimesh:key=draw.multimesh.mesh.resource_path.get_file()
		if key.is_empty():key="other"
		if not sets.has(key):sets[key]=[]
		sets[key].append(draw)
		saved[draw]=draw.cast_shadow

func read()->int:
	for k in 3:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	return root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)

func run()->void:
	if not setup():return
	g.get_node("RenderReport")._camera(.409)
	g.camera.reset_physics_interpolation()
	for i in 8:await process_frame
	sort_draws()
	RenderingServer.render_loop_enabled=false
	var control:int=await read()
	var sum:=0
	for key in sets:
		for draw in sets[key]:draw.cast_shadow=0
		var delta:int=control-await read()
		for draw in sets[key]:draw.cast_shadow=saved[draw]
		if delta>5000:print("COST ",delta," ",key," ",sets[key].size()," ",sets[key][0].get_path())
		sum+=delta
	print("DATA total ",control," accounted for ",sum," across ",sets.size()," caster groups")
	RenderingServer.render_loop_enabled=true
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	print("PASS caster inventory")
	quit()
