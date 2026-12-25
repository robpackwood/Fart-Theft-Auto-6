extends SceneTree

# Measure the aperture at the actual moving lid margins. A colour key
# replaces lighting after the production deformation and iris lookup.
const Portrait := preload("res://scripts/portrait.gd")
const DIMENSIONS := Vector2i(720,234)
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
	# Change only the incident ray. Holding the socket fixed isolates
	# corneal refraction from perspective, eye aim and the blink pose.
	eye="uniform float ray_x;\n"+eye.replace("refract(-eye_view,",
		"refract(-normalize(eye_view+vec3(ray_x,0.,0.)),")
	eye=eye.insert(eye.rfind("}"),"pigment=vec3(1.,1.-iris_mask,.0);\n")
	code=code.replace('#include "res://scripts/portrait_eyes.gdshaderinc"',eye)
	code=code.replace("render_mode cull_disabled","render_mode unshaded, cull_disabled")
	code=code.replace("ALBEDO=max(color,vec3(0.0));",
		"ALBEDO=part==1?color:vec3(.0,.0,float(part==5 && UV2.y>2.5 && UV2.y<3.5));")
	study.code=code.replace("EMISSION=bounce;","EMISSION=vec3(.0);")
	return study

func capture()->Image:
	for i in 3:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func opening(pic:Image,side:int,id:int,shut:bool)->void:
	var middle:=DIMENSIONS.x>>1
	var first:=DIMENSIONS.x
	var last:=0
	var pupil:=Vector2.ZERO
	var count:=0
	var exposed:=0
	for x in range(middle+side*225-121,middle+side*225+121):
		for y in range(32,DIMENSIONS.y-32):
			var key:=pic.get_pixel(x,y)
			if key.r<.65:continue
			first=mini(first,x)
			last=maxi(last,x)
			exposed+=1
			if key.g<.65:continue
			pupil+=Vector2(x,y)
			count+=1
	if shut:
		check(exposed<10,"Eyelids seal on %d side %d (%d pixels)"%[id,side,exposed])
		return
	check(count>130 and last>first,"Pupil visible on %d side %d"%[id,side])
	if count<=130 or first>=last:return
	pupil/=float(count)
	var centre:=(first+last)*.5
	var top:=DIMENSIONS.y
	var bottom:=0
	for y in DIMENSIONS.y:
		if pic.get_pixel(roundi(centre),y).r>.65:
			top=mini(top,y)
			bottom=y
	var offset:=Vector2((pupil.x-centre)*side,(top+bottom)*.5-pupil.y)/PIXELS_MM
	var height:=(bottom-top)/PIXELS_MM
	print("Eye ",id," ",side," offset mm ",offset," gap ",height)
	check(height>4.7 and height<9.5,"Lid aperture on %d side %d"%[id,side])
	check(absf(offset.y)<1.65 and offset.x> -2.2 and offset.x<.86,
		"Resting pupil in socket on %d side %d"%[id,side])

func refraction(material:ShaderMaterial,id:int)->void:
	var centroids:Array[Vector2]=[]
	for slope in [-.46,.46]:
		material.set_shader_parameter("ray_x",slope)
		var pic:=await capture()
		var pair:=Vector2.ZERO
		for side in 2:
			var count:=0
			for x in range(side*360+26,side*360+334):
				for y in range(32,DIMENSIONS.y-32):
					if pic.get_pixel(x,y).g<.65:continue
					count+=1
					pair[side]+=x
			check(count>130,"Off-axis pupil visible on %d side %d"%[id,side])
			pair[side]/=maxi(count,1)
		centroids.append(pair)
	material.set_shader_parameter("ray_x",.0)
	var shift:=(centroids[1]-centroids[0])/PIXELS_MM
	print("Optical shift ",id," mm ",shift)
	check(shift.x>1.1 and shift.y>1.1 and shift.x<2.65 and shift.y<2.65 and absf(shift.x-shift.y)<.25,
		"Both irises exhibit comparable depth behind the cornea on %d"%id)

func inside_jaw(id:int)->void:
	# Read just the chin. The rear lining may be visible between the
	# lips, but must remain behind the skin even on a narrow jaw.
	camera.position.y=.011
	var pic:=await capture()
	var free:=0
	for y in range(45,pic.get_height()-12):
		for x in range(90,pic.get_width()-90):
			if pic.get_pixel(x,y).b>.65:free+=1
	check(free==0,"Mouth backing inside the chin on %d (%d pixels)"%[id,free])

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
	for id in range(-2,Portrait.CAST.size()):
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
		for shut in [false,true]:
			test.set_shader_parameter("effort",Vector4(0.,0.,0.,float(shut)))
			var pic:=await capture()
			for side in [-1,1]:opening(pic,side,id,shut)
		test.set_shader_parameter("effort",Vector4.ZERO)
		if id<3:await refraction(test,id)
		await inside_jaw(id)
		face.queue_free()
		await process_frame
	if errors==0:print("PASS eye_render")
	quit(int(errors>0))
