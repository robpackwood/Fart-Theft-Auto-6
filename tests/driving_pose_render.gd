extends SceneTree

# Read the silhouettes produced by the live material at the wheel
# limits. A palm can meet the rim at rest and separate in a turn.
const Values := preload("res://scripts/object_values.gd")
const Riders := preload("res://scripts/rider_clothes.gd")
const Cabin := preload("res://scripts/vehicle_cabin.gd")
var eye:Camera3D
var view:SubViewport
var driver:MeshInstance3D
var errors:=0

func check(ok:bool,what:String)->void:
	if not ok:
		errors+=1
		push_error("FAIL "+what)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func covered(image:Image,p:Vector3)->bool:
	var px:=Vector2i(eye.unproject_position(p))
	return image.get_pixelv(px).a>.75

func pose(id:int,angle:float)->void:
	Values.write(driver,"controls",Vector2(angle,.005))
	for i in 4:await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	var arm:=Riders.new()
	for side:float in [-1.,1.]:
		var a:=Vector3(side*(.148 if id==2 else .169),-.097,.013)
		var hand:=Riders.HUB+(arm.wrist_point(side)-Riders.HUB).rotated(Riders.TOWARD,angle)
		var grip:=Riders.HUB+(arm._rim(side,Riders.GRIP)-Riders.HUB).rotated(Riders.TOWARD,angle)
		var b:=Riders.joint(a,hand,side)
		var note:="%d %.3f %.0f"%[id,angle,side]
		check(absf(a.distance_to(b)-.282)<.0001 and absf(b.distance_to(hand)-.252)<.0001,
			"Arm segment lengths "+note)
		var misses:=0
		for i in 34:
			var f:=float(i)/33.
			if not covered(image,a.lerp(b,f)):
				misses+=1
				print("upper ",i)
			if not covered(image,b.lerp(hand,f)):
				misses+=1
				print("lower ",i)
			if not covered(image,hand.lerp(grip,f)):
				misses+=1
				print("hand ",i)
		print("Fit ",note," gaps ",misses)
		check(misses==0,"Connected shoulder, elbow, wrist and grip "+note)

func inspect(mesh:ArrayMesh,id:int)->void:
	var data:=mesh.surface_get_arrays(0)
	var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var touch:={}
	var sleeve:=0
	var dial:=0
	for k in p.size():
		if uv[k]==Vector2(Riders.SKIN,1.):touch[p[k]]=true
		if uv[k].x==Riders.LENS:dial+=1
		if uv[k].x in [16.,17.]:sleeve+=1
	for k in p.size():
		if uv[k].x==Riders.PALM:touch.erase(p[k])
	check(touch.is_empty() and uv.count(Vector2(Riders.SKIN,1.))==80,"All eighty wrist vertices meet the two hands")
	check((dial>0)==(id==1) and sleeve>1400,"Fitted sleeves and the right wrist accessories")

func run()->void:
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(432,270)
	view=SubViewport.new()
	view.size=Vector2i(924,736)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	view.add_child(eye)
	eye.set_orthogonal(.595,.01,3.)
	eye.position=Vector3(.0,-.171,-1.6)
	eye.rotation.y=PI
	var dummy:=Cabin.new()
	var parts:={}
	dummy._build(parts)
	dummy.free()
	driver=MeshInstance3D.new()
	view.add_child(driver)
	driver.material_override=parts["daily_jacket"]
	for id in [0,1,2]:
		var mesh:ArrayMesh=parts["traffic"] if id==0 else Riders.new().short_sleeves(id==2)
		inspect(mesh,id)
		driver.mesh=mesh
		Values.override_material(driver,parts["daily_jacket"])
		Values.write(driver,"driver_fit",id)
		Values.write(driver,"garment_tint",Color("172034"))
		for angle:float in [-.47,-.25,.0,.25,.47]:await pose(id,angle)
	view.queue_free()
	await process_frame
	if errors==0:print("PASS driving_pose_render")
	quit(int(errors>0))
