extends SceneTree

# Measure the visible dental arch without thresholding skin or enamel
# colour. Use the production lip, cheek and mandible displacement.
const Portrait:=preload("res://scripts/portrait.gd")
const SIZE:=Vector2i(720,360)
const MM:=10.
var camera:=Camera3D.new()
var errors:=0

func check(ok:bool,label:String)->void:
	if not ok:
		push_error("FAIL "+label)
		errors+=1

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func key()->Shader:
	var shader:=Shader.new()
	var code:=preload("res://scripts/portrait.gdshader").code
	code=code.replace("render_mode cull_disabled","render_mode unshaded, cull_disabled")
	code=code.replace("void fragment() {","uniform bool trace_lip=false;\nvoid fragment() {")
	code=code.replace("ALBEDO=max(color,vec3(0.0));",
		"ALBEDO=part==5?vec3(1.,float(UV2.y>.5 && UV2.y<1.5),float(UV2.y>1.5 && UV2.y<2.5)):vec3(.0);" +
		"if(trace_lip) ALBEDO=vec3(.0,.0,float(part==0 && UV.x>.755 && rest.z>.085));")
	shader.code=code.replace("EMISSION=bounce;","EMISSION=vec3(.0);")
	return shader

func sample_at(pic:Image,offset:int)->Vector4:
	# Aperture, upper and lower tooth reveal and lower lip height in mm.
	var sum:=Vector4.ZERO
	for x in range(350+offset*10,370+offset*10):
		var floor_y:=-1
		for y in SIZE.y:
			var c:=pic.get_pixel(x,y)
			if c.r>.6:
				sum.x+=1.
				floor_y=y
			if c.g>.6:sum.y+=1.
			if c.b>.6:sum.z+=1.
		if floor_y>=0:sum.w+=180-floor_y
	return sum/(MM*20.)

# The upper and lower lips meet along U = 0.755 on the male head.
# Measure in projection so this includes both the animation and sculpt.
func lip_line(pic:Image,offset:int)->float:
	var total:=.0
	for x in range(355+offset*10,365+offset*10):
		for y in SIZE.y:
			if pic.get_pixel(x,y).b>.6:
				total+=180-y
				break
	return total/(MM*10.)

func quiet_smile(test:ShaderMaterial)->void:
	test.set_shader_parameter("trace_lip",true)
	test.set_shader_parameter("effort",Vector4(.0,.0,.245,.0))
	var image:=await capture()
	var centre:=lip_line(image,0)
	var left:=lip_line(image,-27)-centre
	var right:=lip_line(image,27)-centre
	print("Half-smile rise (mm) ",left," ",right)
	check(left>1.5 and left<3.7 and right>2.8 and right<5.25,"A subtle lift on both sides")
	check(right>left and right-left<2.1,"Keep the slight one-sided smile")
	for side in [-1,1]:
		var tip:=lip_line(image,side*27)
		check(tip-lip_line(image,side*29)<.52,"No downturn at the lip corner")
		check(tip>lip_line(image,side*19),"Smile still rises toward the cheek")
	test.set_shader_parameter("trace_lip",false)

func capture()->Image:
	for i in 3:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=SIZE
	root.content_scale_size=SIZE
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	var stage:=Node3D.new()
	root.add_child(stage)
	stage.add_child(camera)
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.background_color=Color.BLACK
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.036
	var study:=key()
	for id in [1,2]:
		var face:=Portrait.new()
		var shirt:=ShaderMaterial.new()
		shirt.shader=preload("res://scripts/cartoon_hero.gdshader")
		face.attach(stage,shirt,-1,-1)
		face.cast_lead(id==2)
		face.set_process(false)
		face.get_node("Groom").hide()
		var test:=ShaderMaterial.new()
		test.shader=study
		for item in face.finish.shader.get_shader_uniform_list():
			var value=face.finish.get_shader_parameter(item.name)
			if value!=null:test.set_shader_parameter(item.name,value)
		test.set_shader_parameter("pose_time",.65)
		face.material_override=test
		camera.position=Vector3(0.,.043,1.)
		if id==1:await quiet_smile(test)
		var previous:=.0
		var wide:=.0
		var name_tag:="Player %d "%id
		for amount in [.0,.38,.49,.61,.71,.82,.93,1.,.0,-.1,-.2]:
			test.set_shader_parameter("effort",Vector4(.0,.0,maxf(.0,amount),.0))
			if amount<0.:
				test.set_shader_parameter("speech",Vector4(.58,.013,.522,.36) if amount>-.15 else Vector4(.303,.64,.0,.29))
			var pic:=await capture()
			var centre:=sample_at(pic,0)
			var left:=sample_at(pic,-15)
			var right:=sample_at(pic,15)
			if amount==.0:
				check(maxf(centre.x,maxf(left.x,right.x))<.12,name_tag+"lip seal at rest")
				previous=.0
			elif amount>0.:
				check(centre.x>=previous-.25 and centre.x<=previous+2.15,name_tag+"smooth jaw travel")
				check(centre.x>=maxf(left.x,right.x)-.28,name_tag+"coherent release across lips")
				if amount==.61:check(centre.y>1.5 and centre.y<4.,name_tag+"partial grin")
				previous=centre.x
				if amount==1.:
					check(centre.y>3.55 and centre.y<5.75,name_tag+"central tooth height")
					check(minf(left.y,right.y)>.60*centre.y,name_tag+"rounded arch")
					check(absf(left.w-right.w)<1.,name_tag+"balanced mouth corners")
					check(.5*(left.w+right.w)-centre.w<4.,name_tag+"soft lower lip curve")
			elif amount>-.15:
				wide=centre.x
				check(wide>7.5 and wide<15.,name_tag+"open vowel")
			else:
				check(centre.x>2. and centre.x<.56*wide,name_tag+"rounded vowel")
			print(id," @ ",amount," ",centre," ",left," ",right)
		face.queue_free()
		await process_frame
	if errors==0:print("PASS smile_render")
	quit(int(errors>0))
