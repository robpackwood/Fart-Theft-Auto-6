extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

# Use the real materials, textures and blend shapes on each rasterizer.
# The off-screen suite can validate bindings, but cannot read back ink.
const Portrait := preload("res://scripts/portrait.gd")
var camera := Camera3D.new()
var mistakes := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		mistakes += 1
		push_error(label)
	else:
		print("OK ",label)

func picture(id: String) -> Image:
	for i in 3:
		await process_frame
		RenderingServer.force_draw(false,1./60.)
	var image := root.get_texture().get_image()
	if "--save" in OS.get_cmdline_user_args():
		image.save_png("user://face-"+id+".png")
	return image

func at(p: Vector2, shot: Image) -> Vector2i:
	var uv := camera.unproject_position(Vector3(p.x,p.y,.1))/root.get_visible_rect().size
	return Vector2i(uv*Vector2(shot.get_size()))

func swatch(shot: Image, x: float, y: float, radius := 3) -> Color:
	var point := at(Vector2(x,y),shot)
	var ink := Color(0,0,0,0)
	for i in range(-radius,radius+1):
		for j in range(-radius,radius+1):
			ink += shot.get_pixelv(point+Vector2i(i,j))
	return ink / float((radius*2+1)**2)

func difference(a: Image, b: Image, p: Vector2, span: Vector2i) -> float:
	var origin := at(p,a)
	var total := 0.
	for x in range(-span.x,span.x+1):
		for y in range(-span.y,span.y+1):
			var point := origin + Vector2i(x,y)
			var diff := a.get_pixelv(point)-b.get_pixelv(point)
			total += absf(diff.r)+absf(diff.g)+absf(diff.b)
	return total/((span.x*2+1)*(span.y*2+1))

# Sample a 4 mm strip across the smile in the orthographic portrait.
func enamel_height(image: Image, offset: float = 0.) -> float:
	var top := at(Vector2(offset,.055),image)
	var bottom := at(Vector2(offset,.038),image)
	var span := at(Vector2(offset+.002,.0),image).x-top.x
	var visible := 0
	for x in range(top.x-span,top.x+span+1):
		for y in range(top.y,bottom.y):
			var c := image.get_pixel(x,y)
			# Enamel stays close to neutral in shadow. Compatibility draws
			# much darker side teeth than Forward+, even at the same pose.
			if c.g>.2 and c.g>.8*c.r:
				visible+=1
	return .017*visible/((span*2+1)*(bottom.y-top.y))

func smile_sequence(mat: ShaderMaterial) -> void:
	var previous_size := camera.size
	var previous_y := camera.position.y
	camera.position.y=.042
	camera.size=.044
	var heights: Array[float]=[]
	for amount in [.0,.44,1.,.0]:
		mat.set_shader_parameter("effort",Vector4(.0,.0,amount,.0))
		var image:=await picture("smile-%d"%heights.size())
		heights.append(enamel_height(image))
		if amount==1.:
			# The centre can open normally even when both sides pinch inward.
			var narrower:=minf(enamel_height(image,-.016),enamel_height(image,.016))
			print("Heartbreaker side opening in metres ",narrower)
			check(narrower>.44*heights[-1],"Heartbreaker's full smile opens across the side teeth")
	camera.size=previous_size
	camera.position.y=previous_y
	print("Heartbreaker centre opening in metres ",heights)
	check(heights[0]<.00025 and heights[3]<.00025,"Lips seal before and after the smile")
	check(heights[1]>.00065 and heights[1]<heights[2] and heights[2]<.0085,
		"Heartbreaker shows the central teeth gradually through a half smile")

# Exercise the playable sculpts and their real eyelids separately from
# the base face. Hold the clock still to isolate blink and speech motion.
func players(face:Portrait)->void:
	face.source=ShaderMaterial.new()
	face.source.shader=preload("res://scripts/cartoon_hero.gdshader")
	face.set_process(false)
	var mat:=face.finish
	mat.set_shader_parameter("phase",.0)
	mat.set_shader_parameter("attention",Vector2.ZERO)
	mat.set_shader_parameter("reaction",Vector3.ZERO)
	for id in [1,2]:
		face.cast_lead(id==2)
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			var name:="singer" if id==2 else "finger"
			var tile:=load("res://assets/detail/"+name+"_light.res")
			check(mat.get_shader_parameter("head_light")==tile,name+" uses its own skin light bake")
			var worn=load("res://assets/detail/singer_frame.res") if id==2 else null
			check(mat.get_shader_parameter("frame_light")==worn,"Only Heartbreaker has the fixed aviator shadow")
			if id==2:
				var lens:=preload("res://scripts/block_light.gd").eyewear()
				for field in ["solar_film","rolled_gold"]:
					check(lens.get_shader_parameter(field) is Texture2D,"Aviators bind "+field)
			for field in ["vellus","lip_map","dental_layer","strand_map","iris_structure","smile_light","voice_light"]:
				check(mat.get_shader_parameter(field) is Texture2D,name+" binds "+field)
		mat.set_shader_parameter("effort",Vector4.ZERO)
		mat.set_shader_parameter("speech",Vector4.ZERO)
		mat.set_shader_parameter("pose_time",.65)
		if id==2:await smile_sequence(mat)
		var still:=await picture("player-"+str(id))
		if id==1:
			mat.set_shader_parameter("effort",Vector4(0.,0.,.245,0.))
			var half_smile:=await picture("half-smile")
			check(enamel_height(half_smile)<.00045,"Finger keeps a closed smile in the back-to-back pose")
			mat.set_shader_parameter("speech",Vector4(.6,.25,.0,.0))
			var word:=await picture("speaking")
			check(difference(word,half_smile,Vector2(0.,.041),Vector2i(17,8))>.025,"Speaking releases the closed smile")
			mat.set_shader_parameter("speech",Vector4.ZERO)
		mat.set_shader_parameter("effort",Vector4(0.,0.,0.,1.))
		var closed:=await picture("closed-"+str(id))
		mat.set_shader_parameter("effort",Vector4.ZERO)
		# Test the timed blink separately from a forced wince. The short
		# seal and slower opening must affect both eyes in the same frame.
		var start := 2.45 if id==1 else 3.19
		mat.set_shader_parameter("pose_time",start+.086)
		var blink:=await picture("seal-"+str(id))
		mat.set_shader_parameter("pose_time",start+.30)
		var release:=await picture("release-"+str(id))
		for side in [-1.,1.]:
			var socket := Vector2(.031*side,.112)
			var span := Vector2i(10,3)
			var moved := difference(release,blink,socket,span)
			var sealed := difference(closed,blink,socket,span)
			check(moved>.05 and sealed<moved*.54,"Player %d blinks and reopens eye %d"%[id,side])
		mat.set_shader_parameter("pose_time",.65)
		mat.set_shader_parameter("effort",Vector4(.0,.0,.83,.0))
		var grin:=await picture("grin-"+str(id))
		var cheek:=difference(still,grin,Vector2(.039,.083),Vector2i(9,6))
		var crease:=difference(still,grin,Vector2(.031,.112),Vector2i(10,3))
		print("Player ",id," cheek and lid lift ",[cheek,crease])
		check(cheek>.008 and crease>.019,"Player %d smiles with cheeks and eyes"%id)
		mat.set_shader_parameter("effort",Vector4.ZERO)
		mat.set_shader_parameter("speech",Vector4(.64,.03,.06,0.))
		var talking:=await picture("vowel-"+str(id))
		var eyelid:=difference(still,closed,Vector2(.031,.112),Vector2i(10,3))
		var centre:=Vector2(.0,.042 if id==1 else .048)
		var speaking:=difference(still,talking,centre,Vector2i(18,8))
		var skull:=difference(still,talking,Vector2(.0,.159),Vector2i(12,6))
		print("Player ",id," eyelid, speech, forehead ",[eyelid,speaking,skull])
		check(eyelid>.056 and speaking>.065 and skull<.006,"Player %d has moving eyelids and lips with a stable forehead"%id)

# Hold lighting, pigment, expression and camera fixed while removing
# just one contribution. Catch a dropped shader binding on either backend.
func residents(stage:Node3D)->void:
	for id in [9,59,111]:
		var face:=Portrait.new()
		face.attach(stage,null,id,-1)
		face.set_process(false)
		var finish:=face.finish
		finish.set_shader_parameter("pose_time",1.975)
		var aged:=await picture("citizen-%d"%id)
		finish.set_shader_parameter("years_fit",.0)
		var base:=await picture("base-%d"%id)
		finish.set_shader_parameter("silver",.0)
		var dye:=await picture("dye-%d"%id)
		var cheek:=difference(aged,base,Vector2(.032,.045),Vector2i(25,25))
		var eye:=difference(aged,base,Vector2(.031,.113),Vector2i(9,3))
		var hair:=difference(base,dye,Vector2(.006,.194),Vector2i(24,14))
		print("Resident ",id," cheek, eye, dye ",[cheek,eye,hair])
		check(cheek>.009 and eye<.006,"Age shapes move the lower face and spare the eye socket for %d"%id)
		check(hair>.04,"Silvered roots and strands render on %d"%id)
		face.free()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode = Window.MODE_WINDOWED
	# Read back the same size even if macOS opens the game maximized.
	root.content_scale_size = Vector2i(432,270)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size = root.content_scale_size
	root.msaa_3d = Viewport.MSAA_DISABLED
	var stage := Node3D.new()
	root.add_child(stage)
	stage.add_child(camera)
	camera.position = Vector3(0,.109,.78)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .257
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30,-27,0)
	light.light_energy = .95
	stage.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("334766")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_energy = .63
	world.environment.ambient_light_color = Color("ceddfa")
	stage.add_child(world)
	var face := Portrait.new()
	face.attach(stage,null,-1,-1)
	RenderingServer.global_shader_parameter_set("gas_portrait_time",.65)
	var calm := await picture("calm")
	var skin := swatch(calm,.036,.079)
	var hair := swatch(calm,.009,.191)
	var lid := swatch(calm,-.031,.112,1)
	var lip := swatch(calm,.0,.04,1)
	print("Skin, hair, iris, lips ",[skin,hair,lid,lip])
	check(skin.r>skin.b+.055 and skin.g>skin.b and skin.g>.13,"Warm living skin")
	check(hair.r>hair.b and hair.r<skin.r*.68,"Separate warm dark locks on the crown")
	check(lip.r>lip.b+.07 and lip.g<skin.g,"Lip colour below the nose")
	face.finish.set_shader_parameter("attention",Vector2(.004,0))
	var gaze := await picture("gaze")
	var pupil := difference(calm,gaze,Vector2(-.031,.112),Vector2i(10,3))
	var held := difference(calm,gaze,Vector2(.046,.077),Vector2i(9,12))
	print("Moving eyes and still cheek ",[pupil,held])
	check(pupil>.039 and held<.006,"A glance moves only the eyes")
	face.finish.set_shader_parameter("effort",Vector4(0,0,0,1))
	var squeeze := await picture("squeeze")
	var blink := difference(gaze,squeeze,Vector2(.031,.112),Vector2i(11,3))
	face.finish.set_shader_parameter("effort",Vector4(0,0,1,0))
	var laugh := await picture("laugh")
	var jaw := difference(squeeze,laugh,Vector2(0,.041),Vector2i(22,9))
	print("Blink, laugh ",[blink,jaw])
	check(blink>.065 and jaw>.095,"Lids close and the jaw opens")
	face.finish.set_shader_parameter("effort",Vector4.ZERO)
	face.finish.set_shader_parameter("reaction",Vector3(1,0,1))
	var gasp := await picture("gasp")
	var parted := difference(laugh,gasp,Vector2(0,.036),Vector2i(19,10))
	print("Gasp ",parted)
	check(parted>.10,"A wet and startled face differs from a laugh")
	await players(face)
	face.visible = false
	await residents(stage)
	var hand := MeshInstance3D.new()
	hand.mesh = preload("res://assets/portraits/palm.res")
	hand.material_override = preload("res://scripts/cartoon_hero.gd").palm_material()
	hand.rotation.y = PI*.5
	hand.position.y = .184
	stage.add_child(hand)
	var open := await picture("open")
	ObjectValues.write(hand, "grip",.5)
	var bent := await picture("bent")
	ObjectValues.write(hand, "grip",1.)
	var closed := await picture("closed")
	var flesh := swatch(open,0.,.14)
	var first := difference(open,bent,Vector2(0.,.063),Vector2i(47,43))
	var second := difference(bent,closed,Vector2(0.,.063),Vector2i(47,43))
	print("Palm and finger poses ",[flesh,first,second])
	check(flesh.r>flesh.b+.075 and flesh.g>flesh.b and flesh.g>.15,"The hands have textured skin")
	check(first>.045 and second>.045,"The fingers curl, then fold into the palm")
	hand.hide()
	var band := preload("res://scripts/tailored_clothes.gd").new()
	band.timepiece()
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://scripts/cartoon_hero.gdshader")
	band.dress(finish,3)
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		finish.set_shader_parameter("dial_tile",load("res://assets/detail/timepiece.res"))
		for field in ["dial_tile","top_thread","sole_relief"]:
			check(finish.get_shader_parameter(field) is Texture2D,"Wardrobe binds "+field)
	finish.set_shader_parameter("weave",preload("res://scripts/material_grain.gd").grain())
	var wrist := Node3D.new()
	wrist.rotation.y = PI*.5
	wrist.position.y = .109+.224
	stage.add_child(wrist)
	band.attach(wrist,finish)
	camera.size = .068
	var dial := await picture("watch")
	var hold := await picture("still")
	RenderingServer.global_shader_parameter_set("gas_portrait_time",16.)
	var later := await picture("sweep")
	var delta := difference(dial,later,Vector2(0.,.109),Vector2i(63,63))
	var same := difference(dial,hold,Vector2(0.,.109),Vector2i(63,63))
	print("Wristwatch movement ",[same,delta])
	check(same<.001 and delta>.009,"The watch advances only when game time runs")
	RenderingServer.global_shader_parameter_set("gas_portrait_time",-1.)
	stage.queue_free()
	await process_frame
	await process_frame
	if not mistakes:print("PASS portrait_render")
	quit(mistakes)
