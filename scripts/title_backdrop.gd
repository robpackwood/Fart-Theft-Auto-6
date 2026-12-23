extends Control

# The city panorama stays on the air while a new or returning player tunes in.
const T := preload("res://scripts/air_type.gd")
const Press := preload("res://scripts/press.gd")
const PLAYER_ART:="res://assets/who-dealt-it.png"
const PORTRAIT_LOOK:=7
const VIEWS:=[
	"res://assets/east-bank.png",
	"res://assets/midnight-pursuit.png",
	"res://assets/golden-quay.png",
	"res://assets/flatulent-records.png",
	"res://assets/riverfront-fair.png",
	"res://assets/slider-crossing.png",
	"res://assets/west-end.png",
	"res://assets/riverside-night.png",
	PLAYER_ART
]
const LOOKS:=[3,2,1,8,4,5,6,0,PORTRAIT_LOOK]
const BLEND := 10.0
const DISSOLVE := 1.24
const INK_SHADER:=preload("res://scripts/marquee_ink.gdshader")
const FILM:=preload("res://scripts/afterdark.gdshader")
var shine:=ShaderMaterial.new()
var scene:TextureRect
var next:TextureRect
var veils:Array[TextureRect]=[]
const FRAME:=Vector2(1280,720)
var wide:=false
var dialog:Control

# Let the photos fill the display. Keep the text and buttons on a
# centered 16:9 sheet so input and title safe areas stay consistent.
# The record desk, settings and street use the original game viewport.
func frame_title(overlay:Control=null)->void:
	dialog=overlay
	if dialog:dialog.visibility_changed.connect(_fit_title)
	visibility_changed.connect(_fit_title)
	get_viewport().size_changed.connect(_align_title)
	_fit_title()

func _fit_title()->void:
	if not is_inside_tree():return
	wide=is_visible_in_tree() and not (dialog and dialog.visible)
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND if wide else Window.CONTENT_SCALE_ASPECT_KEEP
	_align_title()

func _align_title()->void:
	if not is_inside_tree():return
	var extra:=(get_viewport_rect().size-FRAME).max(Vector2.ZERO) if wide else Vector2.ZERO
	position=extra*.5
	for shade in veils:
		shade.position=-extra*.5
		shade.size=FRAME+extra
	for pic:TextureRect in [scene,next]:
		if not pic.visible or not pic.is_inside_tree():continue
		var mat:=pic.material as ShaderMaterial
		_position_shot(pic,mat.get_shader_parameter("shot"),mat.get_shader_parameter("phase"))
	_position_meter(extra*.5)

func _position_meter(_margin:Vector2)->void:
	pass

func restore_frame()->void:
	if not wide or not is_inside_tree():return
	wide=false
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP

func _image(tex:Texture2D,box:Rect2)->TextureRect:
	var pic:=TextureRect.new()
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.texture=tex
	pic.position=box.position
	pic.size=box.size
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(pic)
	return pic

func _veil(stops:PackedFloat32Array,colors:PackedColorArray,sideways:bool)->void:
	var fill:=GradientTexture2D.new()
	fill.gradient=Gradient.new()
	fill.gradient.offsets=stops
	fill.gradient.colors=colors
	fill.width=1024 if sideways else 2
	fill.height=2 if sideways else 720
	fill.fill_to=Vector2.RIGHT if sideways else Vector2.DOWN
	var shade:=_image(fill,Rect2(0,0,1280,720))
	shade.stretch_mode=TextureRect.STRETCH_SCALE
	veils.append(shade)

static func film(pic:TextureRect)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=FILM
	# A viewport resize can precede the first frame of the show.
	mat.set_shader_parameter("shot",LOOKS[0])
	mat.set_shader_parameter("phase",0.)
	mat.set_shader_parameter("palace",preload("res://assets/detail/palace.res"))
	pic.material=mat

static func expose(pic:TextureRect,index:int,age:float,clock:float,opacity:float,portrait:=false)->void:
	pic.visible=opacity>.0001
	if not pic.visible:return
	# Incoming slide starts before the cut. Both its scale and motion
	# carry across the handoff between the two texture rectangles.
	var p:=clampf((age+DISSOLVE)/(BLEND+DISSOLVE),.0,1.)
	var look:int=PORTRAIT_LOOK if portrait else LOOKS[index]
	_position_shot(pic,look,p)
	var mat:=pic.material as ShaderMaterial
	mat.set_shader_parameter("shot",look)
	mat.set_shader_parameter("phase",p)
	mat.set_shader_parameter("seconds",clock)
	mat.set_shader_parameter("opacity",opacity)

static func _position_shot(pic:TextureRect,look:int,p:float)->void:
	var visible_size:=pic.get_viewport_rect().size.max(FRAME)
	var factor:=maxf(visible_size.x/FRAME.x,visible_size.y/FRAME.y)
	if look==PORTRAIT_LOOK:
		# Keep both heads in the wide crop and both shirts clear of
		# the buttons when the sides of the street are cropped.
		# Allow one pixel at each edge for float rounding on an exact fit.
		var cover:=visible_size+Vector2(2.,2.)
		var scale_to_fill:=maxf(cover.x/pic.size.x,cover.y/pic.size.y)
		pic.scale=Vector2.ONE*scale_to_fill
		pic.position=(FRAME-pic.size*pic.scale)*.5
		var height:=pic.size.y*pic.scale.y
		var overflow:=maxf(.0,height-cover.y)
		pic.position.y+=maxf(overflow*.21,overflow*.5-height*.081)
		pic.position.x-=maxf(.0,pic.size.x*pic.scale.x-cover.x)*.26
		return
	pic.scale=Vector2.ONE*factor
	pic.position.x=lerpf(-63.,-9.,p) if look in [1,3,4,6] else lerpf(-9.,-63.,p)
	pic.position.y=lerpf(-29.,-9.,p) if look==3 else (-37. if look==0 else -26.)
	# Crop toward the action in tall windows. On wider displays keep
	# the wheel, cab and skyline above the lower caption.
	var pivot:=Vector2([.63,.58,.55,.59,.64,.68,.56,.687,.66][look],.43)
	# Only bias the crop along the axis with spare image. On the
	# fitted axis an off-centre pivot can uncover the opposite edge.
	if visible_size.x*FRAME.y>=visible_size.y*FRAME.x:pivot.x=.5
	else:pivot.y=.5
	pic.position=pic.position*pic.scale+FRAME*pivot*(Vector2.ONE-pic.scale)

func backdrop()->void:
	scene=_image(null,Rect2(-32,-14,1352,761))
	next=_image(null,Rect2(-58,-14,1352,761))
	film(scene)
	film(next)
	shine.shader=INK_SHADER
	shine.set_shader_parameter("emblem",true)
	_veil(PackedFloat32Array([0.,.232,.36,.94,1.]),PackedColorArray([Color("04091cf4"),Color("0b1022b2"),Color("080f2609"),Color("090d1800"),Color("04072336")]),true)
	_veil(PackedFloat32Array([0.,.16,.684,.824,1.]),PackedColorArray([Color("06091556"),Color("06091500"),Color("06091500"),Color("070d20dc"),Color("050718ff")]),false)
	var mark:=_image(preload("res://assets/gas-city-logo.png"),Rect2(22,14,464,272))
	mark.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.material=shine
	mark.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
