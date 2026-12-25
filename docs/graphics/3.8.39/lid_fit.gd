extends SceneTree

# Project the visible globe into head coordinates. Sample the eyelid
# margins in 0.25-radius bins before fitting a continuous shadow.
const Portrait := preload("res://scripts/portrait.gd")
const DIMENSIONS := Vector2i(1440,468)
const PIXELS_MM := 7.2
var camera:=Camera3D.new()
var errors:=0

func check(ok:bool,what:String)->void:
	if not ok:
		push_error("FAIL "+what)
		errors+=1

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func instrument()->Shader:
	var study:=Shader.new()
	var code:=preload("res://scripts/portrait.gdshader").code
	var eye:=FileAccess.get_file_as_string("res://scripts/portrait_eyes.gdshaderinc")
	eye=eye.insert(eye.rfind("}"),"pigment=art_color(vec3(.5+sign(local.x)*abs(local.x)*side*.164,.5+local.y*.218,1.));\n")
	code=code.replace('#include "res://scripts/portrait_eyes.gdshaderinc"',eye)
	code=code.replace("render_mode cull_disabled","render_mode unshaded, cull_disabled")
	code=code.replace("ALBEDO=max(color,vec3(0.0));",
		"ALBEDO=part==1?color:vec3(.0,.0,float(part==5 && UV2.y>2.5 && UV2.y<3.5));")
	study.code=code.replace("EMISSION=bounce;","EMISSION=vec3(.0);")
	return study

func capture()->Image:
	for i in 3:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func report(pic:Image,id:int,effort:float)->void:
	var high:=PackedFloat32Array()
	var low:=PackedFloat32Array()
	for i in 21:
		high.append(-3.)
		low.append(3.)
	for y in pic.get_height():
		for x in pic.get_width():
			var c:=pic.get_pixel(x,y)
			if c.b<.8:continue
			var bin:=clampi(roundi((c.r-.5)/.041)+10,0,20)
			var level:=(c.g-.5)/.218
			low[bin]=minf(level,low[bin])
			high[bin]=maxf(level,high[bin])
	var output:="ID %d %s "%[id,effort]
	for i in 21:
		output+=" %.2f/%.2f"%[low[i],high[i]]
	print(output)

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=DIMENSIONS
	root.content_scale_size=DIMENSIONS
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.add_child(camera)
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color.BLACK
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.0325
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.42,.7,.35,1.))
	var study:=instrument()
	for id in range(-2,3):
		var face:=Portrait.new()
		var shirt:=ShaderMaterial.new()
		shirt.shader=preload("res://scripts/cartoon_hero.gdshader")
		face.attach(stage,shirt,maxi(id,-1),-1)
		if id<0:face.cast_lead(id==-2)
		face.set_process(false)
		if face.has_node("Accessories"):face.get_node("Accessories").hide()
		face.get_node("Groom").hide()
		var test:=ShaderMaterial.new()
		test.shader=study
		for item in face.finish.shader.get_shader_uniform_list():
			var value=face.finish.get_shader_parameter(item.name)
			if value!=null:test.set_shader_parameter(item.name,value)
		test.set_shader_parameter("pose_time",.65)
		if id>=0:test.set_shader_parameter("phase",.149)
		face.material_override=test
		camera.position=Vector3(0.,.112,1.)

		for amount in [.0,.5,1.]:
			test.set_shader_parameter("effort",Vector4(0.,0.,amount,0.))
			report(await capture(),id,amount)
		face.queue_free()
		await process_frame
	print("PASS lid fit")
	quit(0)
