extends SceneTree

class Waterfront extends Node3D:
	var shelters:=preload("res://scripts/shelters.gd").new()

# Look through the ironwork from both roadsides. A uniform backing
# isolates coverage from the moving boats and glitter on the river.
const River:=preload("res://scripts/river.gd")
const VIEW:=Vector2i(432,270)
var view:=Camera3D.new()
var river:=River.new()
var failed:=false

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		view.free()
		quit(2)
		return
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failed=true

func image(step_m:float,sense:float)->Image:
	view.projection=Camera3D.PROJECTION_ORTHOGONAL
	view.size=step_m*VIEW.y
	view.position=Vector3(.0,.57,step_m*1600.*sense)
	view.look_at(Vector3.UP*.57)
	view.reset_physics_interpolation()
	for i in 4:await RenderingServer.frame_post_draw
	var result:=root.get_texture().get_image()
	check(result!=null and result.get_size()==VIEW,"Invalid bridge readback")
	return result

func hangers(stage:Node3D,key:String)->void:
	river._mount(stage,key,[Transform3D.IDENTITY],River.RED)
	var assembly:=stage.get_node(NodePath(key)) as MultiMeshInstance3D
	var wires:MultiMeshInstance3D=assembly.get_node("Hangers")
	var seats:PackedVector2Array=assembly.multimesh.mesh.get_meta("seats")
	check(wires.multimesh.instance_count==seats.size(),"Missing paired suspension cables")
	for i in seats.size():
		var t:=wires.multimesh.get_instance_transform(i)
		check((t*Vector3.UP).distance_to(Vector3(seats[i].x,seats[i].y,0.))<.002,"Detached cable")
	for pixel:float in [.025,.03195,.03205,.084,.152,.229]:
		var low:=1.
		var high:=.0
		view.size=VIEW.y*pixel
		for i in 9:
			# One central attachment with a camera facing it square-on.
			# Measure the total dark width as it passes between pixels.
			view.position=Vector3(pixel*i*.125,2.42,pixel*1500.)
			view.rotation=Vector3.ZERO
			view.reset_physics_interpolation()
			for f in 2:await RenderingServer.frame_post_draw
			var frame:=root.get_texture().get_image()
			var total:=.0
			var white:=frame.get_pixel(212,135).get_luminance()
			for x in range(213,219):total+=1.-frame.get_pixel(x,135).get_luminance()/white
			total*=pixel
			low=minf(low,total)
			high=maxf(high,total)
		print(key," pitch ",pixel," m, min / max projected thickness ",low," / ",high)
		check(high<.13 and (pixel<.032 or (low>.024 and high-low<.017)),"Check suspended wire continuity")
	assembly.hide()

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.scaling_3d_scale=1.
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	var stage:=Waterfront.new()
	root.add_child(stage)
	stage.add_child(view)
	var env:=Environment.new()
	view.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("d0e6f3")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d3e2f0")
	env.ambient_light_energy=.56
	river.fit_steelwork()
	river._mount(stage,"Rail",[Transform3D.IDENTITY],River.PEARL)
	var frame:=stage.get_node("Rail") as MultiMeshInstance3D
	var insert:=frame.get_node("Pickets") as MultiMeshInstance3D
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.22,.71,.38,1.))
	var street:={}
	for side:float in [1.,-1.]:
		var first:=.0
		for pixel:float in [.0069,.01049,.01051,.027,.066]:
			var shot:=await image(pixel,side)
			var sky:=shot.get_pixel(0,0).get_luminance()
			var fraction:=.0
			var n:=0
			for y in range(135-roundi(.315/pixel),135+roundi(.315/pixel)):
				for x in range(216-roundi(1.26/pixel),216+roundi(1.26/pixel)):
					if absf(x-215.5)*pixel<.1:continue
					fraction+=maxf(.0,1.-shot.get_pixel(x,y).get_luminance()/sky)
					n+=1
			fraction/=n
			print("Iron from ",side," at ",pixel," coverage ",fraction)
			check(fraction>.06 and fraction<.58,"Missing or clogged decorative iron")
			if side>0.:street[pixel]=fraction
			elif pixel>=.01051:check(absf(street[pixel]-fraction)<.029,"Uneven back face")
			if pixel==.01049:first=fraction
			if pixel==.01051:check(absf(first-fraction)<.055,"Dark flash at insert transition")
			if pixel==.027:
				insert.hide()
				var bare:=await image(pixel,side)
				insert.show()
				var at:=Vector2i(view.unproject_position(Vector3(.675,.569,.0)))
				check(bare.get_pixelv(at).get_luminance()>shot.get_pixelv(at).get_luminance()+.21,"Missing brass centre")
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.0,-1.,.0,0.))
	env.background_color=Color("071020")
	for pixel:float in [.0069,.016,.032]:
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4.ZERO)
		var lit:=await image(pixel,1.)
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,0.,0.,0.))
		var off:=await image(pixel,1.)
		for x in [-.675,.675]:
			var at:=Vector2i(view.unproject_position(Vector3(x,.569,.0)))
			var response:=lit.get_pixelv(at).r-off.get_pixelv(at).r
			print("Marker ",pixel," ",x," ",response)
			check(response>.19,"Missing marker or power signal")
	frame.hide()
	env.background_color=Color.WHITE
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.22,.71,.38,1.))
	for kind in ["Arch","Suspension"]:await hangers(stage,kind)
	# A headless MultiMesh doesn't retain the individual transforms.
	# Read back both coastal spans here to protect the sheared centres.
	for z:float in [River.NORTH,River.SOUTH]:
		var covers:int=stage.shelters.counts.get(&"Bridge",0)
		river._bridge(z,stage,stage)
		check(stage.shelters.counts.get(&"Bridge",0)-covers==12,"Missing shelter under coastal slabs")
		var path:=NodePath("Bridge%d/Rail"%river.decks.size())
		var rail:=stage.get_node(path) as MultiMeshInstance3D
		var fans:=rail.get_node("Pickets") as MultiMeshInstance3D
		var bend:=.0
		for i in 24:
			var pose:=fans.multimesh.get_instance_transform(i)
			bend=maxf(bend,absf(pose.basis.x.z))
			check(pose.is_equal_approx(rail.multimesh.get_instance_transform(i)),"Detached coastal grille")
			for x in [-1.35,.0,1.35]:
				var end:=fans.global_transform*(pose*Vector3(x,.57,.0))
				check(absf(River.crossing(Vector2(end.x,end.z))+.18)<.005,"Picket off deck")
		check(bend>.08,"Missing coastal bend")
	stage.queue_free()
	for i in 4:await RenderingServer.frame_post_draw
	if not failed:print("PASS bridge_render")
	quit(int(failed))
