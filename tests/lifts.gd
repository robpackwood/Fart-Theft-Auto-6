extends SceneTree
const Driver:=preload("res://tests/test_driver.gd")
const Book:=preload("res://scripts/floor_book.gd")
const Lift:=preload("res://scripts/elevator.gd")
const Relief:=preload("res://scripts/relief.gd")
var g:Driver
var s:RefCounted
var elevator:Lift
var failures:=0
var trips:=0
var rooms:={}
var counts:={}
var connected:={}
var sketches:={}
var max_error:=.0

func _initialize()->void:call_deferred("run")

func verify(ok:bool,label:String)->void:
	if ok:return
	failures+=1
	if failures<=18:push_error(label)

func press(k:int,pad:=false)->void:
	if pad:
		var button:=InputEventJoypadButton.new()
		button.pressed=true
		button.button_index=k
		g._input(button)
	else:
		var event:=InputEventKey.new()
		event.pressed=true
		event.keycode=k
		g._input(event)

func _reach(f:Dictionary,level:int,walk:bool)->void:
	var pad:=trips%2==0
	var origin:=elevator.level
	if walk:
		var call:Vector3=elevator.home if origin==0 else Vector3(0,0,elevator.upper.current.d)
		s.on_floor=Vector3(call.x,.0,call.z-1.15)
		s.tick(.0)
		press(JOY_BUTTON_Y if pad else KEY_E,pad)
	else:press(JOY_BUTTON_DPAD_UP if pad else KEY_V,pad)
	verify(elevator.phase==Lift.SELECT and elevator.panel.visible,"Call from %s level %d"%[f.title,origin])
	if elevator.phase!=Lift.SELECT:return
	verify(not g._mouse_look_active(),"Lift directory releases the pointer")
	if trips<4:
		press(JOY_BUTTON_B if pad else KEY_ESCAPE,pad)
		verify(elevator.phase==Lift.IDLE and not elevator.panel.visible and elevator.level==origin,"Cancel lift")
		press(KEY_V)
	for k in f.levels:
		if elevator.panel.selected==level:break
		press(JOY_BUTTON_DPAD_DOWN if pad else KEY_DOWN,pad)
	verify(elevator.panel.selected==level and elevator.panel.start<=level and elevator.panel.start+8>level,"Choose %s level %d"%[f.title,level])
	press(JOY_BUTTON_A if pad else KEY_ENTER,pad)
	verify(elevator.phase==Lift.BOARD and not elevator.panel.visible,"Boarding")
	var states:={}
	var last:=Book.height(f,origin)
	var direction:=1 if level>origin else -1
	for j in 340:
		s.tick(.029 if trips<5 else .274)
		states[elevator.phase]=true
		if elevator.phase==Lift.RUN:
			if elevator.time==.0:
				verify(elevator.selected.text.ends_with(Book.number(level)),"Cabin display has the selected stop")
				if trips%13==4:
					press(JOY_BUTTON_A if pad else KEY_ENTER,pad)
					verify(elevator.time>=elevator.duration,"Skip cabin trip")
			var h:=elevator.landing.position.y-.144
			verify((h-last)*direction>-.005 and elevator.cabin.visible and not g.player.visible and g.camera.cull_mask==elevator.HALL,"Cabin travel "+f.title)
			last=h
		if elevator.phase==Lift.IDLE:break
	verify(states.has_all([Lift.RUN,Lift.EXIT,Lift.IDLE]) and elevator.level==level and s.inside,"Travel to %s level %d"%[f.title,level])
	trips+=1
	if level==0:
		verify(not elevator.upper.visible and elevator.hall.visible and not elevator.panel.visible,"Ground floor restored")
		return
	var upper:=elevator.upper
	verify(upper.visible and upper.model.mesh!=null and not elevator.hall.visible and g.camera.cull_mask==elevator.HALL,"Floor visible "+f.title)
	verify(absf(upper.position.y-Book.height(f,level))<.002 and g.player.position.distance_to(upper.transform*s.on_floor)<.004,"Correct floor height "+f.title)
	verify(upper.current.seed==Book.key(f,level) and upper.cache.size()<=upper.LIMIT,"Wrong room identity or cache overflow")
	var room:int=upper.current.type
	if not rooms.has(room) or trips<8:
		rooms[room]=true
		g.keys=[KEY_W]
		for j in 36:s.tick(.134)
		g.keys=[]
		verify(upper.at_window,"Walk from lift to glass on "+f.title+" "+str(room)+" "+str(s.on_floor))
		press(KEY_E)
		s.tick(.05)
		verify(upper.read_view and not g.player.visible,"Window view")
		press(KEY_ESCAPE)
		s.tick(.04)
		verify(not upper.read_view and elevator.level==level,"Stop looking")
		for k in 12:
			s.turn=k*TAU/12.
			s.tick(.036)
			var eye:=upper.to_local(g.camera.position)
			verify(absf(eye.x)<upper.current.w and absf(eye.z)<upper.current.d and eye.y>.43 and eye.y<2.84,"Camera outside room "+str(eye))
		s.turn=.0
		g.keys=[KEY_S]
		for j in 39:s.tick(.137)
		g.keys=[]
		verify(elevator._near(),"Walk back to lift")
		s.tick(.05)

func run()->void:
	if not Driver.isolated_profile():
		quit(2)
		return
	g=Driver.new()
	root.add_child(g)
	g.set_process(false)
	g._start_run(true)
	g.campaign.live=true
	g.campaign.logbook.start()
	s=g.stores
	elevator=s.lift
	var city:Node3D=g.city
	var land:RefCounted=city.island
	var book:RefCounted=s.registry
	var expected:={}
	var tall:={}
	var potential:={}
	var n:=0
	for cell:Vector2i in land.lots:
		# A raised restaurant roof is not an occupied floor. The city
		# records these lots explicitly alongside its downtown plates.
		if cell in land.DINERS:
			verify(city.plates[cell].floors==1 and not book.buildings.has(cell),"Single-storey diner "+str(cell))
			continue
		if land.suburbs.houses.has(cell):continue
		var roof:float=land.heights[cell]-Relief.altitude(land.lots[cell].get_center())
		var levels:=roundi(roof/3.08)
		if levels>1:expected[cell]=levels
		if roof>24.:tall[cell]=levels
	for cell:Vector2i in city.plates:
		var p:Dictionary=city.plates[cell]
		if p.floors>1:expected[cell]=p.floors
	for cell:Vector2i in city.tower_tops:tall[cell]=expected[cell]
	verify(expected.size()==book.buildings.size() and tall.size()==book.towers.size(),"All tower and multistory doors linked")
	for cell:Vector2i in expected:
		var f:Dictionary=book.buildings.get(cell,{})
		verify(f.get("levels",0)==expected[cell],"Missing address or level "+str(cell))
		if f.is_empty():continue
		var previous:=Book.height(f,0)
		for level in range(1,f.levels):
			var info:=Book.plan(f,level)
			verify(info.root.origin.y>previous and info.w>2.49 and info.d>2.49,"Invalid floor plate "+str(cell))
			verify(not sketches.has(info.seed),"Duplicate address and floor seed")
			sketches[info.seed]=true
			previous=info.root.origin.y
			counts[info.type]=counts.get(info.type,0)+1
			if not potential.has(info.type):potential[info.type]=[cell,level]
		if land.plates.has(cell):
			max_error=maxf(max_error,absf(previous+3.08-land.heights[cell]))
		if not tall.has(cell):continue
		# Every tower gets an actual lobby call, trip to the top and return.
		g.player.position=f.step
		g.terrain.poses.erase(g.player)
		g.terrain.place(g.player)
		var entry:=g.player.position
		s.walking=Vector2.ZERO
		s.outside(1.)
		var mask:int=g.camera.cull_mask
		var street:=g.camera.transform
		if not s.enter(true):
			verify(false,"Can't enter "+str(cell))
			continue
		verify(elevator.unlocked and elevator.landing.visible and elevator.level==0,"Lift disabled "+f.title)
		_reach(f,f.levels-1,n%2==0)
		if n%17==0:_reach(f,maxi(1,f.levels/2),true)
		_reach(f,0,n%3==0)
		s.leave()
		verify(g.player.position.distance_to(entry)<.025 and g.camera.cull_mask==mask and g.camera.transform.is_equal_approx(street) and g.player.visible,"Exit "+f.title)
		verify(elevator.original.is_empty() and s.visit.layers_before.is_empty() and not elevator.landing.visible and not elevator.upper.visible,"Layer cleanup "+f.title)
		connected[cell]=true
		n+=1
		if n%80==0:
			print("Visited ",n," towers / ",trips," trips / ",failures," failures")
			await process_frame
	for style in potential:
		if rooms.has(style):continue
		var sample:Array=potential[style]
		var f:Dictionary=book.buildings[sample[0]]
		g.terrain.poses.erase(g.player)
		g.player.position=f.step
		g.terrain.place(g.player)
		s.outside(1.)
		if not s.enter(true):
			verify(false,"Missing room type "+str(style))
			continue
		_reach(f,sample[1],false)
		_reach(f,0,true)
		s.leave()
	print("Address books ",book.buildings.size()," upper floors ",book.floors," / covered towers ",connected.size()," / trips ",trips," / walked room types ",rooms.size()," / roof error ",max_error)
	verify(connected.size()==tall.size() and rooms.size()==Book.NAMES.size() and sketches.size()==book.floors and max_error<.002,"Full coverage")
	print("Failures ",failures)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.32).timeout
	if not failures:print("PASS lifts")
	quit(mini(1,failures))
