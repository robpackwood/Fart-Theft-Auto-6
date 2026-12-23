extends MeshInstance3D

# One planar reflection per room. The mirrored camera sees the room and
# actor. A dedicated bit excludes the mirror and prevents texture feedback.
const HALL:=1<<17
const ACTOR:=1<<16
const SILVER:=1<<19
var buffer:=SubViewport.new()
var lens:=Camera3D.new()
var face:=QuadMesh.new()
var finish:=ShaderMaterial.new()
var viewer:Camera3D
var previous:=0
var parts:={}
var previous_eye:=Vector3.INF
var renew:=.0
var active:=false

func _ready()->void:
	name="StudioMirror"
	visible=false
	mesh=face
	layers=SILVER
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	buffer.name="Reflection"
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	buffer.use_occlusion_culling=false
	buffer.size=Vector2i(896,384)
	add_child(buffer)
	lens.cull_mask=HALL|ACTOR
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	buffer.add_child(lens)
	lens.make_current()
	finish.shader=preload("res://scripts/silver.gdshader")
	finish.set_shader_parameter("reflection",buffer.get_texture())
	material_override=finish

func mount(at:Vector3,wide:float)->void:
	position=at
	rotation.y=PI*.5
	face.size=Vector2(wide,1.841)
	buffer.size=Vector2i(960,clampi(roundi(960.*face.size.y/wide),288,648))
	finish.set_shader_parameter("width",wide)
	active=true
	previous_eye=Vector3.INF
	renew=.0
	show()

func release()->void:
	if not active:return
	if is_instance_valid(viewer):
		viewer.cull_mask=previous
		viewer=null
	for unit in parts:
		if is_instance_valid(unit):unit.layers=parts[unit]
	parts.clear()
	buffer.render_target_update_mode=SubViewport.UPDATE_DISABLED
	hide()
	active=false

func reflect_room(g:Node3D,dt:float,force:bool)->void:
	if not active:return
	if not viewer:
		viewer=g.camera
		previous=viewer.cull_mask
	var first:bool=not g.player.visible
	if first and parts.is_empty():
		for item:GeometryInstance3D in g.player.find_children("*","GeometryInstance3D",true,false):
			parts[item]=item.layers
			item.layers=ACTOR
	if first:g.player.show()
	viewer.cull_mask=(previous|SILVER) if first else (previous|SILVER|ACTOR)
	renew-=dt
	var local:=to_local(viewer.global_position)
	# Clip the reflected view just inside the mirror. Offset is measured
	# in the plane of the near clip and its horizontal axis is reversed.
	if local.z<.063:return
	if not force:
		var seen:=false
		for i in [-1.,0.,1.]:
			for j in [-1.,0.,1.]:
				if viewer.is_position_in_frustum(to_global(Vector3(i*face.size.x*.496,j*.897,0))):
					seen=true
					break
			if seen:break
		if not seen:return
		if renew>0. and local.distance_squared_to(previous_eye)<.00008:return
	previous_eye=local
	renew=.039
	var plane:=local.z+.019
	var scale_at:=plane/local.z
	lens.global_transform=global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(local.x,local.y,-local.z))
	lens.set_frustum(face.size.y*scale_at,Vector2(local.x,-local.y)*scale_at,plane,32.)
	buffer.render_target_update_mode=SubViewport.UPDATE_ONCE
