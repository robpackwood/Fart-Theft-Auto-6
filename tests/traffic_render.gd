extends SceneTree

# Probe the shipping vehicle shader at known world positions. Reflections
# must still work for objects behind an observer or outside the screen.
class Street extends Node3D:
	var city:={"island":{"traced":true}}
	var vehicle_obstacles:Array[Node3D]=[]

const VIEW:=Vector2i(384,160)
var failed:=false
var traffic:=preload("res://scripts/reflected_traffic.gd").new()
var street:=Street.new()

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func capture()->Image:
	traffic.refresh(street)
	for i in 3:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func car(ink:Color)->Node3D:
	var node:=Node3D.new()
	street.add_child(node)
	street.vehicle_obstacles.append(node)
	node.set_meta("body_color",ink)
	node.set_meta("coach_index",0)
	var horizon:=MeshInstance3D.new()
	horizon.name="Horizon"
	var box:=BoxMesh.new()
	box.size=Vector3(2.54,3.94,5.48)
	horizon.mesh=box
	horizon.hide()
	node.add_child(horizon)
	return node

func count(im:Image)->Vector3i:
	var total:=Vector3i.ZERO
	for y in VIEW.y:
		for x in VIEW.x:
			var c:=im.get_pixel(x,y)
			if c.r+c.g+c.b>.015:total.x+=1
			if c.r-c.b>.12:total.y+=1
			if c.b-c.r>.12:total.z+=1
	return total

func brighter(a:Image,b:Image)->int:
	var n:=0
	for y in VIEW.y:
		for x in VIEW.x:
			if a.get_pixel(x,y).r>b.get_pixel(x,y).r+.11:n+=1
	return n

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.add_child(street)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.
	camera.position.z=3.
	street.add_child(camera)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,.8,.45,1.))
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;
#include "res://scripts/traffic_reflection.gdshaderinc"
uniform float depth=6.;
uniform float spread=.014;
void fragment(){
	vec3 p=vec3((UV.x-.5)*6.,(1.-UV.y)*2.2-.07,depth);
	ALBEDO=reflected_vehicles(vec3(0.),vec3(.0,.0,-1.),p,spread);
}"""
	var paint:=ShaderMaterial.new()
	paint.shader=shader
	traffic.bind(paint)
	var mirror:=MeshInstance3D.new()
	var rectangle:=QuadMesh.new()
	rectangle.size=Vector2(2.*VIEW.x/VIEW.y,2.)
	mirror.mesh=rectangle
	mirror.material_override=paint
	street.add_child(mirror)
	var target:=car(Color.RED)
	target.rotation.y=PI*.5
	var silhouettes:Dictionary={}
	for i in 15:
		target.set_meta("coach_index",i)
		var image:=await capture()
		var pixels:=count(image)
		check(pixels.x>8300 and pixels.x<42000 and pixels.y>3000,"Drivable profile %d %s"%[i,pixels])
		silhouettes[hash(image.get_data())]=true
	check(silhouettes.size()==15,"Each vehicle design has a distinct surface")
	var wide:=count(await capture())
	target.set_meta("coach_index",7)
	target.rotation.y=PI
	paint.set_shader_parameter("spread",.008)
	var suv:=await capture()
	var holes:=0
	for y in range(46,101):
		for x in range(161,223):
			if suv.get_pixel(x,y).get_luminance()<.001:holes+=1
	print("Hood and windshield gaps ",holes)
	check(holes==0,"Wing glass sees an unbroken hood and windshield")
	paint.set_shader_parameter("spread",.014)
	target.set_meta("coach_index",11)
	target.rotation.y=0.
	var still:=await capture()
	check(count(still).x<wide.x*.8,"Surface turns with the vehicle")
	target.set_meta("braking_lens",true)
	var stop:=await capture()
	target.set_meta("lamp_power",Vector4(1.,1.,0.,1.))
	var damaged:=await capture()
	var lights:=brighter(stop,still)
	var broken:=brighter(stop,damaged)
	print("Profiles ",silhouettes.size()," brake pixels ",lights," broken ",broken)
	check(lights>32 and broken>lights*.26 and broken<lights*.76,"Each brake circuit changes its reflection")
	target.remove_meta("lamp_power")
	target.set_meta("braking_lens",false)
	target.position.z=-4.
	var passing:=car(Color.BLUE)
	passing.position.z=2.
	var near:=count(await capture())
	check(near.z>1100 and near.y<near.z*.24,"Nearest vehicle occludes the other paint %s"%near)
	passing.hide()
	var far:=count(await capture())
	check(far.z==0 and far.y>1100,"The occluded vehicle returns after pooling %s"%far)
	paint.set_shader_parameter("depth",-4.)
	check(count(await capture()).x==0,"The host does not reflect itself")
	paint.set_shader_parameter("depth",6.)
	street.city.island.traced=false
	check(count(await capture()).x==0 and traffic.active==0,"RT off clears all slots")
	street.queue_free()
	await process_frame
	if not failed:print("PASS traffic_render")
	quit(int(failed))
