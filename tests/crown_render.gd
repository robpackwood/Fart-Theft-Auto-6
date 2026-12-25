extends SceneTree

# Keep the numbers readable on the 97.3 tower. Count the light and dark
# columns between digits and move the lamps across pixel boundaries.
const VIEW:=Vector2i(432,270)
var camera:=Camera3D.new()
var lot:=Node3D.new()
var failed:=false

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		camera.free()
		lot.free()
		quit(2)
		return
	call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		push_error(label)
		failed=true

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size=VIEW
	root.scaling_3d_scale=1.
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.add_child(lot)
	root.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.position=Vector3(0.,4.71,321.)
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,-.8,.45,0.))
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4.ZERO)
	var grid:=preload("res://scripts/island.gd").new()
	var kit:RefCounted=grid.crowns
	var pages:=kit.finish.get_shader_parameter("sky_lamps") as Texture2DArray
	var saved:={}
	for kind:StringName in kit.TYPES:
		var id:int=kit.TYPES.find(kind)
		var location:float=(id-5.)*9.
		var paint:Color=kit.light_color(kit.STATION if id==5 else Vector2i(id,5),.58)
		var matrix:=Transform3D(Basis.IDENTITY,Vector3(location,0.,0.))
		grid._batch(lot,kind,[[matrix,paint]],kit.finish,kit.shapes[kind],.0)
		var batch:=lot.get_node(NodePath(kind)).multimesh as MultiMesh
		var ink:=batch.get_instance_color(0)
		saved[batch]=ink
		check(roundi((1.-ink.a)*16.)-1==id,"Address mismatch on "+str(kind))
		for face in 4:
			var image:=pages.get_layer_data(4*id+face)
			image.resize(16,24,Image.INTERPOLATE_LANCZOS)
			var sum:=Color(0,0,0,0)
			for y in 24:
				for x in 16:sum+=image.get_pixel(x,y)
			check(sum.a>35. and sum.r>.18 and (sum.g>.0)==(id==5),"Check elevation "+str([kind,face,sum]))
	var scale_m:=.128
	camera.size=VIEW.y*scale_m
	for i in 8:await RenderingServer.frame_post_draw
	var sign:=root.get_texture().get_image()
	if sign==null or sign.get_size()!=VIEW:
		push_error("No 97.3 image")
		quit(1)
		return
	var runs:=0
	var count:=0
	var latest:=false
	for x in range(197,235):
		var peak:=.0
		for y in range(131,139):
			var value:=sign.get_pixel(x,y).get_luminance()
			peak=maxf(peak,value)
			if value>.36:count+=1
		if peak>.39 and not latest:runs+=1
		latest=peak>.39
	print("97.3 bright strokes ",runs," area ",count)
	check(count>110 and count<238 and runs>=3,"Sign merged or too dim")
	var errors:=[]
	for filtered in [false,true]:
		for batch:MultiMesh in saved:
			batch.set_instance_color(0,saved[batch] if filtered else Color.WHITE)
		errors.append(await sweep())
	print("Lamp departure ",errors)
	check(errors[0]>.001 and errors[1]<errors[0]*.93,"No reduction in rooftop flicker")
	lot.queue_free()
	camera.queue_free()
	for i in 5:await RenderingServer.frame_post_draw
	if not failed:print("PASS crown_render")
	quit(int(failed))

func sweep()->float:
	var scale_m:=.253
	camera.size=VIEW.y*scale_m
	var frames:Array[Image]=[]
	for k in 9:
		camera.position.y=4.71+scale_m*k*.125
		camera.reset_physics_interpolation()
		for f in 3:await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	var total:=.0
	for x in range(18,414):
		for y in range(115,155):
			var a:=frames[0].get_pixel(x,y).get_luminance()
			var b:=frames[8].get_pixel(x,y).get_luminance()
			for k in range(1,8):
				total+=absf(frames[k].get_pixel(x,y).get_luminance()-lerpf(a,b,k*.125))
	return total/(7.*396.*40.)
