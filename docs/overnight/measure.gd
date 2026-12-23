extends "res://docs/detail/measure.gd"

# The original Gust Avenue test owns the camera and frame intervals.
# Sample rendering counters every eighth frame inside each timed section.
var report: Node
var mark := -1
var rows: Array[PackedFloat64Array] = []
var count := 0
var tick := 0

func _initialize() -> void:
	node_added.connect(observe)
	RenderingServer.frame_post_draw.connect(readback)
	super._initialize()

func observe(node: Node) -> void:
	if node is CanvasLayer and node.get_script() == preload("res://scripts/render_report.gd"):
		report = node
		if "offscreen" in OS.get_cmdline_user_args():
			# Window occlusion may otherwise skip rendering while the benchmark
			# continues counting simulation updates. Present no frames in this mode.
			RenderingServer.render_loop_enabled = false
			process_frame.connect(draw_pass)
			tick = Time.get_ticks_usec()
			print("DATA Forced rendering, offscreen, no swap")
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)

func draw_pass() -> void:
	var now:=Time.get_ticks_usec()
	RenderingServer.force_draw(false,clampf((now-tick)*.000001,0.,.1))
	tick=now

func readback() -> void:
	if not is_instance_valid(report):return
	if report.step!=mark:
		flush()
		mark = report.step
		count=0
	if not report.measuring or mark<0 or mark>2:return
	count+=1
	if count%8!=4:return
	var port := root.get_viewport_rid()
	rows.append(PackedFloat64Array([
		RenderingServer.viewport_get_measured_render_time_gpu(port),
		RenderingServer.viewport_get_measured_render_time_cpu(port),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)/1048576.,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.
	]))

func flush()->void:
	if rows.is_empty():return
	var medians:=PackedFloat64Array()
	for col in rows[0].size():
		var values:=PackedFloat64Array()
		for row in rows:values.append(row[col])
		values.sort()
		medians.append(snappedf(values[values.size()>>1],.01))
	print("DATA METER ",mark," ",count," ",rows.size()," ",JSON.stringify(medians))
	rows.clear()

func _finalize()->void:
	flush()
