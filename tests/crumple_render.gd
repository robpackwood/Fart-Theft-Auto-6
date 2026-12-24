extends SceneTree

# Sample the game's displacement function over four horizontal slices.
# The front/rear panels, street LOD and wagon must agree in chassis space.
const Values:=preload("res://scripts/object_values.gd")
const CODE:="""shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

void fragment(){
	float row=UV.y*4.;
	float height=row<1.? .985 : (row<2.? .693 : (row<3.? 1.397 : .22));
	float side=sign(crush_a.z);
	float start=mix(1.039,2.345,fract(row));
	vec3 p=vec3(2.*UV.x-1.,height,side*start*chassis_ratio);
	vec3 v=vec3(p.z/.94,p.y/.94,-p.x/1.065);
	vec3 painted=chassis_point(crush(v,true),true);
	vec3 body=crush(p,false);
	vec3 diff=body-p;
	float error=length(body-painted);
	bool good=error<.0001 && body.y>=.092 && diff.y<.179 && abs(diff.z)<.379;
	if(row>=2. && row<3.)good=good && abs(diff.y)<.015;
	if(row<1. && side>0.)good=good && diff.y<.119;
	ALBEDO=art_color(vec3(good?0.:1.,diff.y+.5,.5-side*diff.z));
}"""

var failed:=false
var panel:=MeshInstance3D.new()

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		panel.free()
		quit(2)
		return
	call_deferred("run")

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)

func read(view:SubViewport,ratio:float,side:float,severity:float,overlap:bool)->float:
	var end:=side*2.22*ratio
	Values.write(panel,"chassis_ratio",ratio)
	Values.write(panel,"crash_flex",side)
	Values.write(panel,"crush_a",Vector4(.345,.69,end,severity))
	Values.write(panel,"crush_b",Vector4(-.367,.58,end,severity) if overlap else Vector4.ZERO)
	Values.write(panel,"crush_c",Vector4(.96,.79,end-.36*side,severity) if overlap else Vector4.ZERO)
	for i in 3:await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	var peak:=.0
	var depth:=.0
	var bad:=0
	var steepest:=.0
	for y in image.get_height():
		var last:=.0
		for x in image.get_width():
			var color:=image.get_pixel(x,y)
			if color.r>.21:bad+=1
			depth=maxf(depth,color.b-.5)
			peak=maxf(peak,color.g-.5)
			if x>0:steepest=maxf(steepest,absf(color.g-last))
			last=color.g
	check(bad==0 and steepest<.028,"Divergent or spiked panels at %s %s %s (%s samples, steepest %.4f)"%[ratio,side,severity,bad,steepest])
	if severity==1.:
		print("DECK ratio ",ratio," side ",side," overlap ",overlap," rise ",snappedf(peak,.001)," recess ",snappedf(depth,.001)," edge ",snappedf(steepest,.001))
		check(peak>.043 and depth>.252,"Full-speed impacts still compress the outer panel")
	return depth

func run()->void:
	var view:=SubViewport.new()
	view.size=Vector2i(256,256)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera:=Camera3D.new()
	camera.set_orthogonal(2.,.1,5.)
	camera.position.z=2.
	view.add_child(camera)
	var shader:=Shader.new()
	shader.code=CODE
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(2.,2.)
	panel.mesh=mesh
	panel.material_override=mat
	view.add_child(panel)
	for ratio:float in [.84,1.,1.24]:
		for side:float in [-1.,1.]:
			var last:=.0
			for severity:float in [.28,.58,1.]:
				var next:=await read(view,ratio,side,severity,false)
				check(next>last+.044,"A harder impact must leave a deeper dent")
				last=next
			var third:=await read(view,ratio,side,1.,true)
			check(third>last-.01 and third<.38,"Three overlapping creases do not stack three full dents")
	view.queue_free()
	await process_frame
	if not failed:print("PASS crumple_render")
	quit(int(failed))
