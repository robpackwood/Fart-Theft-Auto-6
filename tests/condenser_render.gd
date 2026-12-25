extends SceneTree

# Render the actual stored LODs orthographically at a common scale. Make
# each of the four distant motor pivots independently visible to readback.
const KIT:=preload("res://scripts/office_shell.gd")
const WIDTH:=1104
const HEIGHT:=621
var failures:=0
var camera:Camera3D
var roof:MeshInstance3D

func _initialize()->void:call_deferred("run")

func sample(t:float,live:bool=true)->Image:
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(0,1,1,1) if live else Vector4(1,0,0,-1))
	RenderingServer.global_shader_parameter_set("gas_portrait_time",t)
	for i in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func state_change(a:Image,b:Image,centres:Array,r:float)->PackedInt32Array:
	var changed:=PackedInt32Array()
	changed.resize(centres.size()+1)
	for row in range(1,HEIGHT,2):
		for col in range(1,WIDTH,2):
			var diff:=a.get_pixel(col,row)-b.get_pixel(col,row)
			if absf(diff.r)+absf(diff.g)+absf(diff.b)<.039:continue
			var p:=Vector2(col,row)
			var hit:=centres.size()
			for i in centres.size():
				if p.distance_to(centres[i])<r:
					hit=i
					break
			changed[hit]+=1
	return changed

func level(source:ArrayMesh,tier:int)->ArrayMesh:
	if tier==0:return source
	var packed:PackedByteArray=source.get("_surfaces")[0].lods[tier*2-1]
	var ids:PackedInt32Array=[]
	for offset in range(0,packed.size(),2):ids.append(packed.decode_u16(offset))
	var arrays:=source.surface_get_arrays(0)
	arrays[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.set_meta("motors",source.get_meta("motors"))
	return mesh

func probe(frame:Image,at:Vector2)->float:
	var p:=Vector2i(camera.unproject_position(Vector3(at.x,.0,at.y)))
	var amount:=.0
	for j in range(-1,2):
		for k in range(-1,2):
			amount+=frame.get_pixelv(p+Vector2i(j,k)).get_luminance()
	return amount/9.

func contacts()->void:
	# Remove the objects so they cannot cover any of the reference pixels.
	# Compare exactly the same slab and lighting with each footprint.
	camera.size=10.
	camera.position=Vector3(0,10,0)
	camera.rotation_degrees=Vector3(-90,0,0)
	roof.mesh=BoxMesh.new()
	roof.scale=Vector3(9.6,.27,9.6)
	var deck:=ShaderMaterial.new()
	deck.shader=preload("res://scripts/roof_surface.gdshader")
	deck.set_shader_parameter("color",Color("9a9ca2"))
	deck.set_shader_parameter("equipment",preload("res://assets/detail/roof_marks.res"))
	KIT.FINISH.membrane(deck)
	roof.material_override=deck
	var probes:=[Vector2(1.72,-1.32),Vector2(2.55,2.58),Vector2(-.5,4.12)]
	var expected:=[[true,false,false],[true,true,false],[true,true,false],[true,true,true]]
	for wet:bool in [false,true]:
		deck.set_shader_parameter("wet",wet)
		deck.set_shader_parameter("deck_kind",-1)
		var blank:=await sample(.0)
		for i in 4:
			deck.set_shader_parameter("deck_kind",i)
			var frame:=await sample(.0)
			var shade:=PackedFloat32Array()
			for j in probes.size():
				var loss:=probe(blank,probes[j])-probe(frame,probes[j])
				shade.append(loss)
				var matched:=loss>.009 if expected[i][j] else absf(loss)<=.004
				if not matched:
					push_error("Roof contact mismatch on layer %d at %s, wet %s"%[i,probes[j],wet])
					failures+=1
			print("DATA roof ",i," wet ",wet," shade ",shade)

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.unfocusable=true
	root.gui_disable_input=true
	root.size=Vector2i(WIDTH,HEIGHT)
	root.content_scale_size=Vector2i(WIDTH,HEIGHT)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	await process_frame
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.use_taa=false
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.mesh_lod_threshold=.0
	var set_root:=Node3D.new()
	root.add_child(set_root)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-76.,-11.,0.)
	light.light_energy=2.18
	set_root.add_child(light)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.23
	camera.rotation_degrees=Vector3(-90,0,0)
	set_root.add_child(camera)
	var fitting:=KIT.new()
	roof=MeshInstance3D.new()
	roof.material_override=fitting.surface
	set_root.add_child(roof)
	for shape in ["Quay","Terminal","Marine","Chillers0","Chillers1","Chillers2"]:
		var bank:bool=shape.begins_with("Chillers")
		camera.size=3.32 if bank else 2.23
		roof.mesh=level(KIT.EQUIPMENT.get_meta("Chillers"),shape.right(1).to_int()) if bank else KIT.PARTS.get_meta(shape+"Roof")
		var centres:Array=roof.mesh.get_meta("motors")
		camera.position=Vector3(.0,4.,centres[0].y)
		var points:Array=[]
		for c:Vector2 in centres:
			points.append(camera.unproject_position(Vector3(c.x,1.,c.y)))
		var radius:=.347*HEIGHT/camera.size
		var a:=await sample(.0)
		var b:=await sample(.063)
		var held:=await sample(.063)
		var dark1:=await sample(.51,false)
		var dark2:=await sample(.613,false)
		var motion:=state_change(a,b,points,radius)
		var pause:=state_change(b,held,points,radius)
		var outage:=state_change(dark1,dark2,points,radius)
		print("DATA ",shape," fans ",motion," clock held ",pause," blackout ",outage)
		if "--save" in OS.get_cmdline_user_args():a.save_png("user://"+shape+"Fan.png")
		var invalid:=centres.size()!=(4 if bank else 2) or motion[-1]>4
		for i in centres.size():
			invalid=invalid or motion[i]<32
		for i in pause.size():
			invalid=invalid or pause[i]>0 or outage[i]>0
		if invalid:
			push_error("Unexpected fan movement on "+shape)
			failures+=1
	# Reject any rotation accidentally applied to sheet glass or tank paint.
	for shape in ["Tank","Extractor","NorthLights"]:
		roof.mesh=KIT.EQUIPMENT.get_meta(shape)
		var skylights:bool=shape=="NorthLights"
		camera.size=8.2 if skylights else 2.4
		camera.look_at_from_position(Vector3(5.95,3.16,5.42),Vector3.UP*.6)
		fitting.surface.set_shader_parameter("night",true)
		var a:=await sample(.0)
		var b:=await sample(.19)
		var c:=await sample(.19,false)
		var drift:=state_change(a,b,[],0.)
		var current:=state_change(b,c,[],0.)
		print("DATA ",shape," drift ",drift," lighting ",current)
		if drift[0]>0 or (current[0]<32 if skylights else current[0]>0):
			push_error("Unexpected motion or power state on "+shape)
			failures+=1
	# Measure diffuse occlusion separately from the direct highlight on
	# the wet film. The latter can brighten a darker part of the deck.
	light.light_specular=.0
	await contacts()
	RenderingServer.global_shader_parameter_set("gas_portrait_time",-1.)
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(0,1,1,1))
	set_root.queue_free()
	await process_frame
	if not failures:print("PASS condenser_render")
	quit(1 if failures else 0)
