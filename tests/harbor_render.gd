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

func change(a:Image,b:Image)->float:
	var error:=.0
	for y in range(10,260,2):
		for x in range(10,422,2):
			error+=absf(a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance())
	return error/(206.*125.)

func wind_sea(sea:RefCounted)->void:
	var waves:Texture2DArray=sea.material.get_shader_parameter("wind_sea")
	check(waves and waves.get_layers()==128 and waves.get_width()==144 and waves.get_height()==144,"Blender wind sea has 128 frames")
	var blank:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	blank.fill(Color(.5,.5,.5,.5))
	blank.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in 128:layers.append(blank)
	var still:=Texture2DArray.new()
	check(still.create_from_images(layers)==OK,"Neutral water control")
	var shore:=Island.shore(.97,-24.)
	cam.position=Vector3(shore.x,6.74,shore.y)
	cam.look_at(cam.position+Vector3(3.,-6.,4.))
	cam.fov=55.
	var frames:Array[Image]=[]
	for index in 7:
		RenderingServer.global_shader_parameter_set("gas_tide_time",8.+(index-3)/48.)
		frames.append(await photo("chop%d"%index))
	var steps:=PackedFloat32Array()
	for i in 6:steps.append(change(frames[i],frames[i+1]))
	var repeat:=change(frames[6],await photo("frozen"))
	sea.material.set_shader_parameter("wind_sea",still)
	var response:=change(frames[6],await photo("neutral"))
	sea.material.set_shader_parameter("wind_sea",waves)
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	print("Wind sea frame delta ",steps," frozen ",repeat," response ",response)
	check(response>.008 and repeat<.001,"Short waves move reflected light and hold on the swim clock")
	check(steps[0]>.0005 and steps[2]<steps[0]*2.1 and steps[3]<steps[5]*2.1,"No luminance jump through the short wave loop")

func breakers(sea:RefCounted)->void:
	var swash:Texture2DArray=sea.material.get_shader_parameter("swash")
	check(swash and swash.get_layers()==96 and swash.get_width()==256 and swash.get_height()==96,"Three successive rollers in the surf field")
	var blank:=Image.create(4,4,false,Image.FORMAT_RGBA8)
	blank.fill(Color(0.,0.,0.,0.))
	blank.generate_mipmaps()
	var layers:Array[Image]=[]
	for i in 96:layers.append(blank)
	var still:=Texture2DArray.new()
	check(still.create_from_images(layers)==OK,"Empty surf control")
	var shore:=Island.shore(.97,-12.)
	var tangent:=(Island.shore(.971)-Island.shore(.969)).normalized()
	cam.position=Vector3(shore.x,19.,shore.y)
	cam.look_at(cam.position+Vector3.DOWN,Vector3(tangent.y,0.,-tangent.x))
	cam.fov=50.
	var t:=TAU*3./2.74
	var frames:Array[Image]=[]
	for index in 5:
		RenderingServer.global_shader_parameter_set("gas_tide_time",t+(index-2)/48.)
		frames.append(await photo("surf%d"%index))
	var steps:=PackedFloat32Array()
	for i in 4:steps.append(change(frames[i],frames[i+1]))
	var freeze:=change(frames[4],await photo("held"))
	sea.material.set_shader_parameter("swash",still)
	var off:=await photo("clear")
	sea.material.set_shader_parameter("swash",swash)
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	var columns:=PackedInt32Array()
	for x in range(6,426):
		var covered:=0
		for y in range(5,265):
			if frames[4].get_pixel(x,y).r-off.get_pixel(x,y).r>.26:covered+=1
		columns.push_back(covered)
	columns.sort()
	print("Surf 10/50/90% ",columns[42]," ",columns[210]," ",columns[378]," motion ",steps," held ",freeze)
	check(columns[378]>columns[42]+12 and columns[210]>3,"Breaking crests spill in patches")
	check(freeze<.001 and steps[1]>.001 and steps[2]<2.*steps[0],"Surf runs continuously over the loop and freezes with the tide")

func rain(sea:RefCounted)->void:
	var shore:=Island.shore(.97,-16.)
	cam.position=Vector3(shore.x,2.6,shore.y)
	cam.look_at(cam.position+Vector3.DOWN,Vector3.FORWARD)
	cam.fov=55.
	RenderingServer.global_shader_parameter_set("gas_tide_time",3.75)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4(.8,.95,.0,.0))
	var control:=await photo("surface")
	sea.weather(true)
	var active:=await photo("rain")
	var freeze:=change(active,await photo("stopped"))
	var delta:=change(active,control)
	RenderingServer.global_shader_parameter_set("gas_tide_time",4.25)
	var later:=await photo("later")
	sea.weather(false)
	var off:=await photo("later_off")
	var a:=0
	var b:=0
	var both:=0
	for y in range(8,262):
		for x in range(8,424):
			var initial:=absf(active.get_pixel(x,y).r-control.get_pixel(x,y).r)>.035
			var final:=absf(later.get_pixel(x,y).r-off.get_pixel(x,y).r)>.035
			if initial:a+=1
			if final:b+=1
			if initial and final:both+=1
	print("Rain on sea ",delta," held ",freeze," pixels ",a," then ",b," common ",both)
	check(freeze<.0001 and delta>.0001,"Rain on swells follows the pause clock")
	check(mini(a,b)>50 and both*2<mini(a,b),"Rain rings break up in new places")
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	RenderingServer.global_shader_parameter_set("gas_front",Vector4.ZERO)

func waterline(sea:RefCounted,island:RefCounted)->void:
	# Compare the displaced ocean vertices with the CPU solution in
	# metres. The shader executes the same wave functions as open_ocean.
	var water:=preload("res://scripts/swim_water.gd").new()
	water.shore=island
	var points:=Image.create(96,44,false,Image.FORMAT_RGBAF)
	var reference:=Image.create(96,44,false,Image.FORMAT_RGBAF)
	var error:=.0
	for i in 48:
		var panel:MeshInstance3D=sea.sea_root.get_node("Breakers%d"%i)
		var data:=panel.mesh.surface_get_arrays(0)
		for x in 2:
			var column:=i*2+x
			var idx:=x*40*84
			var grad:Vector2=data[Mesh.ARRAY_TEX_UV2][idx]
			var at:Vector3=data[Mesh.ARRAY_VERTEX][idx+10]
			var p:=Vector2(at.x,at.z)
			var u:=Vector2(.1,0.)
			var v:=Vector2(.0,.1)
			var slope:=Vector2(water.depth(p+u)-water.depth(p-u),water.depth(p+v)-water.depth(p-v))*5.
			error=maxf(error,slope.distance_to(grad))
			for j in 44:
				var vertex:Vector3=data[Mesh.ARRAY_VERTEX][idx+10+j]
				var base:=Vector2(vertex.x,vertex.z)
				var d:float=data[Mesh.ARRAY_TEX_UV][idx+10+j].y
				var t:=j*.573+column*.117
				water.gain=.88 if (column+j)%2 else 1.65
				var cpu:=water.field(base,d,t)
				points.set_pixel(column,j,Color(base.x,base.y,d,t))
				reference.set_pixel(column,j,Color(cpu.y,water.gain,grad.x,grad.y))
	water.free()
	print("Worst beach gradient error ",error)
	check(error<.006,"Each bay follows the actual depth gradient")
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
#include "res://scripts/swell.gdshaderinc"
#include "res://scripts/shoaling.gdshaderinc"
uniform sampler2D point_field : filter_nearest;
uniform sampler2D values : filter_nearest;
void fragment(){
	vec4 pt=texture(point_field,UV);
	vec4 ref=texture(values,UV);
	vec2 orbit;
	float crest;
	vec3 sea=offshore_swell(pt.xy,pt.w,smoothstep(-2.,39.,pt.z)*ref.y,1.,orbit,crest);
	vec2 roller;
	float surf;
	float angle=floor(UV.x*96.)*6.28318530718/96.;
	vec3 coast=shoaling(pt.xy,pt.xy+orbit,pt.z,pt.w,angle,ref.y,ref.zw,roller,surf);
	float delta=abs(swash_height(sea.z+.27*coast.z,surf,pt.z)-ref.x);
	COLOR=vec4(delta*500.,1.,0.,1.);
}
"""
	material.shader=shader
	material.set_shader_parameter("point_field",ImageTexture.create_from_image(points))
	material.set_shader_parameter("values",ImageTexture.create_from_image(reference))
	var chart:=ColorRect.new()
	chart.size=Vector2(96.,44.)
	chart.material=material
	root.add_child(chart)
	var result:=await photo("height")
	chart.free()
	var maximum:=.0
	for y in 44:
		for x in 96:
			var color:=result.get_pixel(x,y)
			maximum=maxf(maximum,color.r if color.g>.98 and color.b<.02 else 1.)
	print("4224 CPU and device heights, peak error signal ",maximum)
	check(maximum<.49,"Calm and storm swim heights agree with rendered surf within one millimetre")

func trim_check()->void:
	# Compare the bow and stern with the swell beneath each end.
	# R is the three-point support error, G the old single sample.
	var chart:=ColorRect.new()
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
#include "res://scripts/hull_motion.gdshaderinc"
vec3 field(vec2 point,float seconds){
	vec2 orbit;
	float crest;
	return offshore_swell(point,seconds,offshore_gain(),.12,orbit,crest);
}
void fragment(){
	int kind=UV.y<.5?3:4;
	float a=UV.x*6.2831853;
	float t=fract(UV.y*2.)*45.;
	vec2 x=vec2(cos(a),sin(a));
	vec2 z=vec2(-x.y,x.x);
	vec2 p=vec2(120.,-739.);
	mat4 model=mat4(vec4(x.x,0.,x.y,0.),vec4(0.,1.,0.,0.),vec4(z.x,0.,z.y,0.),vec4(p.x,0.,p.y,1.));
	float heave;
	mat3 attitude=boat_pose(model,kind,t,1.,heave);
	float half_span=kind==4?9.7:5.9;
	vec3 mid=field(p,t);
	float pitch=dot(mid.xy,x)*(kind==4?.42:.75)+(kind==4?.0:.026);
	vec2 sign_at=vec2(-1.,1.)*half_span;
	vec2 water=vec2(field(p-x*half_span,t).z,field(p+x*half_span,t).z);
	vec2 new_error=abs(heave+.09+(kind==4?.19:.087)+attitude[0].y*sign_at-water);
	vec2 old_error=abs(mid.z+pitch*sign_at-water);
	COLOR=vec4(dot(new_error,vec2(.25)),dot(old_error,vec2(.25)),1.,1.);
}
"""
	material.shader=shader
	chart.material=material
	chart.size=Vector2(64.,128.)
	root.add_child(chart)
	var img:=await photo("trim")
	chart.free()
	for k in 2:
		var error:=Vector2.ZERO
		for i in 64:
			for j in 64:
				var pixel:=img.get_pixel(i,k*64+j)
				error+=Vector2(pixel.r,pixel.g)
		error*=2./4096.
		print("Hull ",k," mean vertical trim error ",error)
		check(error.x<error.y*.87 and error.x<.28,"The hull tracks both ends of the wave")

func bridge_windows(fleet:RefCounted,t:float,night:bool)->void:
	var before:=cam.transform
	var view_angle:=cam.fov
	RenderingServer.global_shader_parameter_set("gas_tide_time",t)
	for k in 2:
		var p:Vector3=fleet.position_at(k,0,t)
		var x:Vector3=(fleet.position_at(k,0,t+.5)-fleet.position_at(k,0,t-.5)).normalized()
		var z:=x.cross(Vector3.UP)
		var side:=9. if k==1 else 6.
		var helm:=p+x*(3.82 if k==1 else 1.284)+Vector3.UP*(5.24 if k==1 else 2.32)
		cam.position=helm+z*side+x*1.83
		cam.look_at(helm)
		cam.fov=15. if k==1 else 21.
		fleet.track(cam.position,-90.,t)
		var ship:MeshInstance3D=fleet.vessels[11 if k else 0]
		var panes:MeshInstance3D=ship.get_node("Cabin glass")
		var key:="bridge%d%d"%[int(night),k]
		var closed:=await photo(key)
		var static_frame:=change(closed,await photo(key+"held"))
		panes.hide()
		var inside:=await photo(key+"clear")
		panes.show()
		var diff:=change(closed,inside)
		print(key," glazing response ",diff," held ",static_frame)
		check(diff>.003 and static_frame<.001,"Transparent glass follows the waves and the pause clock on "+ship.name)
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	cam.transform=before
	cam.fov=view_angle
	fleet.track(cam.position,-90.,t)

func hull_fields(sea:RefCounted)->void:
	# Look vertically up the same rays used by the water. Measure the
	# continuous taper of each bow, including the point beyond the cabin.
	var shapes:Texture3D=sea.material.get_shader_parameter("hulls")
	check(shapes and shapes.get_depth()==60 and shapes.get_width()==384,"Paired Blender ship fields are bound")
	var chart:=ColorRect.new()
	var material:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""
shader_type canvas_item;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/hull_motion.gdshaderinc"
#include "res://scripts/harbor_wake.gdshaderinc"
void fragment(){
	bool big=UV.y>.5;
	float u=(UV.x-.5)*2.2;
	float v=(fract(UV.y*2.)-.5)*2.6;
	vec3 point=vec3(u*(big?10.8:6.5),-.4,v*(big?2.88:1.94));
	vec4 image=boat_mirror(point,vec3(0.,1.,0.),vec4(0.,0.,1.,0.),big,vec3(1.,.0,.0),1.,vec3(0.));
	COLOR=vec4(image.aaa,1.);
}
"""
	material.shader=shader
	material.set_shader_parameter("hulls",shapes)
	chart.material=material
	chart.size=Vector2(220.,240.)
	root.add_child(chart)
	var im:=await photo("hulls")
	chart.free()
	for k in 2:
		var widths:=PackedInt32Array()
		for x in [110,171,189,202,207,218]:
			var covered:=0
			for y in range(k*120,k*120+120):
				if im.get_pixel(x,y).r>.5:covered+=1
			widths.push_back(covered)
		print("Reflection footprint ",k," widths ",widths)
		check(widths[0]>87 and widths[2]<widths[1] and widths[3]<widths[2] and widths[4]>6 and widths[4]<widths[3] and widths[5]==0,"Reflections narrow continuously towards the stem")

func wake_center(active:Image,empty:Image)->float:
	var response:=.0
	var total:=.0
	for y in range(110,160):
		for x in range(5,427):
			var w:=absf(active.get_pixel(x,y).g-empty.get_pixel(x,y).g)
			response+=w*x
			total+=w
	return response/maxf(total,.001)

func headland(sea:RefCounted)->void:
	var start:=cam.transform
	var fov:=cam.fov
	var fleet:RefCounted=sea.shipping
	for k in 2:
		var t:=7. if k==0 else 442.
		var p:Vector3=fleet.position_at(k,0,t)
		var fwd:Vector3=(fleet.position_at(k,0,t+.55)-fleet.position_at(k,0,t-.55)).normalized()
		cam.position=p-fwd*40.+Vector3.UP*33.
		cam.fov=52.
		cam.look_at(cam.position+Vector3.DOWN,fwd)
		RenderingServer.global_shader_parameter_set("gas_tide_time",t)
		fleet.track(cam.position,-72.,t)
		var key:="skiff" if k==0 else "ferry"
		var path:PackedVector4Array=sea.material.get_shader_parameter(key+"_path")
		var aft:Vector3=fleet.position_at(k,0,t-40./absf(fleet.SPEED[k]))
		var target:=cam.unproject_position(aft).x
		var curve:=await photo(key+"curve")
		for i in path.size():
			var at:=p-fwd*(10.*i)
			path[i]=Vector4(at.x,at.z,fwd.x,fwd.z)
		sea.material.set_shader_parameter(key+"_path",path)
		var straight:=await photo(key+"tangent")
		sea.material.set_shader_parameter(key,Vector4.ZERO)
		var clear:=await photo(key+"empty")
		var after:=wake_center(curve,clear)
		var before:=wake_center(straight,clear)
		print(key," trail centre ",after," tangent ",before," expected ",target)
		check(absf(target-after)<absf(target-before)*.64,"Wake follows the "+key+" around the headland")
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	cam.transform=start
	cam.fov=fov
	fleet.track(cam.position,-90.,5.)

func cutwater(sea:RefCounted)->void:
	var start:=cam.transform
	var fov:=cam.fov
	var fleet:RefCounted=sea.shipping
	for k in 2:
		var t:=5.
		var p:Vector3=fleet.position_at(k,0,t)
		var fwd:Vector3=(fleet.position_at(k,0,t+.55)-fleet.position_at(k,0,t-.55)).normalized()
		var side:=fwd.cross(Vector3.UP)
		var target:=p+fwd*(6.817 if k else 3.922)+side*(2.17 if k else 1.191)
		cam.position=target+fwd*2.6+Vector3.UP*1.66+side*7.
		cam.look_at(target)
		cam.fov=32.
		RenderingServer.global_shader_parameter_set("gas_tide_time",t)
		fleet.track(cam.position,-60.,t)
		var plume:MultiMeshInstance3D=fleet.vessels[11 if k else 0].get_node("Bow spray")
		var active:=await photo("spray%d"%k)
		var repeat:=change(active,await photo("held%d"%k))
		fleet.spray.set_shader_parameter("breeze",Vector2(-1.5,1.))
		var wind:=change(active,await photo("wind%d"%k))
		plume.hide()
		var response:=change(active,await photo("dry%d"%k))
		fleet.spray.set_shader_parameter("breeze",Vector2(.45,-.15))
		plume.show()
		print("Bow spray ",k," wet ",response," breeze ",wind," held ",repeat)
		check(response>.0001 and wind>.00001 and repeat<.00005,"Bow spray tracks wind and pauses with the water")
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	cam.transform=start
	cam.fov=fov
	fleet.track(cam.position,-90.,5.)

func foam_sheet(sea:RefCounted)->void:
	var start:=cam.transform
	var fov:=cam.fov
	var foam:=preload("res://scripts/swim_foam.gd").new()
	foam.begin(cam.get_parent(),sea.material)
	RenderingServer.global_shader_parameter_set("gas_tide_time",5.)
	var p:=Island.shore(.97,-26.)
	cam.position=Vector3(p.x,5.,p.y)
	cam.look_at(cam.position+Vector3.DOWN,Vector3.FORWARD)
	cam.fov=52.
	sea.shipping.track(cam.position,-90.,5.)
	var clean:=await photo("clean")
	foam.emit(p+Vector2(-1.35,.38),Vector2.RIGHT,4.76,1.12,1.,foam.DIVE)
	foam.emit(p+Vector2(.21,-.92),Vector2.RIGHT,4.51,.42,.77,foam.HAND)
	foam.emit(p+Vector2(1.74,.28),Vector2.DOWN,4.41,.71,.89,foam.TRAIL,1.)
	foam.draw(sea.material,p,5.)
	var lit:=await photo("surface")
	var field:=foam.window.get_texture().get_image()
	var bubbles:=0
	var dye:=0
	for j in field.get_height():
		for i in field.get_width():
			var c:=field.get_pixel(i,j)
			if c.g>.12:bubbles+=1
			if c.b>.12:dye+=1
	var delta:=change(clean,lit)
	foam.draw(sea.material,p+Vector2(2.3,-.9),5.)
	var shift:=change(lit,await photo("shift"))
	foam.draw(sea.material,p,8.)
	var fade:=change(clean,await photo("fade"))
	print("Foam pixels ",bubbles," boosted ",dye," contrast ",delta," drift ",shift," expired ",fade)
	check(bubbles>350 and dye>50 and dye<bubbles*.5 and delta>.002,"Separate wake, boost and impact coverage")
	check(shift<.0001 and fade<.0001,"Foam stays in ocean coordinates and completely disperses")
	foam.end(sea.material)
	await process_frame
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	cam.transform=start
	cam.fov=fov
	sea.shipping.track(cam.position,-90.,5.)

func porpoising(sea:RefCounted)->void:
	var start:=cam.transform
	var fov:=cam.fov
	var skin:=preload("res://assets/detail/pod_volume.res")
	check(skin.get_width()==128 and skin.get_depth()==64,"Dolphin optical field spans the Blender body")
	sea.material.set_shader_parameter("pod_skin",skin)
	var pod:=preload("res://scripts/dolphins.gd")
	var body:=preload("res://scripts/bottlenose.gd").new()
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scripts/bottlenose.gdshader")
	cam.get_parent().add_child(body)
	body.fit(paint,1)
	# The actual skin stays hidden. Isolate only its effect on the waves.
	body.hide()
	RenderingServer.global_shader_parameter_set("gas_tide_time",5.)
	var center:=Island.shore(.97,-48.)
	var p:=Vector3(center.x,.0,center.y)
	cam.position=p+Vector3(.0,3.76,1.68)
	cam.look_at(p)
	cam.fov=43.
	sea.shipping.track(cam.position,-90.,5.)
	var clear:=await photo("empty_pod")
	var frames:=PackedVector4Array()
	frames.resize(15)
	body.rotation.y=PI*.5
	for i in 2:
		body.position=p+Vector3.UP*(1.18 if i==1 else -1.12)
		body.stroke(3.,1.,.0,.0)
		pod.record(frames,2,body,1.)
		sea.material.set_shader_parameter("pod_pose",frames)
		sea.material.set_shader_parameter("pod_present",true)
		var on:=await photo("dolphin%d"%i)
		var response:=change(on,clear)
		body.stroke(5.96,1.,.0,.0)
		pod.record(frames,2,body,1.)
		sea.material.set_shader_parameter("pod_pose",frames)
		var motion:=change(on,await photo("tail%d"%i))
		print("Pod above sea ",i," response ",response," fluke ",motion)
		check(response>.0001 and motion>.00001,"Water follows the body and the animated flukes")
	sea.material.set_shader_parameter("pod_present",false)
	sea.material.set_shader_parameter("pod_skin",null)
	check(change(clear,await photo("gone"))<.00001,"Pod leaves the horizon clear after departure")
	body.free()
	RenderingServer.global_shader_parameter_set("gas_tide_time",-1.)
	cam.transform=start
	cam.fov=fov
	sea.shipping.track(cam.position,-90.,5.)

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
	var side:=cam.transform
	sea.material.set_shader_parameter("ferry",Vector4.ZERO)
	await wind_sea(sea)
	await breakers(sea)
	await rain(sea)
	await waterline(sea,island)
	await trim_check()
	await hull_fields(sea)
	await headland(sea)
	await cutwater(sea)
	await foam_sheet(sea)
	await porpoising(sea)
	await bridge_windows(fleet,t,false)
	cam.transform=side
	cam.fov=42.
	fleet.track(cam.position,-90.,t)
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
	await bridge_windows(fleet,t,true)
	Engine.time_scale=1.
	scene.free()
	if not failed:print("PASS harbor_render")
	quit(1 if failed else 0)
