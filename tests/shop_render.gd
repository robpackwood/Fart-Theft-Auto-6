extends SceneTree

# Project the shipping world-space rays onto four facades. Compare their
# actual pixels to the corresponding panels of the orthographic exposures.
const Shops:=preload("res://scripts/reflected_shops.gd")
const VIEW:=Vector2i(384,192)
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func capture()->Image:
	for i in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func compare(im:Image,layer:int,side:int)->float:
	var frame:=Shops.FACES.get_layer_data(layer)
	if frame.is_compressed():check(frame.decompress()==OK,"Read compressed elevations")
	var size:=384 if side==0 else 128
	var offset:=Vector2i.ZERO if side==0 else Vector2i((side-1)*128,384)
	var error:=.0
	var count:=0
	for y in range(6,VIEW.y-6,3):
		for x in range(5,VIEW.x-5,3):
			var uv:=Vector2((x+.5)/384.,.5+(y+.5)/384.)
			var data:=frame.get_pixelv(offset+Vector2i(uv*size))
			var pixel:=im.get_pixel(x,y)
			error+=absf(pixel.r-data.r)+absf(pixel.g-data.g)+absf(pixel.b-data.b)
			count+=3
	return error/count

func energy(im:Image)->float:
	var sum:=.0
	for y in im.get_height():
		for x in im.get_width():
			sum+=im.get_pixel(x,y).get_luminance()
	return sum/(im.get_width()*im.get_height())

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var eye:=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=2.
	eye.position.z=3.
	root.add_child(eye)
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://scripts/vehicle_reflection.gdshaderinc"
uniform vec3 face=vec3(0.,0.,1.);
void fragment(){
	vec3 right=cross(vec3(.0,1.,.0),face);
	vec3 origin=vec3(11.5,4.8*(1.-UV.y),11.5)+face*8.+(UV.x-.5)*9.6*right;
	ALBEDO=avenue(-face,origin,.006);
}"""
	var material:=ShaderMaterial.new()
	material.shader=shader
	Shops.bind(material)
	preload("res://scripts/block_light.gd").apply(material)
	var panel:=MeshInstance3D.new()
	var rect:=QuadMesh.new()
	rect.size=Vector2(4.,2.)
	panel.mesh=rect
	panel.material_override=material
	root.add_child(panel)
	var image:=Image.create(96,480,false,Image.FORMAT_RGBAF)
	image.set_pixel(48,48,Color(6.7,6.7,16.3,16.3))
	image.set_pixel(48,144,Color(8.,.5,.1,.3))
	var grid:=ImageTexture.create_from_image(image)
	RenderingServer.global_shader_parameter_set("gas_grid",grid)
	RenderingServer.global_shader_parameter_set("gas_rt",true)
	var errors:=[]
	for address in [0,1,3,41]:
		image.set_pixel(48,432,Color(.0,.0,.0,-1.-address))
		grid.update(image)
		for side in (4 if address==1 else 1):
			material.set_shader_parameter("face",Vector3.BACK.rotated(Vector3.UP,side*PI*.5))
			for hour in 2:
				RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,.8,.45,1.-hour))
				var exposed:=await capture()
				var error:=compare(exposed,2*address+hour,side)
				errors.append(snappedf(error,.0001))
				check(error<(.062 if side>0 else .04),"Reflect address %d side %d exposure %d error %.4f"%[address,side,hour,error])
	var lit:=energy(await capture())
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,.0,.0,.0))
	var dark:=energy(await capture())
	print("Projection errors ",errors," light ",lit," dark ",dark)
	check(lit>.095 and dark<lit*.64,"Shop signs switch off with the power")
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(.0,1.,1.,1.))
	if not failed:print("PASS shop_render")
	quit(int(failed))
