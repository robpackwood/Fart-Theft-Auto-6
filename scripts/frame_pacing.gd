extends RefCounted

# Sample the interval between frames, including time spent waiting on the
# GPU. The physics delta is clamped and can hide slow frames.
const LOG_PATH:="user://performance-history.csv"
const HISTORY:=120
const LEGACY_HEADER:="play_s,fps,p95_ms,worst_ms,scale,rain,night,rays,car,heat,nodes,orphans,objects,resources,heap_mb,video_mb,draw_calls,triangles,pipelines"
const HEADER:=LEGACY_HEADER+",lighter_lighting"
const WINDOW:=2.
const TRACE_LENGTH := 300
const LIMITS := [0,60,90,120,30]
const STEPS:=[1.,.92,.84,.76,.68,.60]
var automatic:=true
var balanced:=false
var level:=0
var lighter_lighting:=false
var severe:=0
var slow:=0
var stable:=0
var settle:=2
var last:=0
var played:=0.
var elapsed:=0.
var count:=0
var timings:=PackedFloat32Array()
var avg:=0.
var tail:=0.
var worst:=0.
var rows:=PackedStringArray()
var history_elapsed:=0.
var window_calls:=0
var window_triangles:=0
var visible_load:=0
var tris:=0
var sample_scale:=1.
var limit := 0
var trace: Array[PackedFloat32Array] = []
var stalls := 0

# Never change a limit supplied by the test harness or the command line
# unless the player explicitly uses the menu during this session.
func restore_limit(preset: int) -> void:
	if preset in LIMITS and (Engine.max_fps == 0 or Engine.max_fps == preset):
		limit = preset
		Engine.max_fps = preset

func cycle_limit() -> void:
	limit = LIMITS[(LIMITS.find(limit)+1)%LIMITS.size()]
	Engine.max_fps = limit
	severe = 0
	slow = 0
	stable = 0
	settle = 1

func budget() -> float:
	# Auto aims for 60 unless the player has requested a lower cap.
	var cap := limit
	if cap == 0 and DisplayServer.get_name() != "headless":
		cap = roundi(DisplayServer.screen_get_refresh_rate())
	return 1000.0/float(cap) if cap >= 20 and cap < 60 else 1000.0/60.0

func limit_text() -> String:
	return "DISPLAY" if limit == 0 else "%d FPS" % limit

func reset(preset:bool)->void:
	balanced=preset
	lighter_lighting=false
	severe=0
	level=0
	slow=0
	stable=0
	settle=2
	last=0
	timings.clear()
	history_elapsed=0.
	visible_load=0
	tris=0
	window_calls=0
	window_triangles=0
	elapsed=0.
	count=0

func scale()->float:
	# The balanced preset has its own render features and a lower ceiling.
	return maxf(.55,(.78 if balanced else 1.)*float(STEPS[level]))

# Fullscreen Metal uses the display's drawable size even when a smaller
# window was requested. Budget the world in physical pixels independent
# of canvas stretch. Fixed preserves the player's native High option.
func render_scale(pixels:Vector2i)->float:
	var factor:=scale()
	if not automatic or pixels.x<=0 or pixels.y<=0:
		return factor
	var ceiling:=minf(1.,1440./pixels.y)
	ceiling=minf(ceiling,sqrt(2560.*1440./(float(pixels.x)*pixels.y)))
	return maxf(.25,ceiling*factor)

func apply(view:Viewport, lighting:RefCounted)->void:
	lighting.set_lighter(lighter_lighting)
	resize(view)

# Metal's viewport texture can report the oversampled UI extent. Fit
# the design canvas inside the physical window exactly once. In Expand
# mode (wide title art) the canvas uses the whole drawable.
static func fit_canvas(drawable:Vector2i,design:Vector2i)->Vector2i:
	if mini(drawable.x,drawable.y)<=0 or mini(design.x,design.y)<=0:return drawable
	var factor:=minf(float(drawable.x)/design.x,float(drawable.y)/design.y)
	return Vector2i((Vector2(design)*factor).round())

static func output_pixels(window:Window)->Vector2i:
	if window.content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT:
		if window.content_scale_size.x>0 and window.content_scale_size.y>0:
			return window.content_scale_size
	if window.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and window.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP:
		return fit_canvas(window.size,window.content_scale_size)
	return window.size

func resize(view:Viewport)->void:
	var factor:=render_scale(output_pixels(view)) if view is Window else scale()
	# Keep oblique road and wall scans sharp at native resolution. Godot
	# already adjusts mip selection for the FSR path as the scale drops.
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_4X if balanced else Viewport.ANISOTROPY_16X
	view.texture_mipmap_bias = -0.35 if factor >= .999 else 0.0
	view.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR if factor<.999 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale=factor

func review(mean_ms:float,p95:float)->bool:
	if not automatic:return false
	if settle>0:
		settle-=1
		return false
	# Ignore isolated spikes. Reallocate render targets only after sustained
	# misses. Require at least 20 s of recovery before probing upward again.
	var factor := budget() * 0.06
	slow=slow+1 if mean_ms>19.4*factor or (mean_ms>18.*factor and p95>26.*factor) else 0
	stable=stable+1 if mean_ms<17.35*factor and p95<19.1*factor else 0
	# Protect detail first. Only reduce lighting costs after six seconds
	# of severe misses at minimum High scale, beyond the settling window.
	# Restore full effects after two successful resolution steps and
	# another 30 seconds at target, so an expensive atlas cannot chatter.
	severe = severe+1 if level==STEPS.size()-1 and mean_ms>29.*factor else 0
	var target:=level
	if not balanced and not lighter_lighting and severe>=3:
		lighter_lighting=true
	elif lighter_lighting and level<=3 and stable>=15:
		lighter_lighting=false
	elif slow>=2:
		target=mini(STEPS.size()-1,level+(2 if mean_ms>35.*factor else 1))
		if balanced:target=mini(target,4)
		if target==level:return false
	elif stable>=10 and (not lighter_lighting or level>3):
		target=maxi(0,level-1)
		if target==level:return false
	else:
		return false
	level=target
	severe=0
	slow=0
	stable=0
	settle=1
	return true

func sample(game:Node3D,suspended:bool)->void:
	if DisplayServer.get_name()=="headless":return
	if suspended or not game.get_window().has_focus() or game.has_meta("render_benchmark"):
		last=0
		return
	var now:=Time.get_ticks_usec()
	var dt:=(now-last)*.000001
	var fresh:=last==0
	last=now
	if fresh:return
	if dt>2.:
		# Sleep, a suspended VM and long driver stalls are discontinuities.
		# Preserve the history, but never merge their partial samples or
		# count them as successive periods of load.
		stalls += 1
		window_calls=0
		window_triangles=0
		elapsed=0.
		count=0
		timings.clear()
		severe=0
		slow=0
		stable=0
		return
	elapsed+=dt
	played+=dt
	count+=1
	if timings.size()<1200:timings.append(dt*1000.)
	# Take a sparse peak over each window. A single reading at the end
	# can miss the intersection where a slowdown started.
	if count%8==1:
		window_calls=maxi(window_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		window_triangles=maxi(window_triangles,int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	if elapsed<WINDOW:return
	avg=elapsed*1000./count
	timings.sort()
	tail=timings[floori(timings.size()*.95)]
	worst=timings[-1]
	sample_scale=game.get_viewport().scaling_3d_scale
	visible_load=maxi(visible_load,window_calls)
	tris=maxi(tris,window_triangles)
	_record(game)
	window_calls=0
	window_triangles=0
	history_elapsed+=elapsed
	# Always capture severe drops, even between regular ten-second rows.
	if history_elapsed>=10. or avg>maxf(32.,budget()*1.6) or tail>maxf(50.,budget()*2.):
		_log(game)
		history_elapsed=0.
		visible_load=0
		tris=0
	if game.city.forward_lighting.active and review(avg,tail):
		apply(game.get_viewport(),game.city.forward_lighting)
	timings.clear()
	elapsed=0.
	count=0

func _record(game: Node3D) -> void:
	# Store the last ten minutes, not a copy of every frame or scene.
	# First 19 columns match the existing, less frequent on-disk report.
	if trace.size() == TRACE_LENGTH:
		trace.pop_front()
	var point := PackedFloat32Array(_values(game))
	point[16] = window_calls
	point[17] = window_triangles
	trace.append(point)

func _values(game: Node3D) -> Array:
	var values:=[roundi(played),snappedf(1000./avg,.1),snappedf(tail,.1),snappedf(worst,.1),
		snappedf(sample_scale,.01),int(game.city.wet),int(game.city.night),int(game.city.island.traced),
		int(game.current_car!=null),roundi(game.heat)]
	for key in [Performance.OBJECT_NODE_COUNT,Performance.OBJECT_ORPHAN_NODE_COUNT,Performance.OBJECT_COUNT,Performance.OBJECT_RESOURCE_COUNT]:
		values.append(int(Performance.get_monitor(key)))
	values.append_array([roundi(OS.get_static_memory_usage()/1048576.),roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.),
		visible_load,tris,int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW))])
	values.append(int(lighter_lighting))
	return values

func _log(game: Node3D) -> void:
	var values := _values(game)
	if rows.size()==HISTORY:rows.remove_at(0)
	rows.append(",".join(values.map(func(v):return str(v))))
	var file:=FileAccess.open(LOG_PATH,FileAccess.WRITE)
	if file:
		file.store_line(HEADER)
		file.store_line("\n".join(rows))
		file.close()

# Read the previous local session for the title screen only. A partial
# write, invalid field or an unfamiliar schema should never break a menu.
static func previous_session() -> Array[PackedFloat32Array]:
	var samples: Array[PackedFloat32Array] = []
	if not FileAccess.file_exists(LOG_PATH):
		return samples
	var file := FileAccess.open(LOG_PATH,FileAccess.READ)
	if not file or file.get_length() > 131072:
		return samples
	var header := file.get_line().strip_edges()
	if header!=HEADER and header!=LEGACY_HEADER:
		file.close()
		return samples
	var columns := 20 if header==HEADER else 19
	while not file.eof_reached() and samples.size() < HISTORY:
		var row := file.get_line().split(",")
		if row.size() != columns:
			continue
		var sample := PackedFloat32Array()
		for token in row:
			if not token.is_valid_float() or not is_finite(token.to_float()) or absf(token.to_float())>1e10:
				break
			sample.append(token.to_float())
		if sample.size()==columns and sample[1]>0. and sample[2]>0. and sample[0]>=0. and (samples.is_empty() or sample[0]>samples[-1][0]):
			if columns==19:sample.append(0.)
			samples.append(sample)
	file.close()
	return samples
