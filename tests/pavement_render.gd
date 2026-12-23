extends SceneTree

# A 4.125 mm pixel puts one complete tyre print in exactly 256 rows.
# Exercise the moving car's actual MultiMesh path on both GPU backends.
const Effects := preload("res://scripts/vehicle_effects.gd")
const STEP := 2.64/640.
var errors := 0

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	call_deferred("run")

func check(value: bool, label: String) -> void:
	if not value:
		errors += 1
		push_error("FAIL "+label)

func turn(fx: Effects, eye: Camera3D) -> void:
	var car := Node3D.new()
	var axles: Array[Node3D] = []
	for offset: float in [-.8,.8]:
		for spacing: float in [-1.4,1.4]:
			var tyre := Node3D.new()
			tyre.position = Vector3(offset,.32,spacing)
			car.add_child(tyre)
			axles.append(tyre)
	car.set_meta("axles",axles)
	car.set_meta("series",7)
	var start := Vector3.ZERO
	var end := Vector3.FORWARD*1.23
	fx.update_trail(car,start,start,false,false,eye)
	car.rotation.y = .31
	fx.update_trail(car,start,end,false,true,eye)
	check(fx.marks.size()==6,"Both rear wheels record three segments")
	check(not axles[0].has_meta("print_phase") and not axles[2].has_meta("print_phase"),
		"Front wheels remain free")
	var right: float = axles[3].get_meta("print_phase",0.)
	var left: float = axles[1].get_meta("print_phase",0.)
	check(absf(angle_difference(TAU*left/Effects.RUBBER_ROLL,
		TAU*right/Effects.RUBBER_ROLL))>1.9,"Inside and outside tires turn independently")
	for i in fx.marks.size():
		check(fx.marks.slots[i].b==3.,"Vehicle series selects tread")
	fx.update_trail(car,end,end+Vector3.FORWARD*21.,false,true,eye)
	check(fx.marks.size()==6,"A teleport cannot draw a skid")
	fx.marks.clear()
	car.free()

func run() -> void:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(640,640)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.64
	eye.position.y = 3.
	eye.rotation.x = -PI/2.
	eye.environment = Environment.new()
	eye.environment.background_mode = Environment.BG_COLOR
	eye.environment.background_color = Color.WHITE
	view.add_child(eye)
	var fx := Effects.new()
	view.add_child(fx)
	turn(fx,eye)
	for i in 5:
		var at := (i-2)*96*STEP
		var start := Vector3(at,0.,1.056)
		var end := Vector3(at,0.,-1.056)
		var phase := 0.
		if i == 1:
			# Compare a continuous strip with an unevenly sampled trace.
			for cut: float in [.54,-.027,-.515,-1.056]:
				var next := Vector3(at,0.,cut)
				phase = fx._mark(start,next,phase,0)
				start = next
		else:
			phase = fx._mark(start,end,phase,maxi(0,i-1))
		check(minf(phase,Effects.RUBBER_ROLL-phase)<.0001,"Phase wraps on travel distance")
	for i in 5:
		await RenderingServer.frame_post_draw
	var frame := view.get_texture().get_image()
	var variants := 0.
	var seam := 0.
	var repeat_error := 0.
	var offset_error := 0.
	var contrast := 0.
	var count := 0.
	for y in range(112,269):
		for x in range(105,151):
			var c := frame.get_pixel(x,y).r
			contrast += absf(c-frame.get_pixel(x+4,y).r)
			# The grain transfer varies along a skid. The tread should be
			# closer to one full cycle than the same cycle shifted 24.75 mm.
			repeat_error += absf(c-frame.get_pixel(x,y+256).r)
			offset_error += absf(c-frame.get_pixel(x,y+250).r)
			for offset: int in [192,288,384]:
				variants += absf(c-frame.get_pixel(x+offset,y).r)/3.
			# Exclude the edges where two partly transparent quads overlap.
			if absf(y-189)>37 and absf(y-327)>37:
				seam += absf(c-frame.get_pixel(x+96,y).r)
			count += 1.
	print("Pressure ",contrast/count," repeat ",repeat_error/count,
		" shifted ",offset_error/count," four tires ",variants/count," joined ",seam/count)
	check(contrast/count>.036,"Visible grooves survive minification")
	check(variants/count>.049,"Tread blocks differ by tyre series")
	check(repeat_error<offset_error*.73,"Pitch is stable over both revolutions")
	check(seam<contrast*.27,"Splitting a skid keeps the block spacing")
	fx.advance(14.)
	for i in 3:await RenderingServer.frame_post_draw
	frame = view.get_texture().get_image()
	check(frame.get_pixel(128,275).r>.93,"Rubber lifts when the batch expires")
	view.queue_free()
	await process_frame
	if errors==0:print("PASS pavement_render")
	quit(int(errors>0))
