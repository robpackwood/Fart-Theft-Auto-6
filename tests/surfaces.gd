extends SceneTree

# Run with a real renderer. A headless dummy texture can have a plausible
# size even when its array layers have been discarded by the packer.
const PIECES:=preload("res://assets/interiors/fittings.res")
const WINDOWS:=preload("res://assets/interiors/window_sets.res")
const YARD:=preload("res://assets/interiors/yard.res")
const FLOCK:=preload("res://assets/interiors/ducks.res")
const DELI:=preload("res://assets/interiors/deli.res")
const HERITAGE:=preload("res://assets/materials/heritage.res")
const TILES:=[
	"complexion_field","jersey","weathering","mineral","walnut","terrazzo","boucle",
	"slate","glazing","lawn","macadam","fissures","concrete","enamel",
	"spindrift","tideline","shoal","rumple","griddle","awning","pressed","clinker","catseye","down","vapor"]
const FINISHES:={
	512:["solar_cells","mill_finish","cooling_fins","terracotta","sash",
		"calcification","basin_light","die_strike","wingcase","latex","polished_floor","duck_canvas",
		"incisor","laminate","gilding","velour","ripstop","mitt","brightwork",
		"lockstitch","outsole","timepiece",
		"mould_sand","spar_varnish","retroreflector","verdigris","suncloth","diode_array",
		"crimped","wire_rope",
		"acoustic",
		"relish",
		"leaf_ribs","lamella","pollen",
		"lenticular","vented",
		"stroma","vermilion"],
	1024:["beads","capillary_wave",
		"singer_frame",
		"creosote","mill_scale","brake_dust","grained_glass",
		"singer_smiling","singer_talking","finger_smiling","finger_talking",
		"quartersawn","crazing","calcite","woven_cane",
		"moulded","letterpress","baked_crust","tinplate",
		"countershade","sea_lace","sun_pool","tidemark","scallops",
		"cutgrass","woodchips","bark_scales",
		"lacquer","burnish","silt","wipers","scale_rust","sidewall",
		"fireclay","travertine","leaching","lichen","gravelroof",
		"chipseal","squeegee","stripe","spall","rainwash",
		"cuticle","vellus","indigo","nappa","slub","plastisol"],
	1536:["finger_light","singer_light","billow","soot","condensate"],
}
var failures:=0

func check(ok:bool,what:String)->void:
	if ok:return
	failures+=1
	push_error("FAIL "+what)

func tile(label:String)->void:
	var path:="res://assets/portraits/" if label=="complexion_field" else "res://assets/materials/"
	var texture:=load(path+label+".res") as Texture2D
	check(texture!=null,label+" texture exists")
	if not texture:return
	channels(label,texture.get_image())

func channels(label:String,data:Image,sizes:=[1536,2048])->void:
	check(data!=null and data.has_mipmaps() and data.get_width() in sizes
		and data.get_width()==data.get_height(),label+" square mip chain")
	if not data:return
	var low:=Vector3.ONE
	var high:=Vector3.ZERO
	for y in range(12,data.get_height(),43):
		for x in range(9,data.get_width(),39):
			var c:=data.get_pixel(x,y)
			var ink:=Vector3(c.r,c.g,c.b)
			low=low.min(ink)
			high=high.max(ink)
	var span:=high-low
	check(span[span.min_axis_index()]>.032,label+" contains detail in all three channels")

func volume_sequence(label:String,data:Image)->void:
	if not data or data.get_size()!=Vector2i(1536,1536):return
	# Neighbouring frames evolve continuously, including changes of row.
	var prior:=PackedFloat32Array()
	for frame in 36:
		var current:=PackedFloat32Array()
		var opacity:=.0
		var motion:=.0
		for y in range(4,256,8):
			for x in range(4,256,8):
				var sample:=data.get_pixel(x+(frame%6)*256,y+floori(frame/6.)*256).r
				if frame>0:motion+=absf(sample-prior[current.size()])
				current.append(sample)
				opacity+=sample
		opacity/=current.size()
		motion/=current.size()
		check(opacity>.12 and opacity<.36,label+" has a visible core and clear boundary at %d"%frame)
		if frame>0:check(motion>.002 and motion<.05,label+" evolves continuously at %d"%frame)
		prior=current

func model(label:String,library:ArrayMesh=PIECES,max_role:=2)->void:
	var slot:=library.surface_find_by_name(label)
	check(slot>=0,label+" exists")
	if slot<0:return
	var data:=library.surface_get_arrays(slot)
	var p:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var valid:=p.size()>100 and n.size()==p.size() and uv.size()==n.size()
	for k in p.size():
		valid=valid and p[k].is_finite() and n[k].is_finite() and absf(n[k].length()-1.)<.01
		valid=valid and uv[k].x>=0. and uv[k].x<=45. and uv[k].y>=.0 and uv[k].y<=max_role
	for k in indices:
		valid=valid and k>=0 and k<p.size()
	check(valid and indices.size()%3==0 and indices.size()>120,label+" valid indexed triangles, finish and palette")

# Mac OpenGL returns zeroes from Cubemap.get_layer_data(). Draw all six
# directions through the same sampler the game uses and inspect that buffer.
func cube_grid(day:Cubemap,night:Cubemap)->Image:
	var view:=SubViewport.new()
	view.size=Vector2i(90,60)
	view.disable_3d=true
	root.add_child(view)
	var panel:=ColorRect.new()
	panel.size=Vector2(view.size)
	var mat:=ShaderMaterial.new()
	var shader:=Shader.new()
	shader.code="""shader_type canvas_item;
uniform samplerCube a : source_color;
uniform samplerCube b : source_color;
void fragment(){
	vec2 cell=UV*vec2(3.,2.);
	float k=floor(cell.x)+3.*floor(cell.y);
	vec2 p=fract(cell)*2.-1.;
	vec3 normal=k<2.?vec3(1.,p):(k<4.?vec3(p.x,1.,p.y):vec3(p,1.));
	normal*=1.-2.*mod(k,2.);
	vec3 day=textureLod(a,normal,1.).rgb;
	vec3 night=textureLod(b,normal,1.).rgb;
	COLOR=vec4(dot(day,vec3(.2126,.7152,.0722)),dot(night,vec3(.2126,.7152,.0722)),.0,1.);
}"""
	mat.shader=shader
	mat.set_shader_parameter("a",day)
	mat.set_shader_parameter("b",night)
	panel.material=mat
	view.add_child(panel)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image:=view.get_texture().get_image()
	view.queue_free()
	return image

func light_cubes()->void:
	const Lights:=preload("res://scripts/block_light.gd")
	var day:Cubemap=Lights.MORNING
	var night:Cubemap=Lights.NIGHT
	check(day.get_layers()==6 and night.get_layers()==6 and day.has_mipmaps() and night.has_mipmaps(),"Twelve filtered street exposures")
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		check(day.get_width()==512 and night.get_width()==512 and day.get_height()==512 and night.get_height()==512,"Reflection map sizes")
		var grid:=await cube_grid(day,night)
		for face in 6:
			var contrast:=.0
			var difference:=.0
			for y in 30:
				for x in 30:
					var sample:=grid.get_pixel(x+(face%3)*30,y+floori(face/3.)*30)
					contrast+=sample.r-sample.g
					difference+=absf(sample.r-sample.g)
			check(contrast>2. and difference>3.,"Separate light states on face %d"%face)
		return
	for face in 6:
		var a:=day.get_layer_data(face)
		var b:=night.get_layer_data(face)
		if not a or not b:
			check(false,"Unreadable street exposure %d"%face)
			continue
		check(a.get_size()==Vector2i(512,512) and a.get_size()==b.get_size(),"Reflection map size %d"%face)
		var contrast:=.0
		var difference:=.0
		for y in range(5,512,17):
			for x in range(9,512,17):
				var d:=a.get_pixel(x,y).get_luminance()-b.get_pixel(x,y).get_luminance()
				contrast+=d
				difference+=absf(d)
		check(contrast>2. and difference>3.,"Separate light states on face %d"%face)

func _initialize()->void:
	if DisplayServer.get_name()=="headless":
		print("The surface test needs a live renderer.")
		quit(2)
		return
	call_deferred("run")

func run()->void:
	await light_cubes()
	for label in TILES:tile(label)
	var detail_count:=0
	for dimension in FINISHES:
		detail_count+=FINISHES[dimension].size()
		for label in FINISHES[dimension]:
			var detail:=load("res://assets/detail/"+str(label)+".res") as Texture2D
			check(detail!=null,str(label)+" Cycles data exists")
			if detail:
				var data:=detail.get_image()
				channels(label,data,[dimension])
				if label in ["billow","condensate","soot"]:volume_sequence(label,data)
	for label in ["follicle","twill","touring","limestone","pinnae"]:
		var tile_map:=load("res://assets/detail/"+label+".res") as Texture2D
		check(tile_map!=null,label+" detail texture exists")
		if tile_map:channels(label,tile_map.get_image(),[1024])
	var course:Texture2DArray=preload("res://assets/detail/tar.res")
	check(course.get_layers()==4 and course.has_mipmaps(),"Four pavement plates share one sampler")
	for i in course.get_layers():
		var plate:=course.get_layer_data(i)
		channels("paving %d"%i,plate,[1536])
		if not plate:continue
		var low:=1.
		var high:=0.
		for y in range(5,plate.get_height(),11):
			for x in range(4,plate.get_width(),13):
				var w:=plate.get_pixel(x,y).a
				low=minf(low,w)
				high=maxf(high,w)
		check(high-low>.13,"Pressure, relief, sealer or milling data in plate %d"%i)
	check(HERITAGE.get_layers()==2 and HERITAGE.has_mipmaps(),"Metal and floor share one packed array")
	channels("patina",HERITAGE.get_layer_data(0))
	channels("linoleum",HERITAGE.get_layer_data(1))
	for label in ["Mallard","Duckling","Font"]:model(label,FLOCK,7)
	for label in ["Dill","Hero","Service"]:model(label,DELI,7)
	for label in ["chair","palm","pillow","quilt"]:model(label)
	var rooms:=preload("res://scripts/shopfront_set.gd").DISPLAY_COUNT+8
	check(WINDOWS.get_layers()==rooms*2+4 and WINDOWS.has_mipmaps(),"Thirty-six two-plane display sets, two ceilings and two floors")
	for i in WINDOWS.get_layers():
		var view:=WINDOWS.get_layer_data(i)
		if not view:
			check(false,"Unreadable plane %d"%i)
			continue
		var solid:=0
		var clear:=0
		for x in range(8,view.get_width(),21):
			for y in range(8,view.get_height(),23):
				var a:=view.get_pixel(x,y).a
				if a>.9:solid+=1
				if a<.1:clear+=1
		var cutout:=i<rooms*2 and i%2==1
		check(solid>0 and ((clear>0)==cutout),"Window plane %d coverage"%i)
	check(YARD.get_layers()==8 and YARD.has_mipmaps(),"Four pairs of garden views")
	for i in 4:
		var day:=YARD.get_layer_data(i)
		var night:=YARD.get_layer_data(i+4)
		if not day or not night:
			check(false,"Unreadable yard view %d"%i)
			continue
		var contrast:=.0
		for x in range(11,day.get_width(),51):
			for y in range(27,day.get_height(),47):
				contrast+=day.get_pixel(x,y).get_luminance()-night.get_pixel(x,y).get_luminance()
		check(day.get_size()==Vector2i(1280,720) and contrast>1.,"Day and night exposures %d"%i)
	if failures==0:
		print("%d Cycles maps, 10 models, 76 window planes, eight garden views and 12 reflection faces"%(TILES.size()+11+detail_count))
		print("PASS surfaces")
	quit(1 if failures else 0)
