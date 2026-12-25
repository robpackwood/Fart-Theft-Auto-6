extends SceneTree

const Gear:=preload("res://scripts/windscreen.gd")
var failed:=false
var view:SubViewport
var eye:Camera3D
var checks:=0

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("test")

func probe(ink:Image,p:Vector3,label:String)->void:
	var px:=Vector2i(eye.unproject_position(p))
	checks+=1
	for y in range(maxi(0,px.y-2),mini(ink.get_height(),px.y+3)):
		for x in range(maxi(0,px.x-2),mini(ink.get_width(),px.x+3)):
			if ink.get_pixel(x,y).a>.5:return
	if not failed:push_error("Blade off arc at "+label+" pixel "+str(px))
	failed=true

func test()->void:
	view=SubViewport.new()
	view.size=Vector2i(1024,512)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	eye.set_orthogonal(1.06,.01,5.)
	view.add_child(eye)
	var bank:=Gear.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://scripts/car_glass.gdshader")
	bank.setup(material)
	for i in 15:
		var body:=Node3D.new()
		var glass:=MeshInstance3D.new()
		body.add_child(glass)
		glass.material_override=material
		body.set_meta("cabin_glass",glass)
		body.set_meta("coach_index",i)
		bank.install(body)
		view.add_child(body)
		var w:Gear.Linkage=body.get_meta("linkage")
		var axis:Vector4=Gear.DATA.get_meta("tilt")[i]
		var fit:Vector4=Gear.DATA.get_meta("fit")[i]
		var tangent:=Vector3(0,axis.z,axis.w)
		var origin:=Vector3(0,axis.x,axis.y)
		var arm_count:=3 if i==6 else 2
		var aim:=origin+tangent*.408
		eye.look_at_from_position(aim+Vector3(0,axis.w,-axis.z)*2.,aim,tangent)
		var before:=0
		for phase:float in [.0,.25,.5,.75]:
			w.wheel=phase
			w.rain=.8
			w.apply()
			for n in 3:await RenderingServer.frame_post_draw
			var ink:=view.get_texture().get_image()
			var box:=ink.get_used_rect()
			if phase==.0:before=box.size.y
			if before<5 or (phase==.5 and box.size.y<before*3):
				push_error("Sweep height on %d at %.2f was %s"%[i,phase,box])
				failed=true
			var angle:=lerpf(.071,fit.w,.5-.5*cos(TAU*phase))
			for station in arm_count:
				var mount:=origin+Vector3.RIGHT*(fit.x+station*fit.y)+tangent*.003
				var ray:=(Vector3.RIGHT*cos(angle)+tangent*sin(angle))*fit.z
				for ratio:float in [.16,.32,.56,.78,.95]:
					probe(ink,mount+ray*ratio,"%d motor %d stroke %.2f radius %.2f"%[i,station,phase,ratio])
		body.free()
	view.queue_free()
	await process_frame
	print("Wiper contacts ",checks)
	if not failed and checks==620:print("PASS wipers_render")
	quit(int(failed or checks!=620))
