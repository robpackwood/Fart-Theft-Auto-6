extends SceneTree

# Approach each asset broadside. Keep subpixel cable losses separate from
# a dropped tip or a missing mast when switching to a cheaper triangle set.
func _initialize()->void:call_deferred("run")

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(1280,720)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=root.content_scale_size
	root.msaa_3d=Viewport.MSAA_4X
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.fov=42.
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color.BLACK
	var node:=MeshInstance3D.new()
	root.add_child(node)
	var mask:=StandardMaterial3D.new()
	mask.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override=mask
	var failed:=false
	for mesh in [preload("res://assets/detail/TowerCrane.res"),preload("res://assets/detail/LuffingCrane.res")]:
		node.mesh=mesh
		var bounds: AABB=mesh.get_aabb()
		var draws:={}
		var error:=.0
		for metres in range(410,67,-4):
			camera.position=bounds.get_center()+Vector3.BACK*metres
			for i in 2:await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			var centre:=pic.get_size()/2
			var pixels:=camera.unproject_position(bounds.get_center()+Vector3.RIGHT).x-centre.x
			var extent:=Vector2(bounds.size.x,bounds.size.y)*pixels*.5
			var peak:=Vector2.ZERO
			for y in range(centre.y-ceili(extent.y)-3,centre.y+ceili(extent.y)+3):
				for x in range(centre.x-ceili(extent.x)-3,centre.x+ceili(extent.x)+3):
					if pic.get_pixel(x,y).r>.18:
						peak=peak.max(Vector2(x-centre.x+.5,centre.y-y-.5))
			var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			if not draws.has(calls):draws[calls]=metres
			error=maxf(error,maxf(extent.x-peak.x,extent.y-peak.y))
		print(mesh.resource_name," worst tip loss in pixels ",error," first range for each primitive count ",draws)
		if error>3. or draws.size()<2:failed=true
	if not failed:print("PASS crane_pass")
	quit(int(failed))
