extends SceneTree

# Trace through the same elevated, recessed building on both renderers.
# The left and right margins above the terrace must reflect sky. Interior
# samples must track the switches on the directly visible wall.
const VIEW:=Vector2i(416,448)
const GRID:=96
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->void:
	if not ok:
		failed=true
		push_error("FAIL "+label)

func capture()->Image:
	for i in 4:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	root.size=VIEW
	root.content_scale_size=VIEW
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.
	camera.position.z=3.
	root.add_child(camera)
	var grid:=Image.create(GRID,5*GRID,false,Image.FORMAT_RGBAF)
	grid.fill(Color(0.,0.,0.,0.))
	var k:=Vector2i(48,48)
	grid.set_pixelv(k,Color(5.,5.,18.,18.))
	grid.set_pixelv(k+Vector2i(0,GRID),Color(45.12,.31,.45,.53))
	grid.set_pixelv(k+Vector2i(0,3*GRID),Color(8.,8.,16.,14.))
	grid.set_pixelv(k+Vector2i(0,4*GRID),Color(2.,12.32,3.,14.))
	var atlas:=ImageTexture.create_from_image(grid)
	RenderingServer.global_shader_parameter_set("gas_grid",atlas)
	RenderingServer.global_shader_parameter_set("gas_rt",true)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.2,.8,.45,.0))
	RenderingServer.global_shader_parameter_set("gas_sky",Vector3(.03,.04,.06))
	RenderingServer.global_shader_parameter_set("gas_horizon",Vector3(.025,.032,.05))
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
uniform int pass_id=0;
void fragment(){
	vec2 uv=vec2(UV.x,1.-UV.y);
	vec3 p=vec3(5.+uv.x*13.,2.+uv.y*43.12,31.);
	vec3 dir=vec3(0.,0.,-1.);
	vec3 result;
	if(pass_id==1){
		float row=floor(uv.y*14.);
		bool upper=row>=4.;
		float width=upper?8.:13.;
		float left=upper?8.:5.;
		vec2 at=upper?vec2(12.,11.):vec2(11.5);
		float bays=round(width/office_module(at));
		vec2 grid=vec2((p.x-left)/width*bays,uv.y*14.);
		float level=office_key(at,row,1.);
		vec3 span=office_span(grid,bays,level,at,row,vec2(0.,1.));
		vec4 lamps=office_lamp(span,level,office_key(at,0.,0.),.5);
		result=vec3(step(.17,lamps.a),step(.25,abs(fract(grid.x)-.5)),lamps.b);
	}else{
		result=query_city(p,dir,.062,pass_id==2);
	}
	ALBEDO=result;
}"""
	var finish:=ShaderMaterial.new()
	finish.shader=shader
	var wall:=MeshInstance3D.new()
	var rectangle:=QuadMesh.new()
	rectangle.size=Vector2(2.*VIEW.x/VIEW.y,2.)
	wall.mesh=rectangle
	wall.material_override=finish
	root.add_child(wall)
	var lit:=await capture()
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,.0,.0,.0))
	var blackout:=await capture()
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(1.,1.,1.,1.))
	var restored:=await capture()
	finish.set_shader_parameter("pass_id",1)
	var switches:=await capture()
	finish.set_shader_parameter("pass_id",2)
	var silhouette:=await capture()
	var dark_errors:=0
	var lit_errors:=0
	var bright:=0
	var dim:=0
	var footprint:=0
	for floor_id in 14:
		var y:=VIEW.y-1-floor_id*32-19
		for x in range(0,VIEW.x,3):
			var enclosed:=floor_id<4 or (x>=96 and x<352)
			if (silhouette.get_pixel(x,y).r>.5)!=enclosed:footprint+=1
			if not enclosed:continue
			var pane:=switches.get_pixel(x,y)
			if pane.g>.5:continue
			var off:=blackout.get_pixel(x,y).get_luminance()
			var diff:=lit.get_pixel(x,y).get_luminance()-off
			var resumed:=restored.get_pixel(x,y).get_luminance()-off
			if pane.r>.5:
				bright+=1
				if minf(diff,resumed)<.13:lit_errors+=1
			else:
				dim+=1
				if maxf(diff,resumed)>.115:dark_errors+=1
	var errors:=lit_errors+dark_errors
	print("Windows lit ",bright," dark ",dim," dimmer ",lit_errors," brighter ",dark_errors," silhouette ",footprint)
	check(footprint==0,"A terrace reflects open sky outside the upper footprint")
	check(bright>65 and dim>85 and errors*50<bright+dim,"Lamp switches and blackout reach the correct reflected rooms")
	RenderingServer.global_shader_parameter_set("gas_city_power",Vector4(0.,1.,1.,1.))
	if not failed:print("PASS reflected_floors")
	quit(int(failed))
