extends SceneTree

# Look straight down the axle and measure the tread silhouette to within
# one millimetre. Test wheel-space rubber and the wagon's perpendicular
# axis, and the mixed rim/rubber material slots on a rusty car.
const Values:=preload("res://scripts/object_values.gd")
const Art:=preload("res://scripts/actor_art.gd")
class Road extends Node3D:
	signal rain_changed
	var wet:=false

var failed:=false
var eye:Camera3D
var view:SubViewport
var road:=Road.new()
var art:Art
const HEIGHT:=.18

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+what)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		road.free()
		quit(2)
		return
	call_deferred("run")

func wheel(id:int)->MeshInstance3D:
	if id==10:
		var tire:=MeshInstance3D.new()
		tire.mesh=art.wagon_body.rubber
		tire.material_override=art.tire_material()
		tire.rotation.z=PI*.5
		tire.position.y=.37
		return tire
	var car:=Node3D.new()
	car.set_meta("series",id)
	art._wheels(car,id)
	var pivot:Node3D=car.get_meta("axles")[0]
	var tire:=pivot.get_child(0) as MeshInstance3D
	pivot.remove_child(tire)
	tire.position.y=pivot.position.y
	car.free()
	return tire

func span(tire:MeshInstance3D,load_amount:float,id:int)->float:
	Values.write(tire,"contact_load",Vector2(load_amount,.0))
	for i in 4:await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	var pixel:=HEIGHT/image.get_height()
	var expected:=eye.unproject_position(Vector3(.0,-.010,.0)).y
	var bottom:=image.get_used_rect().end.y
	var delta:=(float(bottom)-expected)*pixel
	check(bottom>0 and (absf(delta)<.0016 or load_amount< -1.),"Floor level on %d was %.5f"%[id,delta])
	var row:=floori(expected-.0016/pixel)
	var width:=0
	for x in image.get_width():
		if image.get_pixel(x,row).a>.65:width+=1
	return width*pixel

func run()->void:
	view=SubViewport.new()
	view.size=Vector2i(1140,512)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	eye.set_orthogonal(HEIGHT,.01,2.)
	eye.position=Vector3(.94,.057,.0)
	eye.rotation.y=PI/2.
	view.add_child(eye)
	art=Art.new(road)
	for id in [0,3,6,7,10]:
		var tire:=wheel(id)
		view.add_child(tire)
		var rest:=tire.transform
		for angle:float in [.0,.521,2.81]:
			tire.transform=rest
			tire.rotate_object_local(tire.get_meta("roll_axis",Vector3.UP),angle)
			var air:=await span(tire,-2.,id)
			var light:=await span(tire,-1.,id)
			var normal:=await span(tire,.0,id)
			var heavy:=await span(tire,1.,id)
			var sample:="%d @ %.3f %.3f %.3f %.3f %.3f"%[id,angle,air,light,normal,heavy]
			print("Contact ",sample)
			check(air<light and light+.014<normal and normal+.009<heavy and heavy<.265,
				"Monotonic tire footprint "+sample)
			if id==3:
				check(is_equal_approx(Values.read(tire,"steel_age"),.94),"Rim retains steel_age")
		tire.free()
	road.free()
	view.queue_free()
	await process_frame
	if not failed:print("PASS tire_render")
	quit(int(failed))
