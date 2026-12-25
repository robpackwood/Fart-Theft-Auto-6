extends SceneTree
# Render with a real Forward+ device. Headless validation alone misses
# GLSL overload failures introduced while Godot rewrites uniform names.
# Only this synthetic street is loaded. This test never opens a save.
func _initialize():call_deferred("run")
func run():
	# Default to Forward+ to catch a silent fallback. Run the same
	# readback on Compatibility when explicitly selected by the suite.
	var method:="gl_compatibility" if "--expected-renderer=gl_compatibility" in OS.get_cmdline_user_args() else "forward_plus"
	if DisplayServer.get_name()=="headless" or RenderingServer.get_current_rendering_method()!=method or (method=="forward_plus" and not RenderingServer.get_rendering_device()):
		push_error("Expected "+method+" on a graphics device.")
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(432,270)
	root.msaa_3d=Viewport.MSAA_DISABLED
	var scene:=Node3D.new()
	root.add_child(scene)
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.position=Vector3(15,9,46)
	cam.look_at(Vector3(0,14,0))
	cam.fov=47.
	var light:=DirectionalLight3D.new()
	scene.add_child(light)
	light.rotation_degrees=Vector3(-43,36,0)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("99ccee")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy=.7
	world.environment.ambient_light_color=Color("b5cbec")
	scene.add_child(world)
	var mat:=ShaderMaterial.new()
	var sh:=load("res://scripts/distant_buildings.gdshader") as Shader
	mat.shader=sh
	preload("res://scripts/frontage.gd").new().skin_skyline(mat)
	var panoramas:=mat.get_shader_parameter("night_floors") as Texture2DArray
	if not panoramas or panoramas.get_layers()!=54 or not panoramas.has_mipmaps() or panoramas.get_width()!=768 or panoramas.get_height()!=384:
		push_error("Missing paired tower interiors")
		quit(1)
		return
	for index in panoramas.get_layers():
		var img:=panoramas.get_layer_data(index)
		if index>=42:
			var wall_pass:=img.get_region(Rect2i(0,0,384,384))
			var front_pass:=img.get_region(Rect2i(384,0,384,384))
			wall_pass.resize(1,1,Image.INTERPOLATE_LANCZOS)
			front_pass.resize(1,1,Image.INTERPOLATE_LANCZOS)
			var rear:=wall_pass.get_pixel(0,0)
			var front:=front_pass.get_pixel(0,0)
			if rear.a<.99 or rear.get_luminance()<.10 or front.a<.023 or front.a>.72 or front.get_luminance()>front.a+.01:
				push_error("Clipped or missing interior on layer %d "%index+str([rear,front]))
				quit(1)
				return
			continue
		img.resize(1,1,Image.INTERPOLATE_LANCZOS)
		var pixel:=img.get_pixel(0,0)
		var matte:=pixel.a
		var wall:=(index<32 and index%2==0) or index>=36
		if (wall and (matte<.99 or pixel.get_luminance()<.12)) or (not wall and (matte<.03 or matte>.85)):
			push_error("Blank wall or bad foreground cutout on office layer "+str(index))
			quit(1)
			return
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	print("Testing ",RenderingServer.get_current_rendering_method()," ",RenderingServer.get_current_rendering_driver_name()," with ",sh.resource_path)
	var m:=MultiMesh.new()
	m.mesh=BoxMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.use_colors=true
	m.instance_count=3
	for i in 3:
		var h:float=24.+i*6
		m.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(12,h,10)),Vector3((i-1)*16,h*.5,0)))
		m.set_instance_color(i,Color.WHITE)
		m.set_instance_custom_data(i,Color(.5*i,.17+i*.183,.85-i*.192,.15+.27*i))
	var towers:=MultiMeshInstance3D.new()
	towers.multimesh=m
	towers.material_override=mat
	scene.add_child(towers)
	for i in 5:await RenderingServer.frame_post_draw
	var shot:=root.get_texture().get_image()
	if not varied_windows(shot):
		push_error("The tower shader rendered blank walls or no windows")
		quit(1)
		return
	print("OK ",method," rendered distinct walls and window frames")
	if method=="gl_compatibility":
		var homes:=preload("res://scripts/neighborhoods.gd").new()
		homes.prepare()
		var room:=ShaderMaterial.new()
		room.shader=preload("res://scripts/room_finish.gdshader")
		preload("res://scripts/interior_finishes.gd").dress(room)
		var layers:=room.get_shader_parameter("building_layers") as Texture2DArray
		if not layers or layers!=mat.get_shader_parameter("building_layers") or layers!=homes.paint.get_shader_parameter("building_layers") or layers.get_layers()!=7 or not layers.has_mipmaps():
			push_error("Missing shared GL building detail layers")
			quit(1)
			return
		for material:ShaderMaterial in [mat,homes.paint,room]:
			# Count declarations, including unused ones. A driver can bind an
			# out-of-range texture without reporting a shader compile failure.
			# The two outdoor shaders also use the global gas_grid sampler,
			# which is excluded from the per-material uniform list.
			var slots:=0 if material==room else 1
			for item in material.shader.get_shader_uniform_list():
				if item.type==TYPE_OBJECT:slots+=1
			print(material.shader.resource_path," texture slots ",slots)
			if slots<1 or slots>13:
				push_error("Building material exceeds the GL texture budget")
				quit(1)
				return
			towers.material_override=material
			for i in 5:await RenderingServer.frame_post_draw
			var sample:=root.get_texture().get_image()
			if sample.get_pixel(sample.get_width()/2,sample.get_height()/2).is_equal_approx(sample.get_pixel(0,0)):
				push_error("Invisible building material "+material.shader.resource_path)
				quit(1)
				return
		towers.material_override=mat
	# Prove the office samples its panoramas. Compare the same wall with
	# black and white test layers, avoiding a fragile fixed screenshot.
	mat.set_shader_parameter("night",true)
	# Illuminate only one range of layers at a time. A misplaced lookup
	# on another building should be just as visible as a missing one.
	for take in [["Offices",0,42,117,215],["Apartments",42,50,64,143],["Workshops",50,54,0,87]]:
		var black:=await tower_sample(mat,0,0)
		var white:=await tower_sample(mat,take[1],take[2])
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1,0,0,0))
		var outage:=await tower_sample(mat,take[1],take[2])
		RenderingServer.global_shader_parameter_set("gas_city_power",Vector4.ZERO)
		var changed:=0
		var outside:=0
		var dimmed:=0
		for y in 135:
			for x in 216:
				var lit:=white.get_pixel(x,y).get_luminance()
				var delta:=lit-black.get_pixel(x,y).get_luminance()
				if delta>.055:
					if x>=take[3] and x<=take[4]:
						changed+=1
						if lit-outage.get_pixel(x,y).get_luminance()>.035:dimmed+=1
					else:outside+=1
		print(take[0]," interior samples ",changed," outside ",outside," dimmed ",dimmed)
		if changed<40 or outside>changed/4 or dimmed<changed*.75:
			push_error("Interior did not resolve on its own building or respond to power")
			quit(1)
			return
	mat.set_shader_parameter("night_floors",panoramas)
	var env:=world.environment
	if method=="forward_plus":env.ssr_enabled=true
	var grid:=Image.create(96,480,false,Image.FORMAT_RGBAF)
	grid.fill(Color(0.,0.,0.,0.))
	var atlas:=ImageTexture.create_from_image(grid)
	RenderingServer.global_shader_parameter_set("gas_grid",atlas)
	RenderingServer.global_shader_parameter_set("gas_rt",true)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,.8,.45,0.))
	RenderingServer.global_shader_parameter_set("gas_sky",Vector3(.07,.12,.27))
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(.26,.25,.49))
	mat.set_shader_parameter("wet",true)
	mat.set_shader_parameter("night",true)
	cam.position=Vector3(0,3.,36.)
	cam.look_at(Vector3(0,6.,0))
	var glass:=piece(scene,Vector3(0,5,7),Vector3(2.5,2.3,.05),preload("res://scripts/window_glass.gdshader"))
	preload("res://scripts/surface_library.gd").rooms(glass)
	preload("res://scripts/surface_library.gd").glass(glass)
	glass.set_shader_parameter("offices",true)
	glass.set_shader_parameter("rain",true)
	var asphalt:=piece(scene,Vector3(-10,-.15,18),Vector3(20,.30,46),preload("res://scripts/asphalt.gdshader"))
	preload("res://scripts/surface_library.gd").asphalt(asphalt)
	asphalt.set_shader_parameter("wetness",1.)
	asphalt.set_shader_parameter("live_reflections",true)
	asphalt.set_shader_parameter("night",true)
	var street:=piece(scene,Vector3(10,-.15,18),Vector3(20,.30,46),preload("res://scripts/outer_terrain.gdshader"))
	preload("res://scripts/surface_library.gd").asphalt(street)
	preload("res://scripts/surface_library.gd").pavers(street)
	street.set_shader_parameter("connectors", PackedVector4Array(preload("res://scripts/avenues.gd").ROUTES))
	street.set_shader_parameter("terrain_relief",preload("res://assets/materials/terrain_relief.res"))
	street.set_shader_parameter("wet",true)
	street.set_shader_parameter("night",true)
	var brick:=piece(scene,Vector3(-4,2,9),Vector3(5,4,1),preload("res://scripts/masonry.gdshader"))
	brick.set_shader_parameter("brickwork",true)
	brick.set_shader_parameter("wall_color",Color("b45c43"))
	brick.set_shader_parameter("wall_photo",preload("res://assets/materials/factory_brick_diff.jpg"))
	brick.set_shader_parameter("wall_normal",preload("res://assets/materials/factory_brick_nor_gl.jpg"))
	piece(scene,Vector3(4,2,9),Vector3(5,4,1),preload("res://scripts/frontage.gdshader"))
	piece(scene,Vector3(0,3,9),Vector3(3,.2,1),preload("res://scripts/island_trim.gdshader"))
	# Exercise the wet coast and both car lighting paths in the actual
	# Forward+ compiler, including materials first used outside downtown.
	var surf:=piece(scene,Vector3(3.,.14,19.),Vector3(3.,.04,4.),preload("res://scripts/open_ocean.gdshader"))
	surf.set_shader_parameter("storm",true)
	piece(scene,Vector3(7.,1.,15.),Vector3(2.,1.,3.),preload("res://scripts/far_vehicle.gdshader"))
	piece(scene,Vector3(4.,1.,16.),Vector3(1.,.4,.1),preload("res://scripts/coach_led.gdshader"))
	piece(scene,Vector3(4.,1.,15.),Vector3(2.,1.,2.),preload("res://scripts/vehicle_paint.gdshader"))
	piece(scene,Vector3(-3.,1.,15.),Vector3(.5,.5,.5),preload("res://scripts/impact_spark.gdshader"))
	var rain:=preload("res://scripts/rainfall.gd").new()
	scene.add_child(rain)
	rain.build(ShaderMaterial.new())
	rain.follow(cam.position,Vector2(.738,-.15),1.,.035)
	for i in 5:await RenderingServer.frame_post_draw
	# Finish the second view as well. On a cold Metal shader cache, asking
	# Godot to quit from the draw callback can race the last pipeline jobs.
	var close_view:=root.get_texture().get_image()
	if not close_view or close_view.is_empty():
		push_error("Street readback failed")
		quit(1)
		return
	scene.queue_free()
	await process_frame
	if not await corridor(panoramas):
		push_error("Missing, clipped or sliding office worker")
		quit(1)
		return
	if not await landmark_lights():
		push_error("Rooftop lighting must respond to city power")
		quit(1)
		return
	if not await night_exposure():
		push_error("The daytime HDR disc leaks into the night sky or the moon was lost")
		quit(1)
		return
	if not await cloud_reflection():
		push_error("Missing or unoccluded reflected lightning channel")
		quit(1)
		return
	for i in 8:await RenderingServer.frame_post_draw
	await create_timer(.52).timeout
	print("PASS skyline_render")
	quit()

func corridor(panoramas:Texture2DArray)->bool:
	root.content_scale_size=Vector2i(432,270)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var stage:=Node3D.new()
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.08
	camera.position.z=4.
	var wall:=MeshInstance3D.new()
	stage.add_child(wall)
	var panel:=QuadMesh.new()
	panel.size=Vector2(4.928,3.08)
	wall.mesh=panel
	var mat:=ShaderMaterial.new()
	var sh:=Shader.new()
	sh.code="""shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"
uniform float instant;
uniform float office_id;
void fragment(){
	ALBEDO=late_worker(vec3(.99),vec2(UV.x,1.-UV.y),office_id,4.928,instant,.11,1.);
}"""
	mat.shader=sh
	mat.set_shader_parameter("night_floors",panoramas)
	wall.material_override=mat
	var ok:=true
	for take:Array in [[.3884735107421875,26.3363,1.2993,-1.],[.7035064697265625,12.38,1.2495,1.]]:
		mat.set_shader_parameter("office_id",take[0])
		var last:=.0
		var first:=true
		for t:float in [-7.,-1.2,-.8,-.4,.0,.4,.8,1.2,7.]:
			var delay:float=(4.928-6.10829)*.5/take[2]
			mat.set_shader_parameter("instant",take[1]+t+delay)
			for i in 3:await RenderingServer.frame_post_draw
			var output:=root.get_texture().get_image()
			if output.get_size()!=Vector2i(432,270):
				output.resize(432,270,Image.INTERPOLATE_BILINEAR)
			var total:=0
			var moment:=.0
			var top:=270
			var bottom:=0
			for y in range(72,270,2):
				for x in range(0,432,2):
					if output.get_pixel(x,y).get_luminance()>.68:continue
					total+=1
					moment+=x
					top=mini(top,y)
					bottom=maxi(bottom,y)
			if absf(t)>5.:
				if total>0:ok=false
				continue
			var center:=moment/maxi(1,total)
			if total<510 or top>138 or bottom<253:ok=false
			if not first:
				var stride:float=(center-last)*take[3]
				if stride<30. or stride>60.:ok=false
			first=false
			last=center
			print("Office worker ",t," x ",snappedf(center,.1)," samples ",total," y ",top,"–",bottom)
	stage.queue_free()
	await process_frame
	return ok

func power_levels()->Array:
	var levels:=[]
	for supply:Vector4 in [Vector4(1.,0.,0.,-1.),Vector4(0.,1.,1.,1.)]:
		RenderingServer.global_shader_parameter_set("gas_city_power",supply)
		for i in 5:await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		var centre:=shot.get_region(Rect2i(shot.get_size()*3/8,shot.get_size()/4))
		centre.resize(1,1,Image.INTERPOLATE_LANCZOS)
		levels.append(centre.get_pixel(0,0).get_luminance())
	return levels

# Compare the station rooms, rooftop glass and relay service lights
# on both drivers, away from the station ident.
func landmark_lights()->bool:
	var kit:=preload("res://scripts/sky_crowns.gd").new()
	var view:=Camera3D.new()
	var draw:=MultiMeshInstance3D.new()
	root.add_child(view)
	root.add_child(draw)
	view.fov=28.
	draw.material_override=kit.finish
	var data:=MultiMesh.new()
	data.transform_format=MultiMesh.TRANSFORM_3D
	data.use_custom_data=true
	data.use_colors=true
	data.instance_count=1
	data.set_instance_transform(0,Transform3D.IDENTITY)
	draw.multimesh=data
	var visible:=true
	for scenario in [[kit.STATION,87.,2.59],[kit.CREST,87.,2.59],
			[Vector2i(13,-16),36.96,2.47],[Vector2i(-13,-14),36.96,3.01],
			[Vector2i(-15,0),36.96,2.49],[Vector2i(-9,-18),36.96,2.573]]:
		var tile:Vector2i=scenario[0]
		var address:int=kit.family(tile,2,scenario[1])
		if address<0:return false
		var kind:StringName=kit.TYPES[address]
		data.mesh=kit.shapes[kind]
		data.set_instance_color(0,Color(1.,1.,1.,1.-(address+1)/16.))
		data.set_instance_custom_data(0,kit.light_color(tile,.58))
		view.position=Vector3(0.,scenario[2],12.)
		var levels:=await power_levels()
		print(kind," windows offline and live ",levels)
		visible=visible and levels[1]>levels[0]+.08
	# Look at the cabin, clear of the moving cable and flashing beacons.
	draw.material_override=ShaderMaterial.new()
	draw.material_override.shader=preload("res://scripts/tower_crane.gdshader")
	view.position=Vector3(1.,30.36,6.27)
	data.set_instance_color(0,Color.WHITE)
	data.set_instance_custom_data(0,Color(1.,.9,.8,.54))
	for mesh in [preload("res://assets/detail/TowerCrane.res"),preload("res://assets/detail/LuffingCrane.res")]:
		data.mesh=mesh
		var cabin:=await power_levels()
		print(mesh.resource_name," cabin offline and live ",cabin)
		visible=visible and cabin[1]>cabin[0]+.1
	draw.queue_free()
	view.queue_free()
	await process_frame
	return visible

# A constant, bright HDR plate stands in for the unresolved solar disc.
# Check the sky facing the sun, then the moon, then the sun in daylight.
func night_exposure()->bool:
	var camera:=Camera3D.new()
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky:=ShaderMaterial.new()
	sky.shader=preload("res://scripts/cloud_layer.gdshader")
	var hdr:=Image.create(32,16,false,Image.FORMAT_RGBAH)
	hdr.fill(Color(256.,228.,175.))
	hdr.generate_mipmaps()
	var plate:=ImageTexture.create_from_image(hdr)
	sky.set_shader_parameter("plate",plate)
	sky.set_shader_parameter("other_plate",plate)
	sky.set_shader_parameter("dusk_plate",plate)
	var axis:=Vector3(0.,.35,1.).normalized()
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(axis.x,axis.y,axis.z,0.))
	RenderingServer.global_shader_parameter_set("gas_air",Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)
	env.sky.sky_material=sky
	world.environment=env
	root.add_child(world)
	root.add_child(camera)
	camera.fov=21.
	var levels:=[]
	for i in 3:
		sky.set_shader_parameter("night",i!=2)
		camera.look_at(Vector3(0.,.35,1. if i!=0 else -1.))
		for frame in 5:await RenderingServer.frame_post_draw
		var sample:=root.get_texture().get_image()
		levels.append(sample.get_pixel(sample.get_width()/2,sample.get_height()/2).get_luminance())
	camera.queue_free()
	world.queue_free()
	print("Night sky, moon and daylight ",levels)
	return levels[0]>.075 and levels[0]<.57 and levels[1]>levels[0]+.24 and levels[2]>.7

# Scan the reflected sky with a mirror and then place a full block
# between the mirror and the flash. No mesh covers the camera.
func cloud_reflection()->bool:
	var camera:=Camera3D.new()
	var plane:=MeshInstance3D.new()
	plane.mesh=QuadMesh.new()
	plane.position=Vector3.FORWARD
	var material:=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
void vertex(){POSITION=vec4(VERTEX.xy*2.,.5,1.);}
void fragment(){
	vec3 ray=normalize(vec3((UV.x-.5)*1.1,.6-UV.y*.376,-1.));
	ALBEDO=trace_city(vec3(11.,2.,-1.),ray,.08);
}"""
	plane.material_override=material
	await process_frame
	root.add_child(camera)
	camera.make_current()
	camera.add_child(plane)
	var grid:=Image.create(96,480,false,Image.FORMAT_RGBAF)
	grid.fill(Color(0.,0.,0.,0.))
	var atlas:=ImageTexture.create_from_image(grid)
	RenderingServer.global_shader_parameter_set("gas_grid",atlas)
	RenderingServer.global_shader_parameter_set("gas_sky",Vector3(.031,.05,.12))
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(.045,.08,.17))
	var results:=[]
	for i in 5:
		if i==3:
			grid.set_pixel(48,47,Color(.2,-19.,22.,-10.))
			grid.set_pixel(48,143,Color(22.,.5,.5,.5))
			atlas.update(grid)
		RenderingServer.global_shader_parameter_set("gas_air",Vector4(0.,0.,0.,.0 if i in [0,4] else .58))
		RenderingServer.global_shader_parameter_set("gas_strike",Vector4(0.,1. if i==1 else -1.,8.35,.81))
		for frame in 4:await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		shot.resize(108,68,Image.INTERPOLATE_BILINEAR)
		var brightest:=.0
		var total:=.0
		for y in range(8,60):
			var peak:=.0
			for x in range(40,68):peak=maxf(peak,shot.get_pixel(x,y).r)
			brightest+=peak
			total+=shot.get_pixel(95,y).r
		results.append(Vector2(brightest,total)/52.)
	camera.queue_free()
	print("Lightning core vs edge, off / behind / ahead / blocked / off ",results)
	return results[2].x>results[0].x+.35 and results[2].x>results[1].x+.25 and results[2].x>results[2].y+.14 and results[3].distance_to(results[4])<.04

func tower_sample(mat:ShaderMaterial,first:int,past:int) -> Image:
	var img:=Image.create(8,4,false,Image.FORMAT_RGBA8)
	img.fill(Color.BLACK)
	img.generate_mipmaps()
	var lit:=Image.create(8,4,false,Image.FORMAT_RGBA8)
	lit.fill(Color.WHITE)
	lit.generate_mipmaps()
	var source:Array[Image]=[]
	for i in 54:source.append(lit if i>=first and i<past else img)
	var override:=Texture2DArray.new()
	override.create_from_images(source)
	mat.set_shader_parameter("night_floors",override)
	for i in 5:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.resize(216,135,Image.INTERPOLATE_LANCZOS)
	return image

func varied_windows(shot:Image) -> bool:
	if shot==null or shot.is_empty():return false
	var change:=0
	var warm:=0
	var cool:=0
	for y in range(shot.get_height()/3,shot.get_height()*2/3,2):
		var previous:=0.0
		for x in range(shot.get_width()/5,shot.get_width()*4/5):
			var c:=shot.get_pixel(x,y)
			if c.r>c.b+.07:warm+=1
			if c.b>c.r+.10:cool+=1
			if absf(c.get_luminance()-previous)>.09:change+=1
			previous=c.get_luminance()
	print("Rendered warm, cool, edge samples ",[warm,cool,change])
	return warm>160 and cool>160 and change>480

func piece(parent:Node3D,at:Vector3,size:Vector3,shader:Shader) -> ShaderMaterial:
	var surface:=MeshInstance3D.new()
	surface.mesh=BoxMesh.new()
	surface.scale=size
	surface.position=at
	var material:=ShaderMaterial.new()
	material.shader=shader
	surface.material_override=material
	parent.add_child(surface)
	return material
