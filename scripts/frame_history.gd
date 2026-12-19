extends Control

# A paused view of measured frame delivery. Never run the chart or allocate
# plot data in the driving loop. Missing history is an explicit empty state.
const Press := preload("res://scripts/press.gd")
const Pacing := preload("res://scripts/frame_pacing.gd")
const PLOT := Rect2(38,134,498,141)
const DIM := Color("abbed5")
const BLUE := Color("79b9ff")
const GRID := Color("29455e")
var rows: Array[PackedFloat32Array] = []
var current := -1
var low := -1
var session := false
var snapshot := ""
var picker: Button

func load_run(pacing: RefCounted) -> void:
	snapshot = ""
	session = not pacing.trace.is_empty()
	rows = pacing.trace.duplicate() if session else Pacing.previous_session()
	current = rows.size()-1
	low = current
	for i in rows.size():
		if rows[i][1] < rows[low][1]:
			low = i
	mouse_filter = Control.MOUSE_FILTER_STOP
	if rows.size() > 1:
		mouse_default_cursor_shape = Control.CURSOR_HSIZE
	queue_redraw()

# Keep the live sampling loop free of snapshot allocation and disk I/O.
# This is the frozen chart in Settings. Preserve the much denser two-second
# observations even after a later drive replaces performance-history.csv.
func save_snapshot() -> bool:
	if rows.is_empty():return false
	if not snapshot.is_empty():return true
	var clock := Time.get_datetime_string_from_system().replace("T","_").replace(":","-")
	var base := "user://performance-"+clock
	var path := base+".csv"
	var serial := 1
	while FileAccess.file_exists(path):
		serial += 1
		path = "%s-%02d.csv" % [base,serial]
	var report := FileAccess.open(path,FileAccess.WRITE)
	if not report:return false
	report.store_line(Pacing.HEADER)
	for row in rows:
		var values := PackedStringArray()
		for j in row.size():
			if j in [1,2,3]:values.append("%.1f"%row[j])
			elif j==4:values.append("%.2f"%row[j])
			else:values.append(str(roundi(row[j])))
		report.store_line(",".join(values))
	report.flush()
	var ok := report.get_error()==OK
	report.close()
	if not ok:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return false
	snapshot = path
	return true

func reveal_snapshot() -> void:
	if snapshot.is_empty():return
	if OS.shell_show_in_file_manager(ProjectSettings.globalize_path(snapshot))!=OK:
		OS.shell_open(OS.get_user_data_dir())

func seek_time(seconds:float) -> void:
	if rows.is_empty():return
	var target := rows[current][0]+seconds
	var best := current
	for i in rows.size():
		if absf(rows[i][0]-target)<absf(rows[best][0]-target):
			best=i
	seek(best-current)

func update_picker() -> void:
	if not is_instance_valid(picker):return
	var slow := current==low and current!=rows.size()-1
	picker.get_child(0).text = "RETURN TO END" if slow else "FIND SLOWEST"
	picker.get_child(1).text = "LATEST" if slow else "LOW FPS"

func jump() -> void:
	seek((rows.size()-1 if current == low else low)-current)

func seek(move: int) -> void:
	if rows.is_empty():
		return
	current = clampi(current+move,0,rows.size()-1)
	update_picker()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if rows.size()<2:
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed):
		var point: Vector2 = event.position
		if not PLOT.grow(12.0).has_point(point):
			return
		var target := remap(clampf(point.x,PLOT.position.x,PLOT.end.x),PLOT.position.x,PLOT.end.x,rows[0][0],rows[-1][0])
		var closest := 0
		for i in rows.size():
			if absf(rows[i][0]-target)<absf(rows[closest][0]-target):
				closest = i
		if current != closest:
			seek(closest-current)
		accept_event()

func _label(text: String, x: float, y: float, points := 14, color := DIM, heading := false, right := false) -> void:
	var font := Press.typeface(heading)
	if right:
		x -= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x
	draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

static func stamp(seconds: float) -> String:
	var whole := roundi(seconds)
	return "%d:%02d" % [whole/60,whole%60]

func _field(x: float, y: float, label: String, value: String, ink := Press.PAPER) -> void:
	_label(label,x,y,12)
	_label(value,x,y+31,26,ink,true)

func _draw() -> void:
	_label("CURRENT DRIVE" if session else ("PREVIOUS DRIVE" if not rows.is_empty() else "PLAY HISTORY"),24,34,16,Press.MINT)
	if rows.is_empty():
		_label("Ready for a drive",35,127,30,Press.PAPER,true)
		_label("Play for a few seconds, then pause and return here.",36,166,16)
		_label("The graph records frame rate and slow frames.",36,197,16)
		_label("You can also check memory and scene complexity.",36,228,16)
		_label("Live stats",35,314,24,Press.MANGO,true)
		_label("Use the overlay or press I to see frame times in play.",36,351,15)
		_label("Only active play is measured. Data stays on this device.",36,386,15)
		return
	var row := rows[current]
	var first := rows[0]
	var last := rows[-1]
	var point_time := stamp(row[0])
	_label(point_time+"   /   "+stamp(last[0]),536,34,15,Press.PAPER,false,true)
	_field(24,68,"AVERAGE", "%.1f FPS" % row[1], Press.MINT)
	_field(215,68,"95TH PERCENTILE", "%.1f ms" % row[2], Press.MANGO)
	_field(397,68,"WORST FRAME", "%.1f ms" % row[3])
	_plot()
	_label(stamp(first[0]),38,298,13)
	_label(stamp(last[0]),536,298,13,DIM,false,true)
	_label("FPS",124,298,13,Press.MINT)
	_label("SLOWEST 5%",198,298,13,Press.MANGO)
	_label("LOW  %.1f FPS" % rows[low][1],340,298,13,Press.PINK)
	draw_line(Vector2(24,317),Vector2(536,317),GRID,1.0)
	_field(24,344,"ENGINE HEAP","%d MiB" % row[14])
	_field(215,344,"VIDEO MEMORY","%d MiB" % row[15])
	_field(397,344,"DRAW CALLS","%d" % row[16])
	_label("%+d MiB" % int(row[14]-first[14]),24,399,14,BLUE)
	_label("%+d MiB" % int(row[15]-first[15]),215,399,14,BLUE)
	_label("%dK triangles" % roundi(row[17]*.001),397,399,14,BLUE)
	var mode := ["ON FOOT","DRIVING"][int(row[8]>0.)] as String
	var light := "NIGHT" if row[6]>0. else "DAY"
	var weather := "RAIN" if row[5]>0. else "DRY"
	var rt := "RAYS ON" if row[7]>0. else "RAYS OFF"
	var scale := "3D %d%%" % roundi(row[4]*100.)
	if row[19]>0.:scale += "   •   Light shadows"
	_label("   /   ".join([mode,light,weather,rt,scale]),24,443,14,Press.PAPER)
	_label("Arrows    Step      /      Page Up, Down or L1, R1    Skip 30 seconds",24,477,14)

func _plot() -> void:
	var maximum := 60.
	for row in rows:
		maximum = maxf(maximum,maxf(row[1],1000./maxf(0.01,row[2])))
	maximum = ceilf(maximum/30.)*30.
	var bounds := PLOT
	draw_rect(bounds,Color("08192d"))
	for y in [0.,.5,1.]:
		var here: float = bounds.end.y - bounds.size.y * y
		draw_line(Vector2(bounds.position.x,here),Vector2(bounds.end.x,here),GRID,1.)
		_label(str(roundi(y*maximum)),32,here+4,11,DIM,false,true)
	var curve := PackedVector2Array()
	var slow := PackedVector2Array()
	var span := maxf(rows[-1][0]-rows[0][0],0.1)
	for row in rows:
		var x := bounds.position.x + (row[0]-rows[0][0])*bounds.size.x/span
		var y := bounds.end.y-bounds.size.y*clampf(row[1]/maximum,0.,1.)
		curve.append(Vector2(x,y))
		var p95 := 1000./maxf(0.01,row[2])
		slow.append(Vector2(x,bounds.end.y-bounds.size.y*clampf(p95/maximum,0.,1.)))
	if rows.size() > 1:
		var fill := curve.duplicate()
		fill.append(bounds.end)
		fill.append(Vector2(bounds.position.x,bounds.end.y))
		draw_colored_polygon(fill,Color("53f8da19"))
		draw_polyline(slow,Press.MANGO,1.8,true)
		draw_polyline(curve,Press.MINT,2.2,true)
	draw_circle(curve[low],4.5,Press.PINK,true,-1,true)
	if rows[0][0]<300. and rows[-1][0]>300.:
		var mark:=bounds.position.x+(300.-rows[0][0])*bounds.size.x/span
		draw_dashed_line(Vector2(mark,bounds.position.y),Vector2(mark,bounds.end.y),Color("99ccff9e"),1.5,5.)
		_label("5:00",clampf(mark-14.,bounds.position.x,bounds.end.x-28.),bounds.position.y-7,11,BLUE)
	var tick := curve[current].x
	draw_line(Vector2(tick,bounds.position.y),Vector2(tick,bounds.end.y),Press.PAPER,1.2)
	draw_circle(slow[current],4.,Press.MANGO,true,-1,true)
	draw_circle(curve[current],5.,Press.PAPER,true,-1,true)
	draw_circle(curve[current],3.,Press.MINT,true,-1,true)
