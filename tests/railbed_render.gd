extends SceneTree

# Resolve the original Blender geometry and its footprint at identical
# pixel densities on both sides of the distance cutoff.
const Kit:=preload("res://scripts/rail_civil.gd")
const Track:=preload("res://assets/detail/viaduct.res")
var camera:=Camera3D.new()
var route:=Node3D.new()
var failed:=false

func check(condition:bool,label:String)->void:
	if not condition:
		failed=true
		push_error(label)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		route.free()
		quit(2)
		return
	call_deferred("test")

func span(id:String,paint:ShaderMaterial)->MultiMeshInstance3D:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=Track.get_meta(id)
	batch.use_colors=id=="Ties"
	batch.instance_count=1
	batch.set_instance_transform(0,Transform3D.IDENTITY)
	if batch.use_colors:Kit.sleepers(batch)
	var item:=MultiMeshInstance3D.new()
	item.multimesh=batch
	item.material_override=paint
	route.add_child(item)
	return item

func bed(image:Image,offset:float)->float:
	var mean:=.0
	for i in range(-3,3):
		for j in range(-12,13):
			var local:=Vector3(.038*j,-1.2075,(float(i)+offset)*23./36.)
			var p:=Vector2i(camera.unproject_position(route.to_global(local)))
			mean+=image.get_pixelv(p).get_luminance()
	return mean/150.

func readback(ties:MultiMeshInstance3D,show:bool)->Image:
	ties.visible=show
	for i in 4:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image

func test()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(768,432)
	root.content_scale_size=Vector2i(768,432)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	await process_frame
	root.add_child(route)
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=4.2
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color.WHITE
	camera.environment.ambient_light_energy=1.1
	camera.environment.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var paint:=Kit.track_paint()
	span("Deck",paint)
	var ties:=span("Ties",paint)
	for heading:float in [.0,PI*.5]:
		route.rotation.y=heading
		for height:float in [18.,113.,152.]:
			camera.position=Vector3.UP*height
			camera.look_at(Vector3.ZERO,Vector3.FORWARD)
			var with_ties:=await readback(ties,true)
			var without:=await readback(ties,false)
			if with_ties.get_size()!=Vector2i(root.get_visible_rect().size):
				push_error("Pixel scale mismatch %s %s"%[with_ties.get_size(),root.get_visible_rect().size])
				quit(1)
				return
			var wood:=bed(with_ties,.5)
			var rock:=bed(with_ties,.0)
			var changed:=with_ties.get_data()!=without.get_data()
			print("DATA ",heading," ",height," m wood ",wood," stone ",rock," geometry visible ",changed)
			check(changed==(height<100.),"Timber is in view up close and completely hidden before retirement")
			check(wood-rock>.075 and rock>.09 and wood<.5,"Six resolved sleepers at physical pitch on both lines")
	if not failed:print("PASS railbed_render")
	quit(int(failed))
