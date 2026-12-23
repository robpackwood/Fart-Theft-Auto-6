extends SceneTree

# Draw the small radio and sprint portraits from the same actors and
# expressions as the street. The game only needs the finished atlas.
const Actor=preload("res://scripts/cartoon_hero.gd")
const SIZE:=512
const OUT:="res://assets/portraits/callers.res"

class Studio extends Node3D:
	const Relief:=preload("res://scripts/relief.gd")
	var runner:=preload("res://scripts/runner.gd").new()
	var boxing:=preload("res://scripts/wind_boxing.gd").new()
	var backlot:={"carrying":false}
	var jump_height:=.0
	var wet:=false
	var running:=false
	var city:
		get:return self
	func wet_footstep_height(_at:Vector3)->float:return .023

var stage:=Studio.new()
var lens:=Camera3D.new()
var model:=SubViewport.new()
var plate:=SubViewport.new()
var ink:=ShaderMaterial.new()

func _initialize():call_deferred("bake")

func light(at:Vector3,power:float,hue:Color)->void:
	var lamp:=DirectionalLight3D.new()
	stage.add_child(lamp)
	lamp.light_energy=power
	lamp.light_color=hue
	lamp.look_at(-at,Vector3.UP)

func setup():
	RenderingServer.global_shader_parameter_set("gas_portrait_time",1.574)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.mode=Window.MODE_WINDOWED
	root.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	for vp:SubViewport in [plate,model]:
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		vp.own_world_3d=true
		vp.size=Vector2i.ONE*SIZE*2
	root.add_child(plate)
	plate.add_child(model)
	model.transparent_bg=true
	model.msaa_3d=Viewport.MSAA_4X
	model.add_child(stage)
	stage.add_child(lens)
	lens.make_current()
	var e:=Environment.new()
	lens.environment=e
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color.TRANSPARENT
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("e4edff")
	e.ambient_light_energy=.285
	light(Vector3(-.705,.77,-1.),1.08,Color("fff8f3"))
	light(Vector3(.64,.04,-.45),.284,Color("bdedff"))
	light(Vector3(-.55,.49,1.),1.22,Color("ffcd4c"))
	light(Vector3(.874,.63,.48),.748,Color("74e3ff"))
	ink.shader=preload("res://docs/portraits/callers.gdshader")
	var card:=TextureRect.new()
	card.material=ink
	card.texture=model.get_texture()
	card.size=plate.size
	plate.add_child(card)

func bake():
	if DisplayServer.get_name()=="headless":
		push_error("A rendering device is needed to bake the caller portraits.")
		quit(1)
		return
	setup()
	var atlas:=Image.create(SIZE*2,SIZE*2,false,Image.FORMAT_RGB8)
	for id in [1,2]:
		var base:=Node3D.new()
		stage.add_child(base)
		var star:=Actor.new()
		base.add_child(star)
		star.choose_lead(id)
		star.set_process(false)
		if id==2:
			var kit=preload("res://scripts/wardrobe.gd").new()
			kit.optics(1,true)
			var finish:=preload("res://scripts/block_light.gd").eyewear() if RenderingServer.get_current_rendering_method()=="forward_plus" else star.finish(star.PURPLE)
			kit.attach(star.face,finish)
		star.face.set_process(false)
		for column in 2:
			var squeeze:=column!=0
			star.clock=1.5 if id==1 else 2.8
			star._pose(.0)
			star.body.rotation=Vector3(-.03,.46 if squeeze else -.23,.04)
			star._waist()
			star.head.rotation=Vector3(-.036,-.212,.106) if squeeze else Vector3(.091,.548,-.184)
			var face:=star.face.finish
			face.set_shader_parameter("pose_time",1.554)
			face.set_shader_parameter("attention",Vector2(-.003,.0015))
			# The quiet reaction uses each lead's own relaxed smile.
			face.set_shader_parameter("effort",Vector4(.0,.81,.0,.951) if squeeze else Vector4(.0,.0,.172 if id==1 else .574,.0))
			face.set_shader_parameter("speech",Vector4(.056,1.,.0,.65) if squeeze else Vector4.ZERO)
			ink.set_shader_parameter("squeeze",squeeze)
			face.set_shader_parameter("reaction",Vector3(.0,.02,.0) if squeeze else Vector3.ZERO)
			var center:=star.pelvis.position+Vector3(.0,.642,.0)
			lens.position=center+Vector3(.0,.023,-1.18)
			lens.look_at(center)
			lens.set_perspective(20.1,.035,5.)
			for i in 6:await RenderingServer.frame_post_draw
			var view:=plate.get_texture().get_image()
			view.convert(Image.FORMAT_RGB8)
			view.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
			atlas.blit_rect(view,Rect2i(0,0,SIZE,SIZE),Vector2i(column,id-1)*SIZE)
		base.free()
	var result:=OK
	var opts:=OS.get_cmdline_user_args()
	if opts.has("--proof"):atlas.save_png("user://view-sheet.png")
	if opts.has("--preview") and opts[0].is_valid_identifier():
		result=atlas.save_png("res://.build-tools/encore/"+opts[0]+"-s.png")
	else:
		atlas.generate_mipmaps()
		result=ResourceSaver.save(ImageTexture.create_from_image(atlas),OUT,ResourceSaver.FLAG_COMPRESS)
	if result!=OK:push_error(error_string(result))
	plate.free()
	await process_frame
	quit(result)
