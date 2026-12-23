extends "res://docs/detail/views.gd"

# Share the original cameras and staging. Take all measurements at
# native resolution after temporal effects and exposure have settled.
const SIZE := Vector2i(2560,1440)
var prepared := false

func snap(label: String, eye: Vector3, aim: Vector3, fov: float) -> void:
	if not prepared:
		var count := 0
		for guards in g.find_children("UpperWindowGuards","MultiMeshInstance3D",true,false):
			for i in guards.multimesh.instance_count:
				var xf: Transform3D = guards.multimesh.get_instance_transform(i)
				var bounds: AABB = xf*guards.multimesh.mesh.get_aabb()
				if bounds.position.y<2.1 or not guards.multimesh.custom_aabb.grow(.001).encloses(bounds):
					push_error("Upper window clearance or culling "+str(xf))
					quit(1)
					return
				count += 1
		print("DATA Guard rail transforms ",count)
		root.size = SIZE
		root.content_scale_size = SIZE
		g.pacing.automatic = false
		for i in 4: await process_frame
		prepared = true
		print("DATA Actual viewport ",root.get_texture().get_size()," scale ",root.scaling_3d_scale," MSAA ",root.msaa_3d," TAA ",root.use_taa)
	if label == "road":
		await snap("corner",Vector3(1.4,1.68,12.),Vector3(-3.2,2.,-5.),58.)
		await snap("sidewalk",Vector3(-5.21,1.22,14.8),Vector3(-6.015,.52,10.3),57.)
		await snap("crosswalk",Vector3(2.2,1.22,9.),Vector3(1.9,.4,.0),66.)
	if label == "gold":
		await snap("boulevard",Vector3(1.4,1.68,12.),Vector3(-3.2,2.,-5.),58.)
	if label == "night":
		await snap("midnight",Vector3(1.4,1.68,12.),Vector3(-3.2,2.,-5.),58.)
	if not ("all" in requested or label in requested): return
	g.camera.fov = fov
	g.camera.position = eye
	g.camera.look_at(aim)
	g.camera.reset_physics_interpolation()
	for i in 13: await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.get_size()!=SIZE or frame.save_png("user://"+label+".png") != OK:
		push_error("Capture failure at "+label)
		quit(1)
	print("VIEW ",label," ",frame.get_size())
