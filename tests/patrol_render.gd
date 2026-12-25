extends SceneTree

const ObjectValues := preload("res://scripts/object_values.gd")

const Flash:=preload("res://scripts/patrol_effects.gd")

class Rain extends Node3D:
	signal rain_changed
	var wet:=false

var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		failures+=1
		push_error(what)

func shot(title:String)->Image:
	for i in 3:await RenderingServer.frame_post_draw
	var photo:=root.get_texture().get_image()
	check(photo.get_size()==Vector2i(432,270), "Fixed patrol readback size")
	if "--save" in OS.get_cmdline_user_args():photo.save_png("user://patrol-"+title+".png")
	return photo

# Count only the active channel above the dry reference. Ambient light
# and the lit bar stay the same when weather changes.
func response(after:Image,before:Image,area:Rect2i)->Vector3:
	area=area.intersection(Rect2i(Vector2i.ZERO,after.get_size()))
	var delta:=Vector3.ZERO
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c:=after.get_pixel(x,y)-before.get_pixel(x,y)
			delta+=Vector3(maxf(0.,c.r),maxf(0.,c.g),maxf(0.,c.b))
	return delta

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(432,270)
	root.content_scale_size=root.size
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.msaa_3d=Viewport.MSAA_DISABLED
	var scene:=Rain.new()
	root.add_child(scene)
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.fov=32.
	camera.position=Vector3(0.,1.35,5.8)
	camera.look_at(Vector3(0.,.41,0.))
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("0c1222")
	scene.add_child(world)
	var bar:=Flash.new()
	scene.add_child(bar)
	bar.setup_car(1.437,0,scene)
	check(bar.lenses.mesh.get_surface_count()==1,"Lights and grille use one opaque draw")
	var off:=await shot("parked")
	bar.update(true,.045,true)
	var red:=await shot("red")
	scene.wet=true
	scene.rain_changed.emit()
	var left:=await shot("rain")
	bar.update(true,.392,true)
	var right:=await shot("blue-rain")
	scene.wet=false
	scene.rain_changed.emit()
	var blue:=await shot("blue")
	bar.update(false,.392,false)
	var reset:=await shot("reset")
	var sky:=Rect2i(102,0,228,98)
	var road:=Rect2i(72,151,288,off.get_height()-151)
	var lamp_r:=response(red,off,sky)
	var lamp_b:=response(blue,off,sky)
	var wet_r:=response(left,red,road)
	var wet_b:=response(right,blue,road)
	print("Lens red, blue ",[lamp_r,lamp_b]," wet ",[wet_r,wet_b])
	check(lamp_r.x>80. and lamp_r.x>1.1*lamp_r.z and lamp_b.z>80. and lamp_b.z>1.1*lamp_b.x,"Each side of the bar fires separately")
	check(wet_r.x>20. and wet_r.x>wet_r.z*1.5 and wet_b.z>20. and wet_b.z>wet_b.x*1.5,"Road picks up the active color in rain")
	check(response(red,off,road).length()<.1 and response(blue,off,road).length()<.1,"No projected streaks in dry weather")
	check(response(reset,off,sky).length()<.1 and not bar.reflection.visible and not bar.glare.visible,"Parking cancels both light effects")
	bar.hide()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.35
	camera.position=Vector3(4.,.57,0.)
	camera.look_at(Vector3(0.,.57,0.))
	var doors:=MeshInstance3D.new()
	var body:=preload("res://scripts/coachwork.gd").new().make(0,1.,true)
	var skin:=ArrayMesh.new()
	skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,body.surface_get_arrays(0))
	doors.mesh=skin
	doors.rotation.y=-PI*.5
	doors.scale=Vector3(.94,.94,1.065)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scripts/vehicle_paint.gdshader")
	paint.set_shader_parameter("paint_color",Color("edf0f4"))
	paint.set_shader_parameter("department",preload("res://assets/department.res"))
	paint.set_shader_parameter("finish_map",preload("res://scripts/material_grain.gd").grain())
	paint.set_shader_parameter("road_grit",preload("res://assets/materials/asphalt_03_diff.jpg"))
	doors.material_override=paint
	ObjectValues.write(doors, "sedan_livery",3)
	scene.add_child(doors)
	var marked:=await shot("unit")
	var blank:=Image.create(16,16,false,Image.FORMAT_L8)
	blank.fill(Color.BLACK)
	paint.set_shader_parameter("department",ImageTexture.create_from_image(blank))
	var clean:=await shot("blank")
	var shield:=response(marked,clean,Rect2i(82,90,83,70))
	var word:=response(marked,clean,Rect2i(210,90,150,70))
	print("Door crest and lettering ",[shield,word])
	check(shield.x>22. and shield.x>shield.z*1.15 and word.z>210.,"Gold shield and lettering are painted on the doors")
	# Hold illumination, reflection colours and the clock flag constant.
	# On the personal car the pearl layer should follow the solar fade.
	var touring_body:=ArrayMesh.new()
	var touring:ArrayMesh=preload("res://assets/detail/bean01.res").get_meta("coach")
	touring_body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,touring.surface_get_arrays(0))
	doors.mesh=touring_body
	ObjectValues.write(doors,"sedan_livery",0)
	paint.set_shader_parameter("touring",true)
	paint.set_shader_parameter("paint_color", Color("0f8dff"))
	paint.set_shader_parameter("tread_throw",preload("res://assets/detail/tread_throw.res"))
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		paint.set_shader_parameter("clear_finish",load("res://assets/detail/lacquer.res"))
		paint.set_shader_parameter("wheel_spray",load("res://assets/detail/silt.res"))
		paint.set_shader_parameter("beaded_coat",load("res://assets/detail/beads.res"))
	var last:=Image.new()
	var gains:=[]
	var region:=Rect2i(88,88,251,87)
	for level in [.0,.25,.5,.75,1.]:
		RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.0,1.,.0,level))
		var sample:=await shot("pearl-%d"%int(level*100))
		if not last.is_empty():
			var gain:=response(sample,last,region)
			gains.append(gain)
			check(gain.z>16. and gain.z>gain.x,"Blue coat follows the sun at "+str(level))
		last=sample
	print("Touring pearl ",gains)
	if failures==0:print("PASS patrol_render")
	quit(failures)
