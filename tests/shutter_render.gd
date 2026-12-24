extends SceneTree

# Compare a single shaded exposure with the mean of 21 actual wheel
# rotations over the same interval. Measure only the spoke annulus.
const CameraRoll:=preload("res://scripts/spoke_shutter.gd")
const Axle:=preload("res://scripts/vehicle_suspension.gd")
const Art:=preload("res://scripts/actor_art.gd")
class Road extends Node3D:
	signal rain_changed
	var wet:=false

var view:SubViewport
var eye:Camera3D
var roll:=CameraRoll.new()
var failed:=false

func check(valid:bool,label:String)->void:
	if not valid:
		push_error("FAIL "+label)
		failed=true

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func readback()->Image:
	for i in 3:await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func projection(art:Art,id:int,side:float,angle:float)->void:
	var car:=Node3D.new()
	car.set_meta("series",0 if id>9 else id)
	car.set_meta("coach_index",id)
	var shadow:=Node3D.new()
	car.add_child(shadow)
	car.set_meta("actor_shadow",shadow)
	art._wheels(car,0 if id>9 else id)
	view.add_child(car)
	var rig:=Axle.new()
	rig.mount(car)
	var k:=-1
	for i in 4:
		k=i if signf(rig.centers[i].x)==side and rig.centers[i].z<.0 else k
		rig.wheels[i].hide()
	rig.wheels[k].show()
	var wheel:=rig.tires[k]
	var target:=rig.centers[k]+Vector3.RIGHT*side*.114*wheel.scale.x
	var centre:=target+Vector3(side*cos(angle),.02,sin(angle))*1.95
	eye.look_at_from_position(centre,target,Vector3.UP)
	var rest:=wheel.transform
	var angular:=71.
	var pixels:=PackedVector2Array()
	for radial in 44:
		var r:=.084+.098*radial/43.
		for slice in 147:
			var azimuth:=TAU*slice/147.
			pixels.append(eye.unproject_position(target+Vector3(0.,cos(azimuth),sin(azimuth))*wheel.scale.y*r))
	roll.count=0
	roll.record(eye.position,car,rig)
	check(roll.count==0,"Stationary wheel must bypass the shutter")
	roll.batch.visible_instance_count=0
	var linear:=PackedFloat32Array()
	var mean:=PackedFloat32Array()
	var sharp:=PackedFloat32Array()
	linear.resize(pixels.size())
	mean.resize(pixels.size())
	sharp.resize(pixels.size())
	for step in range(-10,11):
		wheel.transform=rest
		wheel.rotate_object_local(Vector3.RIGHT,angular*CameraRoll.EXPOSURE*step/20.)
		var image:=await readback()
		for j in pixels.size():
			var luma:=image.get_pixelv(Vector2i(pixels[j])).get_luminance()
			mean[j]+=luma/21.
			linear[j]+=image.get_pixelv(Vector2i(pixels[j])).srgb_to_linear().get_luminance()/21.
			if step==0:sharp[j]=luma
	wheel.transform=rest
	rig.angular_rate[k]=angular
	roll.record(eye.position,car,rig)
	check(roll.count==1,"Only the moving face is exposed")
	roll.batch.visible_instance_count=roll.count
	var rendered:=await readback()
	var linear_before:=.0
	var linear_after:=.0
	var before:=.0
	var after:=.0
	for j in pixels.size():
		var calibrated:=Color(linear[j],linear[j],linear[j]).linear_to_srgb().r
		linear_before+=absf(sharp[j]-calibrated)
		linear_after+=absf(rendered.get_pixelv(Vector2i(pixels[j])).get_luminance()-calibrated)
		before+=absf(sharp[j]-mean[j])
		after+=absf(rendered.get_pixelv(Vector2i(pixels[j])).get_luminance()-mean[j])
	print("LINEAR ",linear_before," / ",linear_after," ",linear_after/maxf(.0001,linear_before))
	print("SHUTTER ",id," side ",side," angle ",angle," error ",before," / ",after," fraction ",after/maxf(.0001,before))
	check(before>11. and after<before*.79 and linear_after<linear_before*.9,"Angular integration on wheel %d at %.2f"%[id,angle])
	roll.batch.visible_instance_count=0
	car.free()

func run()->void:
	view=SubViewport.new()
	view.size=Vector2i(400,400)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	view.add_child(eye)
	eye.fov=17.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(.014,.017,.021)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=1.76
	eye.environment=env
	var road:=Road.new()
	view.add_child(road)
	roll.mount(road)
	var art:=Art.new(road)
	await projection(art,11,-1.,.0)
	await projection(art,1,1.,.57)
	await projection(art,12,-1.,-.628)
	await projection(art,3,1.,-.414)
	await projection(art,13,1.,.302)
	await projection(art,14,-1.,.408)
	await projection(art,7,-1.,-.221)
	view.queue_free()
	await process_frame
	if not failed:print("PASS shutter_render")
	quit(int(failed))
