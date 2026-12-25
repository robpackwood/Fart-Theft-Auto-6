extends SceneTree

const Island:=preload("res://scripts/island.gd")
var cam:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var failed:=false

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if ok:print("OK ",msg)
	else:
		push_error(msg)
		failed=true

func photo(title:String)->Image:
	for i in 4:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.get_size()!=Vector2i(432,270):check(false,"Harbor capture size "+str(img.get_size()))
	if "--save" in OS.get_cmdline_user_args():img.save_png("user://harbor-"+title+".png")
	return img

# Count bright foam, yellow paint, warm windows and cabin reflections
# using channel differences so both renderers tolerate different exposure.
func tally(img:Image,r:Rect2i)->Vector3:
	r=r.intersection(Rect2i(Vector2i.ZERO,img.get_size()))
	var count:=Vector3.ZERO
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):
			var c:=img.get_pixel(x,y)
			if minf(c.r,minf(c.g,c.b))>.59:count.x+=1.
			if c.r>.35 and c.g>.21 and c.g>c.b+.14 and c.r>c.b+.21:count.y+=1.
			if c.r>.16 and c.r>c.b+.103 and c.r>c.g+.049:count.z+=1.
	return count

func run()->void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.mode=Window.MODE_WINDOWED
	# Keep the foam and cabin probes on the same grid across displays.
	root.content_scale_size=Vector2i(432,270)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	root.size=root.content_scale_size
	root.msaa_3d=Viewport.MSAA_DISABLED
	var scene:=Node3D.new()
	root.add_child(scene)
	scene.add_child(cam)
	var env:=Environment.new()
	cam.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("43718e")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6eeff")
	env.ambient_light_energy=.7
	scene.add_child(sun)
	sun.rotation_degrees=Vector3(-59.,-30.,0.)
	sun.light_energy=1.2
	var island:=Island.new()
	var sea:=island.ocean
	var fleet:=sea.shipping
	RenderingServer.global_shader_parameter_set("gas_rt",false)
	island.sky(Vector3(.35,.9,.21).normalized(),Color("1774b5"),Color("76b7d5"),1.)
	sea.build(scene,island)
	var t:=5.
	var p:=fleet.position_at(1,0,t)
	var x:=(fleet.position_at(1,0,t+.5)-fleet.position_at(1,0,t-.5)).normalized()
	var z:=x.cross(Vector3.UP)
	cam.position=p-x*16.+Vector3.UP*31.+z*24.
	cam.fov=42.
	cam.look_at(p-x*16.)
	# Hold animation time constant so exposure and ocean drift can't
	# introduce false positives. Disable only the water response.
	Engine.time_scale=0.
	fleet.track(cam.position,-90.,t)
	var wake:=await photo("wash")
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	var flat:=await photo("flat")
	var trail:=Rect2i(45,85,151,100)
	var active:=tally(wake,trail)
	var empty:=tally(flat,trail)
	print("Trail white, yellow, warm ",active," / ",empty)
	check(active.x>empty.x+320.,"Trailing foam is visible behind the ferry")
	cam.position=p+Vector3.UP*2.64+z*33.
	cam.look_at(p+Vector3.UP*1.42)
	fleet.track(cam.position,-90.,t)
	var day:=await photo("side")
	var above:=Rect2i(45,56,340,91)
	var hull:=tally(day,above)
	print("Hull ",hull)
	check(hull.y>350.,"The ferry shows its yellow hull above water")
	sun.light_energy=.11
	env.ambient_light_energy=.18
	island.sky(Vector3(.0,-1.,0.),Color("0a1124"),Color("192947"),0.)
	var night:=await photo("night")
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	var off:=await photo("off")
	var at:=Rect2i(47,168,336,70)
	var on:=tally(night,at)
	var dark:=tally(off,at)
	var cabin:=tally(night,above)
	print("Warm cabin ",cabin," water ",on," without mirror ",dark)
	check(cabin.z>420.,"Cabin windows emit warm light at night")
	check(on.z>dark.z+82.,"A separate amber reflection falls on the water")
	Engine.time_scale=1.
	scene.free()
	if not failed:print("PASS harbor_render")
	quit(1 if failed else 0)
