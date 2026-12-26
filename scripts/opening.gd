extends "res://scripts/title_backdrop.gd"

# Start the broadcast before the city's heavy materials are ready. Load
# independent maps in parallel and keep the script graph on the main thread.
const ROOT:="res://assets/"
const GAME:="res://main.tscn"
const BULLETINS:=[
	["HIGH WIND ADVISORY","If you left a fart on the Brown Line, please collect it.\nWe’ve had the doors open for twenty minutes."],
	["BREAKING WIND","No fingerprints at the Breezy Pines burglary.\nThe bloodhound took one sniff and got back in the car."],
	["LOST AND FOUND","A whoopee cushion was left at the courthouse.\nThe judge is still trying to get everyone to rise."],
	["POWER UPDATE","If the lights flicker, please don’t call the plant.\nThe man on the turbine needs a little privacy."],
	["DUCK GARDEN","Please stop farting by the duck pond.\nWe’ve had six complaints. All from the ducks."],
	["TRAFFIC REPORT","One fart on the number 9 bus. Seventeen people\nrang the bell. The driver got off first."],
	["PARKS DESK","No, the new park benches aren’t musical.\nWe just asked the man to leave."],
	["SILENT BUT DELI","Our pastrami is cured. You’re not.\nTry the six-inch before you commit to the footlong."]
]
const LOOSE:=["asphalt_07_Diffuse.jpg","asphalt_07_nor_gl.jpg","brick_wall_001_Diffuse.jpg","brick_wall_001_nor_gl.jpg","concrete_tile_facade_Diffuse.jpg","concrete_tile_facade_nor_gl.jpg"]
const OPTIONAL:=["asphalt_03_arm.jpg","sand_01_arm.jpg","sand_01_height.jpg"]
var queue:Array[String]=[]
var inflight:Array[String]=[]
var ready_maps:Array[Resource]=[]
var compatibility:=RenderingServer.get_current_rendering_method()=="gl_compatibility"
var limit:=clampi(OS.get_processor_count()/3,2,4)
var total:=0
var materials:=0
var elapsed:=.0
const Meter:=preload("res://scripts/street_warmup.gd")
var meter:Meter
var headline:Label
var bulletin:Label
var bulletin_id:=-1
var first:=0
var finishing:=false

func _ready()->void:
	set_process(false)
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--skip-warmup"):
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	backdrop()
	scene.texture=load(VIEWS[0])
	next.hide()
	meter=Meter.new()
	add_child(meter)
	meter.build_meter()
	frame_title()
	meter.caption.text="TUNING IN"
	meter.count.text="FM"
	meter.strip.scale.x=.01
	first=Time.get_ticks_usec()%BULLETINS.size()
	var slug:=T.label(self,"97.3    /    THE DRAFT",Rect2(65,527,505,29),19,T.MINT,T.BOLD)
	Press.outline(slug,3,Color("081121b2"))
	headline=T.label(self,"",Rect2(61,545,478,77),59,T.PAPER,T.HEAD)
	Press.outline(headline,5,Color("070917b2"))
	bulletin=T.label(self,"",Rect2(580,544,622,77),22,T.PAPER,T.BODY)
	Press.outline(bulletin,4,Color("071023b2"))
	_air(.0)
	await RenderingServer.frame_post_draw
	for file:String in LOOSE:queue.append(ROOT+file)
	for dir:String in ["materials/","portraits/"]:
		if dir=="portraits/":materials=queue.size()
		var paths:=ResourceLoader.list_directory(ROOT+dir)
		paths.sort()
		for file:String in paths:
			# The chooser loads its two cards on demand. The compact facade
			# atlas is only bound by the compatibility renderer.
			if dir=="portraits/" and file.get_extension()!="res":continue
			if file=="gl_buildings.res" and not compatibility:continue
			if file.get_extension() in ["jpg","hdr","png","res"] and file not in OPTIONAL:queue.append(ROOT+dir+file)
	total=queue.size()
	set_process(true)

func _air(dt:float)->void:
	elapsed+=dt
	expose(scene,0,-DISSOLVE*exp(-elapsed*.8),elapsed,1.)
	shine.set_shader_parameter("sweep",fposmod(elapsed+.12,7.7)*1.24-.57)
	var id:=(first+floori(elapsed/6.75))%BULLETINS.size()
	if id!=bulletin_id:
		bulletin_id=id
		headline.text=BULLETINS[id][0]
		bulletin.text=BULLETINS[id][1]
		T.fit(headline,59,470.)
	var opacity:=smoothstep(.0,.26,fposmod(elapsed,6.75))*(1.-smoothstep(6.47,6.75,fposmod(elapsed,6.75)))
	headline.modulate.a=opacity
	bulletin.modulate.a=opacity

func _process(dt:float)->void:
	_air(dt)
	if finishing:
		# All textures are resident and the progress caption has had a
		# frame to draw. Hand off once, even if the window is occluded.
		set_process(false)
		_enter_city()
		return
	if compatibility:
		# GL shares the main thread's context. Avoid worker uploads
		# contending with title drawing. Yield between small batches.
		var until:=Time.get_ticks_usec()+8000
		while not queue.is_empty():
			ready_maps.append(load(queue.pop_front()))
			if Time.get_ticks_usec()>=until:break
	else:
		_load_parallel()
	_update_meter()

func _load_parallel()->void:
	for i in range(inflight.size()-1,-1,-1):
		var path:=inflight[i]
		if ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
		ready_maps.append(ResourceLoader.load_threaded_get(path))
		inflight.remove_at(i)
	while inflight.size()<limit and not queue.is_empty():
		var path:String=queue.pop_front()
		if ResourceLoader.load_threaded_request(path)==OK:inflight.append(path)

func _update_meter()->void:
	var loaded:=total-queue.size()-inflight.size()
	# The second half of the queue is small portrait resources.
	var surfaces:=minf(1.,float(loaded)/maxi(1,materials))
	var progress:=.86*surfaces+.14*float(loaded)/maxi(1,total)
	meter.percent(.6*progress)
	meter.caption.text="LOADING THE ISLAND" if loaded<materials else "WAKING THE NEIGHBORS"
	if not queue.is_empty() or not inflight.is_empty():return
	finishing=true
	meter.caption.text="BUILDING GAS CITY"
	meter.percent(.6)

func _enter_city()->void:
	var world:=load(GAME) as PackedScene
	# The opening node goes away before the city's _ready. Keep dynamic
	# actor resources alive across that gap, alongside the first title shot.
	get_tree().set_meta("opening_maps",ready_maps)
	get_tree().set_meta("opening_shot",scene.texture)
	if not world or get_tree().change_scene_to_packed(world)!=OK:
		get_tree().remove_meta("opening_maps")
		get_tree().remove_meta("opening_shot")
		meter.caption.text="COULD NOT LOAD GAS CITY"
		meter.count.text="!"
		push_error("Could not open "+GAME)

func _position_meter(margin:Vector2)->void:
	meter.offset=margin

func _exit_tree()->void:
	restore_frame()
	for path:String in inflight:ResourceLoader.load_threaded_get(path)
