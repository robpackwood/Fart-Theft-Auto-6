extends Node3D

# Recycle only the nearby display geometry. The sector batches behind
# these windows continue to draw uninterrupted at driving distance.
const Kit:=preload("res://scripts/high_street_details.gd")
const T:=preload("res://scripts/air_type.gd")
const Relief:=preload("res://scripts/relief.gd")
const RANGE:=96.
const LEAD:=42.
const RELEASE:=RANGE+15.
var frames:={}
var displays:={}
var in_use:={}
var spare:Array[Node3D]=[]
var last:=Vector3.INF
var last_ahead:=Vector3.INF
var finish:ShaderMaterial
var hinge:ArrayMesh
var book:RefCounted
var view:SubViewport
var glass:MeshInstance3D
var lens:Camera3D
var threshold:=Transform3D.IDENTITY

func setup(city:Node3D,registry:RefCounted)->void:
	name="WindowDisplays"
	book=registry
	finish=city.shopfronts.enamel
	hinge=city.shopfronts.hinge
	city.add_child(self)
	for item:Dictionary in book.fronts:
		var id:int=item.id
		if not frames.has(id):
			var kit:=Kit.new()
			kit.frame_door(id,true)
			frames[id]=kit.bake()
		if item.zone in ["sign","new"] and not displays.has(id):
			var kit:=Kit.new()
			kit.display_case(id)
			if item.zone=="new":
				kit.marquee(id)
				kit.frame_door(id,false)
			displays[id]=kit.bake()

func _part(parent:Node3D)->MeshInstance3D:
	var piece:=MeshInstance3D.new()
	parent.add_child(piece)
	piece.material_override=finish
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

func _window()->Node3D:
	if not spare.is_empty():return spare.pop_back()
	var shop:=Node3D.new()
	add_child(shop)
	_part(shop)
	var frame:=_part(shop)
	var leaf:=_part(frame)
	leaf.mesh=hinge
	leaf.scale=Vector3(.93,.985,1)
	leaf.position=Vector3(-.752,.135,.312)
	var letters:=Label3D.new()
	letters.font_size=92
	letters.outline_size=3
	letters.double_sided=false
	letters.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	shop.add_child(letters)
	return shop

func install(f:Dictionary)->Node3D:
	if f.door!=null:return in_use[f.step]
	var shop:=_window()
	var out:Vector3=f.normal
	var id:int=f.id
	shop.transform=Transform3D(Basis(Vector3.UP,atan2(out.x,out.z)),f.edge)
	var frame:MeshInstance3D=shop.get_child(1)
	var windows:MeshInstance3D=shop.get_child(0)
	frame.mesh=frames[id]
	windows.mesh=displays.get(id)
	windows.visible=windows.mesh!=null
	var p:Vector3=f.edge+Vector3.UP.cross(out)*f.shift
	var h:=Relief.ground(p)
	var diff:float=h-f.edge.y
	# A level landing on a sloped street stays within one step of the pavement.
	frame.position=Vector3(f.shift,diff,.155 if f.zone=="house" else .072 if f.zone=="sign" else .0)
	if f.zone=="new":frame.position.z=.085
	windows.position=Vector3(f.shift,diff,0)
	var leaf:Node3D=frame.get_child(0)
	leaf.rotation.y=0.
	f.door=leaf
	var letters:Label3D=shop.get_child(2)
	letters.visible=f.zone in ["new","house","sign","office"]
	if letters.visible:
		var banner:bool=f.zone=="new"
		var home:bool=f.zone in ["house","office"]
		letters.font=T.HEAD if banner and id%2 else T.NARROW if banner else T.BOLD
		letters.text=f.title if banner else f.title.get_slice(" ",0) if home else "OPEN"
		letters.modulate=Kit.PAPER_WHITE if banner or home else T.MINT
		letters.position=Vector3(0,2.687,.716) if banner else Vector3(-1.338,1.582,.36) if home else Vector3(1.858,1.77,.322)
		letters.position+=windows.position
		letters.pixel_size=minf((.626 if banner else .136)/92.,(4.94 if banner else .673)/maxf(1.,letters.font.get_string_size(letters.text,HORIZONTAL_ALIGNMENT_LEFT,-1,92).x))
	shop.show()
	in_use[f.step]=shop
	shop.set_meta("entry",f)
	return shop

func update(at:Vector3,keep:Dictionary,travel:=Vector3.ZERO)->void:
	at.y=0.
	# Prefetch turns and reverse approaches using the traffic predictor.
	# Keep a full radius behind the camera so looking back is immediate.
	travel.y=0.
	var ahead:=at+travel.limit_length(LEAD)
	if at.distance_squared_to(last)<25. and ahead.distance_squared_to(last_ahead)<100.:return
	last=at
	last_ahead=ahead
	for key:Vector3 in in_use.keys():
		if minf(key.distance_squared_to(at),key.distance_squared_to(ahead))<RELEASE*RELEASE:continue
		var shop:Node3D=in_use[key]
		var door:Dictionary=shop.get_meta("entry")
		if keep==door:continue
		door.door=null
		shop.remove_meta("entry")
		shop.hide()
		spare.append(shop)
		in_use.erase(key)
	var lo:=at.min(ahead)-Vector3.ONE*RANGE
	var hi:=at.max(ahead)+Vector3.ONE*RANGE
	for i in range(floori(lo.x/48.),floori(hi.x/48.)+1):
		for j in range(floori(lo.z/48.),floori(hi.z/48.)+1):
			for f:Dictionary in book.sectors.get(Vector2i(i,j),[]):
				if f.door==null and minf(at.distance_squared_to(f.step),ahead.distance_squared_to(f.step))<RANGE*RANGE:install(f)

# The shop window uses the same furnished room as the walk-in camera.
# Only one doorway needs this view, and only during the opening animation.
func reveal(f:Dictionary,room:Node3D)->void:
	if not view:
		if DisplayServer.get_name()=="headless":return
		view=SubViewport.new()
		view.size=Vector2i(360,468)
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.disable_3d=false
		add_child(view)
		lens=Camera3D.new()
		lens.cull_mask=room.HALL
		lens.keep_aspect=Camera3D.KEEP_HEIGHT
		view.add_child(lens)
		lens.make_current()
		glass=MeshInstance3D.new()
		var plane:=QuadMesh.new()
		plane.size=Vector2(1.523,1.978)
		glass.mesh=plane
		glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var surface:=StandardMaterial3D.new()
		surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		surface.albedo_texture=view.get_texture()
		glass.material_override=surface
		add_child(glass)
	var frame:Node3D=f.door.get_parent()
	threshold=frame.global_transform.translated_local(Vector3(0,1.119,.27))
	glass.global_transform=threshold
	glass.show()
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	peek(room)

func peek(room:Node3D)->void:
	if not glass or not glass.visible:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var local:=threshold.affine_inverse()*cam.global_position
	local.z=clampf(local.z,.52,7.)
	local.x=clampf(local.x,-2.,2.)
	local.y=clampf(local.y,-.4,1.24)
	lens.global_transform=room.global_transform.translated_local(Vector3(0,1.119,3.94)+local)
	lens.set_frustum(1.978,Vector2(-local.x,-local.y),local.z,24.)

func shut()->void:
	if glass:
		glass.hide()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
