extends SceneTree

const Effects:=preload("res://scripts/vehicle_effects.gd")
var failed:=false
var view:SubViewport
var fx:Effects
var eye:Camera3D

func check(ok:bool,msg:String)->void:
	if not ok:
		push_error("FAIL "+msg)
		failed=true

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("test")

func readback()->Image:
	for i in 4:await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

# Probe the asphalt at the lane centre between the two ruts. Locate
# a pool and a dry spot independently of the tyre shader before testing.
func find_water()->Vector2:
	var patch:=MeshInstance3D.new()
	patch.mesh=QuadMesh.new()
	patch.mesh.size=Vector2(3.,3.)
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded;
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/rain_contact.gdshaderinc"
uniform float wetness=.0;
void fragment(){
	vec2 p=vec2(2.06,5.+floor(UV.x*64.)*.194);
	float amount=basin_water(p,ground_drift(p),.0,.0,.0,.096,wetness);
	ALBEDO=vec3(amount);
}"""
	mat.set_shader_parameter("wetness",1.)
	patch.material_override=mat
	view.add_child(patch)
	eye.set_orthogonal(1.5,.01,12.)
	eye.position=Vector3(0,0,3)
	var chart:=await readback()
	var low:=.999
	var high:=.001
	var at:=Vector2.ZERO
	for i in 64:
		var shade:=chart.get_pixel(i*8+4,128).r
		if shade<low:
			low=shade
			at.x=5.+i*.194
		if shade>high:
			high=shade
			at.y=5.+i*.194
	check(high-low>.79,"No range in the road water buffer")
	patch.free()
	print("PONDS ",at," readings ",low," ",high)
	return at

func sample(z:float,side:float,seconds:float,amount:=1.,film:=1.,brake:=false)->Vector4:
	var at:=Vector3(2.06,0.,z)
	eye.position=at+Vector3(0,.52,4.)
	fx.droplets.clear()
	fx._spray(at,Vector3.BACK,side,amount,film,false,seconds,brake)
	var image:=await readback()
	var mass:=.0
	var centre:=.0
	var red:=.0
	var top:=image.get_height()
	for y in image.get_height():
		for x in image.get_width():
			var c:=image.get_pixel(x,y)
			if c.a<.004:continue
			mass+=c.a
			centre+=(x-256.)*c.a
			red+=(c.r-c.g)*c.a
			if c.a>.08:top=mini(top,y)
	return Vector4(mass,centre/maxf(1.,mass),top,red/maxf(1.,mass))

func test()->void:
	view=SubViewport.new()
	view.size=Vector2i(512,256)
	view.own_world_3d=true
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	eye=Camera3D.new()
	view.add_child(eye)
	var points:=await find_water()
	fx=Effects.new()
	view.add_child(fx)
	RenderingServer.global_shader_parameter_set("gas_sun",Vector4(.1,.1,.1,.0))
	var wet:=await sample(points.y,1.,.104)
	var dry:=await sample(points.x,1.,.104)
	var left:=await sample(points.y,-1.,.104)
	var slow:=await sample(points.y,1.,.104,.19)
	var light:=await sample(points.y,1.,.104,1.,.39)
	var braking:=await sample(points.y,1.,.104,1.,1.,true)
	var evaporated:=await sample(points.y,1.,.104,1.,.0)
	var late:=await sample(points.y,1.,.636)
	print("FAN wet ",wet," dry ",dry," left ",left," slow ",slow," light ",light," brake ",braking," end ",late)
	check(wet.x>32. and wet.x>dry.x*2. and wet.x>light.x*1.36,"Pool should lift more water")
	check(wet.x>slow.x*1.411 and wet.z<slow.z,"Speed changes height and volume")
	check(wet.y>11. and left.y< -11. and absf(wet.x-left.x)<wet.x*.12,"Outward contact on either side")
	check(braking.w>wet.w+.012,"Brake tint in nearby spray")
	check(evaporated.x<.1 and late.x<wet.x*.035,"No lingering or dry contact")
	view.queue_free()
	await process_frame
	if not failed:print("PASS sidespray_render")
	quit(int(failed))
